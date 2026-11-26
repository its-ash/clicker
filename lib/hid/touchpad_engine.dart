import 'dart:ui';

import 'hid_keys.dart';

/// Where the touchpad sends what it recognizes.
abstract class TouchpadSink {
  void move(int dx, int dy);
  void scroll(int amount);
  void click(int button);
}

/// Turns raw pointer events into mouse actions. Pure Dart, unit tested.
///
/// - One finger moves the cursor (distance times [sensitivity], fractions carried over).
/// - Two fingers scroll: every [scrollUnit] logical pixels of average vertical travel is one wheel step.
/// - A short, still tap clicks: one finger = left, two = right, three = middle.
class TouchpadEngine {
  TouchpadEngine(this.sink, {this.sensitivity = 1.6, this.naturalScroll = true});

  final TouchpadSink sink;
  double sensitivity;
  bool naturalScroll;

  /// Logical pixels of two-finger travel per wheel step.
  static const double scrollUnit = 14;
  static const Duration tapTime = Duration(milliseconds: 300);
  static const double tapSlop = 14;

  final Map<int, Offset> _pointers = {};
  int _maxPointers = 0;
  double _travel = 0;
  Duration _downTime = Duration.zero;
  double _fx = 0;
  double _fy = 0;
  double _fs = 0;

  int get fingers => _pointers.length;

  void down(int id, Offset position, Duration time) {
    if (_pointers.isEmpty) {
      _maxPointers = 0;
      _travel = 0;
      _downTime = time;
      _fx = _fy = _fs = 0;
    }
    _pointers[id] = position;
    if (_pointers.length > _maxPointers) _maxPointers = _pointers.length;
  }

  void moved(int id, Offset position) {
    final last = _pointers[id];
    if (last == null) return;
    final delta = position - last;
    _pointers[id] = position;
    _travel += delta.distance;

    if (_pointers.length == 1 && _maxPointers == 1) {
      _fx += delta.dx * sensitivity;
      _fy += delta.dy * sensitivity;
      final dx = _fx.truncate();
      final dy = _fy.truncate();
      _fx -= dx;
      _fy -= dy;
      if (dx != 0 || dy != 0) sink.move(dx, dy);
    } else if (_pointers.length >= 2) {
      // Average of the fingers: each finger's own delta is 1/n of the group's.
      _fs += delta.dy / _pointers.length;
      final steps = (_fs / scrollUnit).truncate();
      if (steps != 0) {
        _fs -= steps * scrollUnit;
        sink.scroll(naturalScroll ? steps : -steps);
      }
    }
  }

  void up(int id, Duration time) {
    if (_pointers.remove(id) == null) return;
    if (_pointers.isNotEmpty) return;
    final quick = time - _downTime <= tapTime;
    if (quick && _travel <= tapSlop * _maxPointers) {
      switch (_maxPointers) {
        case 1:
          sink.click(HidButton.left);
        case 2:
          sink.click(HidButton.right);
        case 3:
          sink.click(HidButton.middle);
      }
    }
    _maxPointers = 0;
  }

  void cancelPointer(int id) {
    if (_pointers.remove(id) == null) return;
    if (_pointers.isEmpty) _maxPointers = 0;
  }

  void cancel() {
    _pointers.clear();
    _maxPointers = 0;
  }
}
