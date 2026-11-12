import 'package:clicker/hid/clicker_settings.dart';
import 'package:clicker/hid/format.dart';
import 'package:clicker/hid/hid_keys.dart';
import 'package:clicker/hid/hid_models.dart';
import 'package:clicker/hid/keyboard_capture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('KeyboardCapture', () {
    const s = KeyboardCapture.sentinel;

    test('untouched field has no input', () {
      expect(KeyboardCapture.interpret(s).isEmpty, isTrue);
    });

    test('typed characters follow the sentinel', () {
      final i = KeyboardCapture.interpret('${s}hello');
      expect(i.text, 'hello');
      expect(i.backspaces, 0);
    });

    test('empty value means the sentinel was deleted: Backspace', () {
      final i = KeyboardCapture.interpret('');
      expect(i.backspaces, 1);
      expect(i.text, '');
    });

    test('text typed in front of the sentinel still counts', () {
      expect(KeyboardCapture.interpret('a$s').text, 'a');
    });
  });

  group('formatElapsed', () {
    test('minutes and seconds', () {
      expect(formatElapsed(const Duration(minutes: 5, seconds: 7)), '05:07');
    });
    test('hours', () {
      expect(formatElapsed(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    });
    test('negative is zero', () {
      expect(formatElapsed(const Duration(seconds: -4)), '00:00');
    });
  });

  group('HidStatus', () {
    test('parses the wire map', () {
      final s = HidStatus.fromMap({
        'state': 'connected',
        'hostName': 'Laptop',
        'hostAddress': 'AA:BB',
        'autoReconnect': false,
      });
      expect(s.connected, isTrue);
      expect(s.hostName, 'Laptop');
      expect(s.autoReconnect, isFalse);
    });

    test('maps every native state string', () {
      expect(HidState.parse('unsupported'), HidState.unsupported);
      expect(HidState.parse('bluetooth_off'), HidState.bluetoothOff);
      expect(HidState.parse('no_permission'), HidState.noPermission);
      expect(HidState.parse('idle'), HidState.idle);
      expect(HidState.parse('connecting'), HidState.connecting);
      expect(HidState.parse(null), HidState.starting);
    });
  });

  group('ClickerSettings', () {
    test('defaults and saving', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await ClickerSettings.load();
      expect(s.slideKeys, SlideKeys.arrows);
      expect(s.naturalScroll, isTrue);
      expect(s.volumeKeys, isTrue);
      expect(s.slideKeys.next, HidKey.right);
      await s.setSlideKeys(SlideKeys.pages);
      expect(s.slideKeys.next, HidKey.pageDown);
      expect(s.slideKeys.prev, HidKey.pageUp);
      await s.setSensitivity(99);
      expect(s.sensitivity, ClickerSettings.maxSensitivity);
    });
  });
}
