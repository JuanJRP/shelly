import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/segmented_tabs.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../../shared/presentation/widgets/connection_dialogs.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../../terminal/application/open_sessions.dart';
import '../../domain/file_listing.dart';
import '../../domain/local_files.dart';
import '../view_models/file_browser_view_model.dart';
import 'text_editor_screen.dart';
import '../../../../core/i18n.dart';

/// Server and phone side by side as two tabs; files are copied from the one shown to the other.
class FileBrowserScreen extends ConsumerStatefulWidget {
  const FileBrowserScreen({super.key, required this.hostId, this.startPath});

  final String hostId;

  /// Opens here instead of the home folder, as when coming from a terminal.
  final String? startPath;

  @override
  ConsumerState<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends ConsumerState<FileBrowserScreen> {
  var _showPhone = false;
  var _searching = false;

  FileBrowserViewModel get _viewModel => ref.read(fileBrowserViewModelProvider(widget.hostId).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  Future<void> _connect() => _viewModel.connect(startPath: widget.startPath, (
    askUsername: (alias) => showTextPrompt(context, title: tr('Usuario'), subtitle: alias, hint: 'root'),
    askPassword: (target) =>
        showTextPrompt(context, title: tr('Contraseña'), subtitle: target, hint: tr('Contraseña'), obscure: true),
    confirmHostKey: (alias, prompt) => showHostKeyDialog(context, alias, prompt),
  ));

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _run(Future<Failure?> action, {String? done}) async {
    final failure = await action;
    if (!mounted) return;
    if (failure != null) {
      _snack(failure.message);
    } else if (done != null) {
      _snack(done);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fileBrowserViewModelProvider(widget.hostId));
    return ShellyBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(tr('Archivos'), style: ShellyText.title),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ActionChip(
                tooltip: tr('Cambiar de host'),
                avatar: const Icon(Icons.dns_outlined, size: 16),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.title.isEmpty ? '…' : state.title),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
                onPressed: _switchHost,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SegmentedTabs(
                segments: [(true, tr('Este móvil')), (false, tr('Remoto'))],
                selected: _showPhone,
                onChanged: (value) => setState(() => _showPhone = value),
              ),
            ),
            _toolbar(state),
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  autofocus: true,
                  onChanged: _viewModel.search,
                  style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: tr('Buscar en esta carpeta'),
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: IconButton(
                      tooltip: tr('Cerrar búsqueda'),
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _viewModel.search('');
                        setState(() => _searching = false);
                      },
                    ),
                  ),
                ),
              ),
            Expanded(child: _showPhone ? _phone(state) : _server(state)),
            if (state.transfer case final transfer?)
              SafeArea(
                top: false,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: ShellyColors.surfaceOverlay,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(transfer, style: ShellyText.bodySmall.copyWith(fontSize: 13, color: ShellyColors.ink)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: const LinearProgressIndicator(
                          minHeight: 4,
                          color: ShellyColors.accent,
                          backgroundColor: Color(0xFF2E333B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _server(FileBrowserState state) {
    if (state.connecting) return const Center(child: CircularProgressIndicator());
    if (state.error case final error?) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _connect, child: Text(tr('Reintentar'))),
          ],
        ),
      );
    }
    final now = DateTime.now();
    final entries = _viewModel.shownRemote;
    if (entries.isEmpty) return _emptyFolder(state);
    return _EntryList(
      children: [
        for (final entry in entries)
          _EntryTile(
            name: entry.name,
            isDirectory: entry.isDirectory,
            detail: permissionString(entry.permissions),
            size: entry.isDirectory ? null : formatSize(entry.size),
            modified: entry.modified == null ? null : formatModified(entry.modified!, now),
            onTap: entry.isDirectory
                ? () => _run(_viewModel.openRemote(_viewModel.remoteChild(entry.name)))
                : () => _remoteActions(entry),
            onLongPress: () => _remoteActions(entry),
          ),
      ],
    );
  }

  Widget _emptyFolder(FileBrowserState state) => Center(
    child: Text(
      state.query.isEmpty ? tr('Carpeta vacía') : tr('Nada coincide con "{0}"', [state.query]),
      style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
    ),
  );

  Widget _phone(FileBrowserState state) {
    final folder = state.folder;
    if (folder == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                tr('Elige una carpeta del móvil para bajar archivos a ella y subir los que tenga.'),
                textAlign: TextAlign.center,
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _viewModel.pickFolder, child: Text(tr('Elegir carpeta'))),
          ],
        ),
      );
    }
    final now = DateTime.now();
    final entries = _viewModel.shownLocal;
    if (entries.isEmpty) return _emptyFolder(state);
    return _EntryList(
      children: [
        for (final entry in entries)
          _EntryTile(
            name: entry.name,
            isDirectory: entry.isDirectory,
            detail: null,
            size: entry.isDirectory ? null : formatSize(entry.size),
            modified: entry.modified == null ? null : formatModified(entry.modified!, now),
            onTap: entry.isDirectory ? () => _run(_viewModel.openLocal(entry)) : () => _localActions(entry),
            onLongPress: () => _localActions(entry),
          ),
      ],
    );
  }

  Widget _toolbar(FileBrowserState state) {
    final remote = !_showPhone;
    if (remote && state.remotePath == null) return const SizedBox.shrink();
    if (!remote && state.folder == null) return const SizedBox.shrink();
    final List<({String name, VoidCallback? onTap})> crumbs = remote
        ? [
            for (final crumb in breadcrumbs(state.remotePath!))
              (
                name: crumb.name,
                onTap: crumb.path == state.remotePath ? null : () => _run(_viewModel.openRemote(crumb.path)),
              ),
          ]
        : [
            for (final (i, dir) in state.localPath.indexed)
              (name: dir.name, onTap: i == state.localPath.length - 1 ? null : () => _run(_viewModel.localTo(i))),
          ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 4, 6),
      child: Row(
        children: [
          Expanded(child: _Breadcrumbs(crumbs: crumbs)),
          if (remote)
            PopupMenuButton<_Upload>(
              tooltip: tr('Subir'),
              onSelected: (choice) => _run(switch (choice) {
                _Upload.files => _viewModel.uploadPicked(),
                _Upload.folder => _viewModel.uploadFolder(),
              }),
              itemBuilder: (_) => [
                PopupMenuItem(value: _Upload.files, child: Text(tr('Archivos'))),
                PopupMenuItem(value: _Upload.folder, child: Text(tr('Carpeta entera'))),
              ],
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: ShellyColors.accent, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.upload, size: 18, color: ShellyColors.onAccent),
                    const SizedBox(width: 4),
                    Text(
                      tr('Subir'),
                      style: ShellyText.bodySmall.copyWith(color: ShellyColors.onAccent, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          IconButton(
            tooltip: tr('Buscar en la carpeta'),
            onPressed: () => setState(() => _searching = true),
            icon: const Icon(Icons.search, color: ShellyColors.inkSecondary),
          ),
          PopupMenuButton<Object>(
            tooltip: tr('Más opciones'),
            icon: const Icon(Icons.more_vert, color: ShellyColors.inkSecondary),
            onSelected: (action) =>
                action is FileSort ? _viewModel.setSort(action) : _folderAction(action as _FolderAction, state),
            itemBuilder: (_) => [
              if (remote) ...[
                PopupMenuItem(value: _FolderAction.newFolder, child: Text(tr('Nueva carpeta'))),
                PopupMenuItem(value: _FolderAction.terminalHere, child: Text(tr('Abrir terminal aquí'))),
              ],
              PopupMenuItem(enabled: false, height: 32, child: Text(tr('Ordenar por'))),
              for (final sort in FileSort.values)
                CheckedPopupMenuItem(value: sort, checked: state.sort == sort, child: Text(sort.label)),
              const PopupMenuDivider(),
              CheckedPopupMenuItem(
                value: _FolderAction.hidden,
                checked: state.showHidden,
                child: Text(tr('Mostrar ocultos')),
              ),
              if (remote) ...[
                PopupMenuItem(value: _FolderAction.copyPath, child: Text(tr('Copiar ruta'))),
                PopupMenuItem(value: _FolderAction.goTo, child: Text(tr('Ir a una ruta'))),
              ] else
                PopupMenuItem(value: _FolderAction.changeFolder, child: Text(tr('Cambiar carpeta'))),
              PopupMenuItem(value: _FolderAction.refresh, child: Text(tr('Actualizar'))),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _folderAction(_FolderAction action, FileBrowserState state) async {
    switch (action) {
      case _FolderAction.newFolder:
        await _newFolder();
      case _FolderAction.terminalHere:
        final id = ref
            .read(openSessionsProvider.notifier)
            .open(widget.hostId, command: changeDirectoryCommand(state.remotePath ?? '/'));
        await context.push('/terminal/$id');
      case _FolderAction.hidden:
        _viewModel.toggleHidden();
      case _FolderAction.copyPath:
        await Clipboard.setData(ClipboardData(text: state.remotePath ?? '/'));
        if (mounted) _snack(tr('Ruta copiada'));
      case _FolderAction.goTo:
        final path = await showTextPrompt(
          context,
          title: tr('Ir a una ruta'),
          subtitle: tr('Absoluta o desde ~'),
          hint: state.remotePath ?? '/',
        );
        if (path != null && path.trim().isNotEmpty) await _run(_viewModel.goTo(path));
      case _FolderAction.changeFolder:
        await _viewModel.pickFolder();
      case _FolderAction.refresh:
        await _run(_showPhone ? _viewModel.refreshLocal() : _viewModel.refreshRemote());
    }
  }

  Future<void> _switchHost() async {
    final hosts = switch (await ref.read(hostRepositoryProvider).getAll()) {
      Ok(:final value) => value..sort((a, b) => a.alias.toLowerCase().compareTo(b.alias.toLowerCase())),
      Err() => const <Host>[],
    };
    if (!mounted || hosts.length < 2) return;
    final picked = await showChoiceSheet<String>(
      context,
      title: tr('Archivos de'),
      choices: [
        for (final host in hosts)
          (value: host.id, label: host.alias, detail: hostTarget(host), selected: host.id == widget.hostId),
      ],
    );
    if (picked == null || picked.value == widget.hostId || !mounted) return;
    context.pushReplacement('/files/${picked.value}');
  }

  Future<void> _remoteActions(RemoteEntry entry) async {
    final action = await _actionSheet(entry.name, [
      if (!entry.isDirectory) ('download', Icons.download_outlined, tr('Bajar al móvil')),
      if (!entry.isDirectory) ('edit', Icons.edit_outlined, tr('Editar')),
      ('rename', Icons.drive_file_rename_outline, tr('Renombrar')),
      ('chmod', Icons.lock_outline, tr('Permisos')),
      ('delete', Icons.delete_outline, tr('Borrar')),
    ]);
    if (!mounted) return;
    switch (action) {
      case 'download':
        await _run(_viewModel.download(entry), done: tr('{0} está en el móvil', [entry.name]));
      case 'edit':
        await _edit(entry);
      case 'rename':
        final name = await showTextPrompt(context, title: tr('Renombrar'), subtitle: entry.name, hint: entry.name);
        if (name != null && name.trim().isNotEmpty) await _run(_viewModel.rename(entry, name.trim()));
      case 'chmod':
        await _chmod(entry);
      case 'delete':
        final what = entry.isDirectory ? tr('la carpeta {0} y todo lo que tiene', [entry.name]) : entry.name;
        if (await _confirm(tr('¿Borrar {0} del servidor?', [what]))) await _run(_viewModel.delete(entry));
    }
  }

  Future<void> _localActions(LocalEntry entry) async {
    final action = await _actionSheet(entry.name, [
      (
        'upload',
        Icons.upload_outlined,
        entry.isDirectory ? tr('Subir la carpeta al servidor') : tr('Subir al servidor'),
      ),
      if (!entry.isDirectory) ('delete', Icons.delete_outline, tr('Borrar del móvil')),
    ]);
    if (!mounted) return;
    switch (action) {
      case 'upload':
        await _run(
          entry.isDirectory ? _viewModel.uploadLocalDirectory(entry) : _viewModel.upload(entry),
          done: tr('{0} está en el servidor', [entry.name]),
        );
      case 'delete':
        if (await _confirm(tr('¿Borrar {0} del móvil?', [entry.name]))) await _run(_viewModel.deleteLocal(entry));
    }
  }

  Future<void> _newFolder() async {
    final name = await showTextPrompt(context, title: tr('Nueva carpeta'), subtitle: '', hint: tr('nombre'));
    if (name != null && name.trim().isNotEmpty) await _run(_viewModel.makeDirectory(name.trim()));
  }

  Future<void> _chmod(RemoteEntry entry) async {
    final octal = await showTextPrompt(
      context,
      title: tr('Permisos'),
      subtitle:
          '${entry.name}: ${entry.permissions.toRadixString(8).padLeft(3, '0')} '
          '(${permissionString(entry.permissions)})',
      hint: '644',
    );
    if (octal == null || octal.trim().isEmpty) return;
    final permissions = int.tryParse(octal.trim(), radix: 8);
    if (permissions == null || permissions > 0xfff) return _snack(tr('Escribe los permisos en octal, como 644'));
    await _run(_viewModel.setPermissions(entry, permissions));
  }

  Future<void> _edit(RemoteEntry entry) async {
    final text = await _viewModel.readText(entry);
    if (!mounted) return;
    switch (text) {
      case Err(:final failure):
        _snack(failure.message);
      case Ok(:final value):
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TextEditorScreen(
              name: entry.name,
              text: value,
              save: (edited) => _viewModel.saveText(entry.name, edited),
            ),
          ),
        );
    }
  }

  Future<bool> _confirm(String question) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(question),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancelar'))),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
              child: Text(tr('Borrar')),
            ),
          ],
        ),
      ) ??
      false;

  Future<String?> _actionSheet(String title, List<(String, IconData, String)> actions) => showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(title, style: ShellyText.title.copyWith(color: ShellyColors.ink)),
          ),
          const Divider(color: ShellyColors.divider),
          for (final (value, icon, label) in actions)
            ListTile(
              leading: Icon(icon, color: value == 'delete' ? ShellyColors.danger : ShellyColors.ink),
              title: Text(
                label,
                style: ShellyText.body.copyWith(color: value == 'delete' ? ShellyColors.danger : ShellyColors.ink),
              ),
              onTap: () => Navigator.pop(context, value),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

enum _Upload { files, folder }

enum _FolderAction { newFolder, terminalHere, hidden, copyPath, goTo, changeFolder, refresh }

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.crumbs});

  final List<({String name, VoidCallback? onTap})> crumbs;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    reverse: true,
    child: Row(
      children: [
        for (final (i, crumb) in crumbs.indexed) ...[
          if (i > 0) const Icon(Icons.chevron_right, size: 16, color: ShellyColors.inkMuted),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: crumb.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                crumb.name,
                style: ShellyText.data.copyWith(
                  fontSize: 13,
                  color: crumb.onTap == null ? ShellyColors.ink : ShellyColors.inkMuted,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
    children: [if (children.isNotEmpty) ShellyCard(children: children)],
  );
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.name,
    required this.isDirectory,
    required this.detail,
    required this.size,
    required this.modified,
    required this.onTap,
    required this.onLongPress,
  });

  final String name;
  final bool isDirectory;

  /// Permissions, under the name.
  final String? detail;
  final String? size;
  final String? modified;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    onLongPress: onLongPress,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Icon(
              isDirectory ? Icons.folder_outlined : Icons.insert_drive_file_outlined,
              size: 20,
              color: isDirectory ? ShellyColors.accent : ShellyColors.inkMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (detail case final detail?)
                    Text(detail, style: ShellyText.data.copyWith(fontSize: 11, color: ShellyColors.inkMuted)),
                ],
              ),
            ),
            if (size != null || modified != null) ...[
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (size case final size?)
                    Text(size, style: ShellyText.data.copyWith(fontSize: 11, color: ShellyColors.inkSecondary)),
                  if (modified case final modified?)
                    Text(modified, style: ShellyText.caption.copyWith(fontSize: 11, color: ShellyColors.inkMuted)),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
