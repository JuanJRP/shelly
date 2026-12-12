import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xterm/xterm.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';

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
  });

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
    final keys = <Widget>[
      _Key(label: 'esc', semantics: 'Escape', onTap: () => widget.onKey(TerminalKey.escape)),
      _Key(label: 'tab', semantics: 'Tabulador', onTap: () => widget.onKey(TerminalKey.tab)),
      _Key(label: 'ctrl', semantics: 'Control', active: widget.ctrl, onTap: widget.onToggleCtrl),
      _Key(label: 'alt', semantics: 'Alt', active: widget.alt, onTap: widget.onToggleAlt),
      if (_functionKeys)
        for (final (label, key) in _functionRow) _Key(label: label, onTap: () => widget.onKey(key))
      else
        for (final symbol in ['~', '/', '|', '-', '_', ':', '*', r'$'])
          _Key(label: symbol, onTap: () => widget.onText(symbol)),
      _Key(
        label: 'fn',
        semantics: 'Teclas de función',
        active: _functionKeys,
        onTap: () => setState(() => _functionKeys = !_functionKeys),
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: ShellyColors.surfaceSunken,
        border: Border(top: BorderSide(color: ShellyColors.divider)),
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
          _ArrowPad(onKey: widget.onKey),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Teclado del sistema',
            onPressed: widget.onToggleKeyboard,
            icon: const Icon(Icons.keyboard_outlined, color: ShellyColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, this.semantics, this.active = false});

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
          unawaited(HapticFeedback.selectionClick());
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
  const _ArrowPad({required this.onKey});

  final ValueChanged<TerminalKey> onKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Arrow(icon: Icons.keyboard_arrow_up, label: 'Arriba', onKey: () => onKey(TerminalKey.arrowUp)),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Arrow(icon: Icons.keyboard_arrow_left, label: 'Izquierda', onKey: () => onKey(TerminalKey.arrowLeft)),
            const SizedBox(width: 2),
            _Arrow(icon: Icons.keyboard_arrow_down, label: 'Abajo', onKey: () => onKey(TerminalKey.arrowDown)),
            const SizedBox(width: 2),
            _Arrow(icon: Icons.keyboard_arrow_right, label: 'Derecha', onKey: () => onKey(TerminalKey.arrowRight)),
          ],
        ),
      ],
    );
  }
}

/// Repeats while held, like a physical arrow key.
class _Arrow extends StatefulWidget {
  const _Arrow({required this.icon, required this.label, required this.onKey});

  final IconData icon;
  final String label;
  final VoidCallback onKey;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  Timer? _repeat;

  void _start() {
    unawaited(HapticFeedback.selectionClick());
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
