import 'package:flutter/widgets.dart';
import 'package:xterm/xterm.dart';

/// Two fingers pinch to resize the text; one finger swiped sideways moves the cursor a column per cell width,
/// which is how shells and editors expect to be driven from a phone. Vertical drags stay with the terminal's
/// scrolling, and long press with its selection.
class TerminalGestures extends StatefulWidget {
  const TerminalGestures({
    super.key,
    required this.fontSize,
    required this.cellWidth,
    required this.onZoom,
    required this.onArrow,
    required this.child,
  });

  final double fontSize;
  final double cellWidth;
  final ValueChanged<double> onZoom;
  final ValueChanged<TerminalKey>? onArrow;
  final Widget child;

  @override
  State<TerminalGestures> createState() => _TerminalGesturesState();
}

class _TerminalGesturesState extends State<TerminalGestures> {
  final _pointers = <int>{};
  double? _startSize;
  double? _startDistance;
  final _positions = <int, Offset>{};
  double _dragX = 0;

  double get _distance {
    final points = _positions.values.toList();
    return (points[0] - points[1]).distance;
  }

  void _down(PointerDownEvent event) {
    _pointers.add(event.pointer);
    _positions[event.pointer] = event.position;
    _dragX = 0;
    if (_pointers.length == 2) {
      _startSize = widget.fontSize;
      _startDistance = _distance;
    }
  }

  void _move(PointerMoveEvent event) {
    _positions[event.pointer] = event.position;
    if (_pointers.length == 2 && _startDistance != null && _startDistance! > 0) {
      final size = (_startSize! * _distance / _startDistance!);
      if ((size - widget.fontSize).abs() >= 0.5) widget.onZoom((size * 2).roundToDouble() / 2);
      return;
    }
    final onArrow = widget.onArrow;
    if (_pointers.length != 1 || onArrow == null) return;
    // Only clearly sideways movement counts, so scrolling is left alone.
    if (event.delta.dx.abs() <= event.delta.dy.abs() * 2) return;
    _dragX += event.delta.dx;
    final step = widget.cellWidth * 1.5;
    while (_dragX.abs() >= step) {
      onArrow(_dragX > 0 ? TerminalKey.arrowRight : TerminalKey.arrowLeft);
      _dragX -= _dragX.sign * step;
    }
  }

  void _up(PointerEvent event) {
    _pointers.remove(event.pointer);
    _positions.remove(event.pointer);
    if (_pointers.length < 2) _startDistance = null;
  }

  @override
  Widget build(BuildContext context) =>
      Listener(onPointerDown: _down, onPointerMove: _move, onPointerUp: _up, onPointerCancel: _up, child: widget.child);
}
