import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../application/terminal_settings_providers.dart';
import '../../domain/terminal_settings.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../core/i18n.dart';

/// Visible keys first, in bar order and draggable; hidden ones below.
class KeyBarSettingsView extends ConsumerWidget {
  const KeyBarSettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(terminalSettingsProvider.select((s) => s.keys));
    final settings = ref.read(terminalSettingsProvider.notifier);
    final hidden = [
      for (final key in keyBarCatalog)
        if (!visible.contains(key)) key,
    ];

    Widget tile(String key, {required bool shown, Key? widgetKey, int? index}) => ListTile(
      key: widgetKey,
      leading: Checkbox(
        value: shown,
        onChanged: (on) => settings.change(
          keys: on == true ? [...visible, key] : [...visible]
            ..remove(key),
        ),
      ),
      title: Text(key, style: ShellyText.terminal.copyWith(color: shown ? ShellyColors.ink : ShellyColors.inkMuted)),
      trailing: index == null
          ? null
          : ReorderableDragStartListener(
              index: index,
              child: const Icon(Icons.drag_handle, color: ShellyColors.inkMuted),
            ),
    );

    return Scaffold(
      body: ShellyBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              FormHeader(
                title: tr('Barra de teclas'),
                actionLabel: tr('Restablecer'),
                onAction: () => settings.change(keys: defaultKeyBar),
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverReorderableList(
                      itemCount: visible.length,
                      onReorderItem: (from, to) {
                        final keys = [...visible];
                        keys.insert(to, keys.removeAt(from));
                        settings.change(keys: keys);
                      },
                      itemBuilder: (_, index) => Material(
                        key: ValueKey(visible[index]),
                        color: Colors.transparent,
                        child: tile(visible[index], shown: true, index: index),
                      ),
                    ),
                    if (hidden.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                          child: Text(tr('OCULTAS'), style: ShellyText.overline.copyWith(color: ShellyColors.inkMuted)),
                        ),
                      ),
                    SliverList.list(children: [for (final key in hidden) tile(key, shown: false)]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
