import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../connection/application/connection_providers.dart';
import '../../../connection/application/use_cases/connect_to_host.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../application/files_providers.dart';
import '../../domain/file_listing.dart';
import '../../domain/local_files.dart';
import '../../../../core/i18n.dart';

part 'file_browser_view_model.freezed.dart';

typedef LocalDirectory = ({String? id, String name});

@freezed
abstract class FileBrowserState with _$FileBrowserState {
  const factory FileBrowserState({
    @Default('') String title,
    @Default(true) bool connecting,
    String? error,
    String? remotePath,
    @Default(<RemoteEntry>[]) List<RemoteEntry> remoteEntries,
    LocalFolder? folder,

    /// From the picked folder (id null) down to the directory shown.
    @Default(<LocalDirectory>[]) List<LocalDirectory> localPath,
    @Default(<LocalEntry>[]) List<LocalEntry> localEntries,

    /// What is being copied right now, shown under the lists.
    String? transfer,
    String? home,
    @Default(FileSort.name) FileSort sort,
    @Default(false) bool showHidden,

    /// Filters the folder shown; empty shows everything.
    @Default('') String query,
  }) = _FileBrowserState;
}

typedef FilePrompts = ({
  Future<String?> Function(String hostAlias) askUsername,
  Future<bool> Function(String hostAlias, HostKeyPrompt prompt) confirmHostKey,
  Future<String?> Function(String target) askPassword,
});

/// One SFTP session per open browser screen; leaving the screen closes it.
final fileBrowserViewModelProvider = NotifierProvider.autoDispose
    .family<FileBrowserViewModel, FileBrowserState, String>(FileBrowserViewModel.new);

class FileBrowserViewModel extends Notifier<FileBrowserState> {
  FileBrowserViewModel(this.hostId);

  static const editableSize = 1024 * 1024;

  final String hostId;
  RemoteFiles? _remote;

  @override
  FileBrowserState build() {
    ref.onDispose(() => _remote?.close());
    return const FileBrowserState();
  }

  /// Opens [startPath] when given and readable, the home folder otherwise.
  Future<void> connect(FilePrompts prompts, {String? startPath}) async {
    state = state.copyWith(connecting: true, error: null);
    final host = switch (await ref.read(loadHostFormProvider)(hostId)) {
      Ok(value: (host: final host?, :final groups, identities: _, jumpHosts: _)) => withGroupDefaults(
        host,
        groups.where((g) => g.id == host.groupId).firstOrNull,
      ),
      _ => null,
    };
    if (!ref.mounted) return;
    if (host == null) {
      state = state.copyWith(connecting: false, error: tr('El host ya no existe'));
      return;
    }
    state = state.copyWith(title: host.alias);
    final result = await ref
        .read(connectToHostProvider)
        .files(
          host,
          askUsername: prompts.askUsername,
          confirmHostKey: prompts.confirmHostKey,
          askPassword: prompts.askPassword,
        );
    if (!ref.mounted) {
      if (result case Ok(value: final remote)) remote.close();
      return;
    }
    switch (result) {
      case Ok(value: final remote):
        _remote = remote;
        final home = switch (await remote.home()) {
          Ok(:final value) => value,
          Err() => '/',
        };
        state = state.copyWith(home: home);
        if (startPath == null || await openRemote(startPath) != null) await openRemote(home);
        state = state.copyWith(connecting: false);
      case Err(failure: CancelledFailure()):
        state = state.copyWith(connecting: false, error: tr('Conexión cancelada'));
      case Err(:final failure):
        state = state.copyWith(connecting: false, error: failure.message);
    }
    final folder = await ref.read(localFilesProvider).savedFolder();
    if (folder != null && ref.mounted) await _showLocal(folder, [(id: null, name: folder.name)]);
  }

