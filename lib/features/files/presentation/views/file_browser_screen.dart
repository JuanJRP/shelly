import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/segmented_tabs.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../../shared/presentation/widgets/connection_dialogs.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../domain/local_files.dart';
import '../view_models/file_browser_view_model.dart';
import 'text_editor_screen.dart';

/// Server and phone side by side as two tabs; files are copied from the one shown to the other.
class FileBrowserScreen extends ConsumerStatefulWidget {
  const FileBrowserScreen({super.key, required this.hostId});

  final String hostId;

  @override
  ConsumerState<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends ConsumerState<FileBrowserScreen> {
  var _showPhone = false;

  FileBrowserViewModel get _viewModel => ref.read(fileBrowserViewModelProvider(widget.hostId).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  Future<void> _connect() => _viewModel.connect((
    askUsername: (alias) => showTextPrompt(context, title: 'Usuario', subtitle: alias, hint: 'root'),
    askPassword: (target) =>
        showTextPrompt(context, title: 'Contraseña', subtitle: target, hint: 'Contraseña', obscure: true),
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
          title: Text(state.title, style: ShellyText.title),
          actions: [
            if (!_showPhone && state.remotePath != null) ...[
              IconButton(
                tooltip: 'Nueva carpeta',
                icon: const Icon(Icons.create_new_folder_outlined),
                onPressed: _newFolder,
              ),
              IconButton(
                tooltip: 'Actualizar',
                icon: const Icon(Icons.refresh),
                onPressed: () => _run(_viewModel.refreshRemote()),
              ),
            ],
            if (_showPhone && state.folder != null)
              IconButton(
                tooltip: 'Cambiar carpeta',
                icon: const Icon(Icons.folder_open_outlined),
                onPressed: _viewModel.pickFolder,
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SegmentedTabs(
                segments: const [(true, 'Este móvil'), (false, 'Remoto')],
                selected: _showPhone,
                onChanged: (value) => setState(() => _showPhone = value),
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
            FilledButton(onPressed: _connect, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    final path = state.remotePath ?? '/';
    return Column(
      children: [
        _PathBar(path: path, onUp: path == '/' ? null : () => _run(_viewModel.remoteUp())),
        Expanded(
          child: _EntryList(
            children: [
              for (final entry in state.remoteEntries)
                _EntryTile(
                  name: entry.name,
                  isDirectory: entry.isDirectory,
                  detail: entry.isDirectory
                      ? permissionString(entry.permissions)
                      : '${formatSize(entry.size)} · ${permissionString(entry.permissions)}',
                  onTap: entry.isDirectory
                      ? () => _run(_viewModel.openRemote(_viewModel.remoteChild(entry.name)))
                      : () => _remoteActions(entry),
                  onLongPress: () => _remoteActions(entry),
                ),
            ],
          ),
        ),
      ],
    );
  }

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
                'Elige una carpeta del móvil para bajar archivos a ella y subir los que tenga.',
                textAlign: TextAlign.center,
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _viewModel.pickFolder, child: const Text('Elegir carpeta')),
          ],
        ),
      );
    }
    return Column(
      children: [
        _PathBar(
          path: state.localPath.map((d) => d.name).join('/'),
          onUp: state.localPath.length > 1 ? () => _run(_viewModel.localUp()) : null,
        ),
        Expanded(
          child: _EntryList(
            children: [
              for (final entry in state.localEntries)
                _EntryTile(
                  name: entry.name,
                  isDirectory: entry.isDirectory,
                  detail: entry.isDirectory ? null : formatSize(entry.size),
                  onTap: entry.isDirectory ? () => _run(_viewModel.openLocal(entry)) : () => _localActions(entry),
                  onLongPress: entry.isDirectory ? null : () => _localActions(entry),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _remoteActions(RemoteEntry entry) async {
    final action = await _actionSheet(entry.name, [
      if (!entry.isDirectory) ('download', Icons.download_outlined, 'Bajar al móvil'),
      if (!entry.isDirectory) ('edit', Icons.edit_outlined, 'Editar'),
      ('rename', Icons.drive_file_rename_outline, 'Renombrar'),
      ('chmod', Icons.lock_outline, 'Permisos'),
      ('delete', Icons.delete_outline, 'Borrar'),
    ]);
    if (!mounted) return;
    switch (action) {
      case 'download':
        await _run(_viewModel.download(entry), done: '${entry.name} está en el móvil');
      case 'edit':
        await _edit(entry);
      case 'rename':
        final name = await showTextPrompt(context, title: 'Renombrar', subtitle: entry.name, hint: entry.name);
        if (name != null && name.trim().isNotEmpty) await _run(_viewModel.rename(entry, name.trim()));
      case 'chmod':
        await _chmod(entry);
      case 'delete':
        final what = entry.isDirectory ? 'la carpeta ${entry.name} y todo lo que tiene' : entry.name;
        if (await _confirm('¿Borrar $what del servidor?')) await _run(_viewModel.delete(entry));
    }
  }

  Future<void> _localActions(LocalEntry entry) async {
    final action = await _actionSheet(entry.name, [
      ('upload', Icons.upload_outlined, 'Subir al servidor'),
      ('delete', Icons.delete_outline, 'Borrar del móvil'),
    ]);
    if (!mounted) return;
    switch (action) {
      case 'upload':
        await _run(_viewModel.upload(entry), done: '${entry.name} está en el servidor');
      case 'delete':
        if (await _confirm('¿Borrar ${entry.name} del móvil?')) await _run(_viewModel.deleteLocal(entry));
    }
  }

  Future<void> _newFolder() async {
    final name = await showTextPrompt(context, title: 'Nueva carpeta', subtitle: '', hint: 'nombre');
    if (name != null && name.trim().isNotEmpty) await _run(_viewModel.makeDirectory(name.trim()));
  }

  Future<void> _chmod(RemoteEntry entry) async {
    final octal = await showTextPrompt(
      context,
      title: 'Permisos',
      subtitle:
          '${entry.name}: ${entry.permissions.toRadixString(8).padLeft(3, '0')} '
          '(${permissionString(entry.permissions)})',
      hint: '644',
    );
    if (octal == null || octal.trim().isEmpty) return;
    final permissions = int.tryParse(octal.trim(), radix: 8);
    if (permissions == null || permissions > 0xfff) return _snack('Escribe los permisos en octal, como 644');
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
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
              child: const Text('Borrar'),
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

class _PathBar extends StatelessWidget {
  const _PathBar({required this.path, required this.onUp});

  final String path;
  final VoidCallback? onUp;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        IconButton(tooltip: 'Subir un nivel', icon: const Icon(Icons.arrow_upward), onPressed: onUp),
        Expanded(
          child: Text(
            path,
            style: ShellyText.data.copyWith(fontSize: 13, color: ShellyColors.inkMuted),
            overflow: TextOverflow.ellipsis,
          ),
        ),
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
    required this.onTap,
    required this.onLongPress,
  });

  final String name;
  final bool isDirectory;
  final String? detail;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    onLongPress: onLongPress,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Icon(
              isDirectory ? Icons.folder_outlined : Icons.insert_drive_file_outlined,
              size: 20,
              color: isDirectory ? ShellyColors.accent : ShellyColors.inkMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (detail case final detail?) ...[
              const SizedBox(width: 8),
              Text(detail, style: ShellyText.data.copyWith(fontSize: 11, color: ShellyColors.inkMuted)),
            ],
          ],
        ),
      ),
    ),
  );
}
