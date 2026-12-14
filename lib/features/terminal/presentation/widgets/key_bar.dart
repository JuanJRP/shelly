import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xterm/xterm.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/terminal_settings.dart';
import '../../../../core/i18n.dart';

class KeyBar extends StatefulWidget {
  const KeyBar({
    super.key,
    required this.ctrl,
    required this.alt,
    required this.onToggleCtrl,
    required this.onToggleAlt,
    required this.onKey,
    required this.onText,
    required this.onToggleKeyboard,
    this.keys = defaultKeyBar,
    this.haptics = true,
  });

  final List<String> keys;
  final bool haptics;

  final bool ctrl;
  final bool alt;
  final VoidCallback onToggleCtrl;
  final VoidCallback onToggleAlt;
  final ValueChanged<TerminalKey> onKey;
  final ValueChanged<String> onText;
  final VoidCallback onToggleKeyboard;

  @override
  State<KeyBar> createState() => _KeyBarState();
}

class _KeyBarState extends State<KeyBar> {
  bool _functionKeys = false;

  static const _functionRow = [
    ('F1', TerminalKey.f1),
    ('F2', TerminalKey.f2),
    ('F3', TerminalKey.f3),
    ('F4', TerminalKey.f4),
    ('F5', TerminalKey.f5),
    ('F6', TerminalKey.f6),
    ('F7', TerminalKey.f7),
    ('F8', TerminalKey.f8),
    ('F9', TerminalKey.f9),
    ('F10', TerminalKey.f10),
    ('F11', TerminalKey.f11),
    ('F12', TerminalKey.f12),
    ('home', TerminalKey.home),
    ('end', TerminalKey.end),
    ('pgup', TerminalKey.pageUp),
    ('pgdn', TerminalKey.pageDown),
    ('del', TerminalKey.delete),
  ];

  @override
  Widget build(BuildContext context) {
    final haptics = widget.haptics;
    Widget key(String id) => switch (id) {
      'esc' => _Key(
        label: 'esc',
        semantics: tr('Escape'),
        haptics: haptics,
        onTap: () => widget.onKey(TerminalKey.escape),
      ),
      'tab' => _Key(
        label: 'tab',
        semantics: tr('Tabulador'),
        haptics: haptics,
        onTap: () => widget.onKey(TerminalKey.tab),
      ),
      'ctrl' => _Key(
        label: 'ctrl',
        semantics: tr('Control'),
        haptics: haptics,
        active: widget.ctrl,
        onTap: widget.onToggleCtrl,
      ),
      'alt' => _Key(
        label: 'alt',
        semantics: tr('Alt'),
        haptics: haptics,
        active: widget.alt,
        onTap: widget.onToggleAlt,
      ),
      'fn' => _Key(
        label: 'fn',
        semantics: tr('Teclas de función'),
        haptics: haptics,
        active: _functionKeys,
        onTap: () => setState(() => _functionKeys = !_functionKeys),
      ),
      'home' => _Key(label: 'home', haptics: haptics, onTap: () => widget.onKey(TerminalKey.home)),
      'end' => _Key(label: 'end', haptics: haptics, onTap: () => widget.onKey(TerminalKey.end)),
      'pgup' => _Key(label: 'pgup', haptics: haptics, onTap: () => widget.onKey(TerminalKey.pageUp)),
      'pgdn' => _Key(label: 'pgdn', haptics: haptics, onTap: () => widget.onKey(TerminalKey.pageDown)),
      _ => _Key(label: id, haptics: haptics, onTap: () => widget.onText(id)),
    };
    const fixed = {'esc', 'tab', 'ctrl', 'alt', 'fn'};
    final keys = <Widget>[
      for (final id in widget.keys)
        if (!_functionKeys || fixed.contains(id)) key(id),
      if (_functionKeys)
        for (final (label, terminalKey) in _functionRow)
          _Key(label: label, haptics: haptics, onTap: () => widget.onKey(terminalKey)),
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1D23), Color(0xFF14171B)],
        ),
        border: Border(top: BorderSide(color: ShellyColors.border)),
        boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 20, offset: Offset(0, -8))],
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: keys.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) => Center(child: keys[i]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _ArrowPad(onKey: widget.onKey, haptics: haptics),
          const SizedBox(width: 4),
          IconButton(
            tooltip: tr('Teclado del sistema'),
            onPressed: widget.onToggleKeyboard,
            icon: const Icon(Icons.keyboard_outlined, color: ShellyColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, required this.haptics, this.semantics, this.active = false});

  final bool haptics;

  final String label;
  final String? semantics;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          if (haptics) unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        child: Container(
          height: 40,
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? ShellyColors.accent : const Color(0xFF2E333B)),
            color: active ? ShellyColors.accent.withValues(alpha: 0.16) : null,
            gradient: active
                ? null
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [ShellyColors.surfaceKey, Color(0xFF22262D)],
                  ),
            boxShadow: active
                ? [BoxShadow(color: ShellyColors.accent.withValues(alpha: 0.25), blurRadius: 10)]
                : const [BoxShadow(color: Color(0xFF0C0D10), offset: Offset(0, 2))],
          ),
          child: Text(
            label,
            style: ShellyText.key.copyWith(
              color: active ? ShellyColors.accentLight : ShellyColors.ink,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowPad extends StatelessWidget {
  const _ArrowPad({required this.onKey, required this.haptics});

  final ValueChanged<TerminalKey> onKey;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Arrow(
          icon: Icons.keyboard_arrow_up,
          label: tr('Arriba'),
          haptics: haptics,
          onKey: () => onKey(TerminalKey.arrowUp),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Arrow(
              icon: Icons.keyboard_arrow_left,
              label: tr('Izquierda'),
              haptics: haptics,
              onKey: () => onKey(TerminalKey.arrowLeft),
            ),
            const SizedBox(width: 2),
            _Arrow(
              icon: Icons.keyboard_arrow_down,
              label: tr('Abajo'),
              haptics: haptics,
              onKey: () => onKey(TerminalKey.arrowDown),
            ),
            const SizedBox(width: 2),
            _Arrow(
              icon: Icons.keyboard_arrow_right,
              label: tr('Derecha'),
              haptics: haptics,
              onKey: () => onKey(TerminalKey.arrowRight),
            ),
          ],
        ),
      ],
    );
  }
}

/// Repeats while held, like a physical arrow key.
class _Arrow extends StatefulWidget {
  const _Arrow({required this.icon, required this.label, required this.onKey, required this.haptics});

  final bool haptics;

  final IconData icon;
  final String label;
  final VoidCallback onKey;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  Timer? _repeat;

  void _start() {
    if (widget.haptics) unawaited(HapticFeedback.selectionClick());
    widget.onKey();
    _repeat = Timer(const Duration(milliseconds: 400), () {
      _repeat = Timer.periodic(const Duration(milliseconds: 70), (_) => widget.onKey());
    });
  }

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _stop(),
        onTapCancel: _stop,
        child: Container(
          width: 34,
          height: 22,
          decoration: BoxDecoration(
            color: ShellyColors.surfaceKey,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF2E333B)),
          ),
          child: Icon(widget.icon, size: 18, color: ShellyColors.ink),
        ),
      ),
    );
  }
}