  Future<Failure?> openRemote(String path) async {
    final remote = _remote;
    if (remote == null) return null;
    final listed = await remote.list(path);
    if (!ref.mounted) return null;
    switch (listed) {
      case Ok(:final value):
        state = state.copyWith(
          remotePath: path,
          remoteEntries: value,
          query: path == state.remotePath ? state.query : '',
        );
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  void setSort(FileSort sort) => state = state.copyWith(sort: sort);

  void toggleHidden() => state = state.copyWith(showHidden: !state.showHidden);

  void search(String query) => state = state.copyWith(query: query);

  List<RemoteEntry> get shownRemote => arrangeEntries(
    state.remoteEntries,
    sort: state.sort,
    showHidden: state.showHidden,
    query: state.query,
    fields: (e) => (name: e.name, isDirectory: e.isDirectory, size: e.size, modified: e.modified),
  );

  List<LocalEntry> get shownLocal => arrangeEntries(
    state.localEntries,
    sort: state.sort,
    showHidden: state.showHidden,
    query: state.query,
    fields: (e) => (name: e.name, isDirectory: e.isDirectory, size: e.size, modified: e.modified),
  );

  /// Opens a path typed by hand: absolute, or from `~`.
  Future<Failure?> goTo(String typed) {
    final path = normalizeRemotePath(typed, home: state.home ?? '/');
    if (path == null) return Future.value(ValidationFailure(tr('Escribe una ruta que empiece por / o ~')));
    return openRemote(path);
  }

  /// Uploads files chosen anywhere on the device into the folder shown.
  Future<Failure?> uploadPicked() async {
    final remote = _remote;
    if (remote == null) return ConnectionFailure(tr('Sin conexión al servidor'));
    final picked = await ref.read(localFilesProvider).pickFiles();
    for (final (index, file) in picked.indexed) {
      if (!ref.mounted) return null;
      final label = picked.length == 1
          ? tr('Subiendo {0}', [file.name])
          : tr('Subiendo {0} de {1}: {2}', [index + 1, picked.length, file.name]);
      final failure = await _transfer(
        label,
        file.size,
        (onProgress) =>
            ref.read(copyFilesProvider).pickedToServer(file, remote, remoteChild(file.name), onProgress: onProgress),
      );
      if (failure != null) return failure;
    }
    if (picked.isNotEmpty) return refreshRemote();
    return null;
  }

  /// Uploads a whole folder of the device, with its subfolders, into the folder shown.
  Future<Failure?> uploadFolder() async {
    final remote = _remote;
    if (remote == null) return ConnectionFailure(tr('Sin conexión al servidor'));
    final folder = await ref.read(localFilesProvider).pickFolder();
    if (folder == null || !ref.mounted) return null;
    return _uploadTree(remote, folder, folder.name, null);
  }

  /// Uploads a folder of the phone side, with everything in it.
  Future<Failure?> uploadLocalDirectory(LocalEntry directory) async {
    final remote = _remote;
    final folder = state.folder;
    if (remote == null || folder == null) return ConnectionFailure(tr('Sin conexión al servidor'));
    return _uploadTree(remote, folder, directory.name, directory.id);
  }

  Future<Failure?> _uploadTree(RemoteFiles remote, LocalFolder folder, String name, String? directoryId) async {
    state = state.copyWith(transfer: tr('Subiendo {0}', [name]));
    final result = await ref
        .read(copyFilesProvider)
        .folderToServer(
          folder,
          remote,
          remoteChild(name),
          directoryId: directoryId,
          onFile: (file) {
            if (ref.mounted) state = state.copyWith(transfer: tr('Subiendo {0} · {1}', [name, file]));
          },
        );
    if (!ref.mounted) return null;
    state = state.copyWith(transfer: null);
    if (result case Err(:final failure)) return failure;
    return refreshRemote();
  }

  Future<Failure?> refreshRemote() => openRemote(state.remotePath ?? '/');

  String remoteChild(String name) => state.remotePath == '/' ? '/$name' : '${state.remotePath}/$name';

  Future<Failure?> makeDirectory(String name) => _remoteChange((remote) => remote.makeDirectory(remoteChild(name)));

  Future<Failure?> rename(RemoteEntry entry, String name) =>
      _remoteChange((remote) => remote.rename(remoteChild(entry.name), remoteChild(name)));

  Future<Failure?> delete(RemoteEntry entry) =>
      _remoteChange((remote) => remote.delete(remoteChild(entry.name), isDirectory: entry.isDirectory));

  Future<Failure?> setPermissions(RemoteEntry entry, int permissions) =>
      _remoteChange((remote) => remote.setPermissions(remoteChild(entry.name), permissions));

  Future<Result<String>> readText(RemoteEntry entry) async {
    final remote = _remote;
    if (remote == null) return Err(ConnectionFailure(tr('Sin conexión')));
    if (entry.size > editableSize) return Err(ValidationFailure(tr('Solo se editan archivos de hasta 1 MB')));
    return switch (await remote.read(remoteChild(entry.name))) {
      Ok(:final value) => _decodeText(value),
      Err(:final failure) => Err(failure),
    };
  }

  Future<Failure?> saveText(String name, String text) =>
      _remoteChange((remote) => remote.write(remoteChild(name), utf8.encode(text)));

  Future<Failure?> download(RemoteEntry entry) async {
    final remote = _remote;
    final folder = state.folder;
    if (remote == null) return null;
    if (folder == null) return ValidationFailure(tr('Elige primero una carpeta del móvil'));
    final failure = await _transfer(
      tr('Bajando {0}', [entry.name]),
      entry.size,
      (onProgress) => ref
          .read(copyFilesProvider)
          .toPhone(
            remote,
            remoteChild(entry.name),
            folder,
            state.localPath.last.id,
            entry.name,
            onProgress: onProgress,
          ),
    );
    await refreshLocal();
    return failure;
  }

  Future<Failure?> upload(LocalEntry entry) async {
    final remote = _remote;
    final folder = state.folder;
    if (remote == null || folder == null) return ConnectionFailure(tr('Sin conexión al servidor'));
    final failure = await _transfer(
      tr('Subiendo {0}', [entry.name]),
      entry.size,
      (onProgress) =>
          ref.read(copyFilesProvider).toServer(folder, entry, remote, remoteChild(entry.name), onProgress: onProgress),
    );
    await refreshRemote();
    return failure;
  }

  Future<void> pickFolder() async {
    final local = ref.read(localFilesProvider);
    final folder = await local.pickFolder();
    if (folder == null || !ref.mounted) return;
    await local.saveFolder(folder);
    await _showLocal(folder, [(id: null, name: folder.name)]);
  }

  Future<Failure?> openLocal(LocalEntry directory) =>
      _showLocal(state.folder!, [...state.localPath, (id: directory.id, name: directory.name)]);

  /// Goes back to the [index]th folder of the path shown.
  Future<Failure?> localTo(int index) => _showLocal(state.folder!, state.localPath.sublist(0, index + 1));

  Future<Failure?> refreshLocal() async {
    final folder = state.folder;
    return folder == null ? null : _showLocal(folder, state.localPath);
  }

  Future<Failure?> deleteLocal(LocalEntry entry) async {
    final folder = state.folder;
    if (folder == null) return null;
    if (await ref.read(localFilesProvider).delete(folder, entry.id) case Err(:final failure)) return failure;
    return refreshLocal();
  }

  Future<Failure?> _showLocal(LocalFolder folder, List<LocalDirectory> path) async {
    final listed = await ref.read(localFilesProvider).list(folder, path.last.id);
    if (!ref.mounted) return null;
    switch (listed) {
      case Ok(:final value):
        state = state.copyWith(folder: folder, localPath: path, localEntries: value);
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  Future<Failure?> _remoteChange(Future<Result<void>> Function(RemoteFiles remote) change) async {
    final remote = _remote;
    if (remote == null) return ConnectionFailure(tr('Sin conexión al servidor'));
    if (await change(remote) case Err(:final failure)) return failure;
    return refreshRemote();
  }

  Future<Failure?> _transfer(
    String label,
    int size,
    Future<Result<void>> Function(void Function(int bytes) onProgress) copy,
  ) async {
    state = state.copyWith(transfer: label);
    var lastShown = 0;
    final result = await copy((bytes) {
      // Progress arrives per chunk; redrawing a few times per second is enough.
      if (!ref.mounted || bytes - lastShown < 256 * 1024 && bytes != size) return;
      lastShown = bytes;
      state = state.copyWith(transfer: tr('{0} · {1} de {2}', [label, formatSize(bytes), formatSize(size)]));
    });
    if (ref.mounted) state = state.copyWith(transfer: null);
    return result is Err ? result.failure : null;
  }

  static Result<String> _decodeText(List<int> bytes) {
    try {
      return Ok(utf8.decode(bytes));
    } on FormatException {
      return Err(ValidationFailure(tr('No es un archivo de texto UTF-8')));
    }
  }
}

String formatSize(int bytes) => switch (bytes) {
  < 1024 => '$bytes B',
  < 1024 * 1024 => '${(bytes / 1024).toStringAsFixed(1)} KB',
  < 1024 * 1024 * 1024 => '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB',
  _ => '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB',
};

/// `rwxr-xr-x` for 0755.
String permissionString(int permissions) => [
  for (var shift = 6; shift >= 0; shift -= 3)
    '${permissions >> shift & 4 != 0 ? 'r' : '-'}${permissions >> shift & 2 != 0 ? 'w' : '-'}'
        '${permissions >> shift & 1 != 0 ? 'x' : '-'}',
].join();
