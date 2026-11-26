import 'package:clicker/hid/hid_keys.dart';
import 'package:clicker/hid/touchpad_engine.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sink implements TouchpadSink {
  final moves = <(int, int)>[];
  final scrolls = <int>[];
  final clicks = <int>[];

  @override
  void move(int dx, int dy) => moves.add((dx, dy));
  @override
  void scroll(int amount) => scrolls.add(amount);
  @override
  void click(int button) => clicks.add(button);
}

void main() {
  late _Sink sink;
  late TouchpadEngine engine;

  setUp(() {
    sink = _Sink();
    engine = TouchpadEngine(sink, sensitivity: 2);
  });

  const t0 = Duration(milliseconds: 1000);

  test('one finger moves the cursor scaled by sensitivity', () {
    engine.down(1, const Offset(100, 100), t0);
    engine.moved(1, const Offset(110, 95));
    expect(sink.moves, [(20, -10)]);
  });

  test('fractions are carried over, not lost', () {
    engine = TouchpadEngine(sink, sensitivity: 0.5);
    engine.down(1, Offset.zero, t0);
    engine.moved(1, const Offset(1, 0)); // 0.5
    expect(sink.moves, isEmpty);
    engine.moved(1, const Offset(2, 0)); // 1.0
    expect(sink.moves, [(1, 0)]);
  });

  test('quick still tap is a left click', () {
    engine.down(1, const Offset(50, 50), t0);
    engine.up(1, t0 + const Duration(milliseconds: 100));
    expect(sink.clicks, [HidButton.left]);
  });

  test('slow press is not a click', () {
    engine.down(1, const Offset(50, 50), t0);
    engine.up(1, t0 + const Duration(milliseconds: 600));
    expect(sink.clicks, isEmpty);
  });

  test('drag is not a click', () {
    engine.down(1, const Offset(50, 50), t0);
    engine.moved(1, const Offset(90, 50));
    engine.up(1, t0 + const Duration(milliseconds: 100));
    expect(sink.clicks, isEmpty);
  });

  test('two-finger tap is a right click, once', () {
    engine.down(1, const Offset(50, 50), t0);
    engine.down(2, const Offset(90, 50), t0 + const Duration(milliseconds: 10));
    engine.up(1, t0 + const Duration(milliseconds: 90));
    engine.up(2, t0 + const Duration(milliseconds: 100));
    expect(sink.clicks, [HidButton.right]);
    expect(sink.moves, isEmpty);
  });

  test('two-finger drag scrolls and does not move or click', () {
    engine.down(1, const Offset(50, 100), t0);
    engine.down(2, const Offset(90, 100), t0);
    // Both fingers travel 28 px up: average 28 px = two steps. Natural scroll: up is a negative wheel.
    engine.moved(1, const Offset(50, 72));
    engine.moved(2, const Offset(90, 72));
    expect(sink.scrolls.fold<int>(0, (a, b) => a + b), -2);
    expect(sink.moves, isEmpty);
    engine.up(1, t0 + const Duration(milliseconds: 100));
    engine.up(2, t0 + const Duration(milliseconds: 100));
    expect(sink.clicks, isEmpty);
  });

  test('natural scroll off flips the direction', () {
    engine.naturalScroll = false;
    engine.down(1, const Offset(0, 100), t0);
    engine.down(2, const Offset(40, 100), t0);
    engine.moved(1, const Offset(0, 44));
    engine.moved(2, const Offset(40, 44));
    expect(sink.scrolls.fold<int>(0, (a, b) => a + b), greaterThan(0));
  });

  test('lifting one finger after a scroll does not move the cursor', () {
    engine.down(1, const Offset(0, 0), t0);
    engine.down(2, const Offset(40, 0), t0);
    engine.up(2, t0 + const Duration(milliseconds: 500));
    engine.moved(1, const Offset(30, 30));
    expect(sink.moves, isEmpty);
  });

  test('three-finger tap is a middle click', () {
    engine.down(1, const Offset(0, 0), t0);
    engine.down(2, const Offset(30, 0), t0);
    engine.down(3, const Offset(60, 0), t0);
    engine.up(1, t0 + const Duration(milliseconds: 80));
    engine.up(2, t0 + const Duration(milliseconds: 80));
    engine.up(3, t0 + const Duration(milliseconds: 80));
    expect(sink.clicks, [HidButton.middle]);
  });

  test('cancelPointer clears gesture without firing a click', () {
    engine.down(1, const Offset(50, 50), t0);
    engine.cancelPointer(1);
    expect(sink.clicks, isEmpty);
    expect(engine.fingers, 0);

    // Subsequent tap still works normally.
    engine.down(2, const Offset(50, 50), t0 + const Duration(milliseconds: 50));
    engine.up(2, t0 + const Duration(milliseconds: 100));
    expect(sink.clicks, [HidButton.left]);
  });

  test('cancelPointer on last finger of multi-finger touch does not click', () {
    engine.down(1, const Offset(10, 10), t0);
    engine.down(2, const Offset(40, 10), t0);
    engine.up(1, t0 + const Duration(milliseconds: 50));
    engine.cancelPointer(2);
    expect(sink.clicks, isEmpty);
    expect(engine.fingers, 0);
  });
}
