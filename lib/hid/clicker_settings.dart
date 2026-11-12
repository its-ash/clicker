import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hid_keys.dart';

/// Which keys the Next / Previous buttons send.
enum SlideKeys {
  arrows(HidKey.right, HidKey.left),
  pages(HidKey.pageDown, HidKey.pageUp);

  const SlideKeys(this.next, this.prev);
  final int next;
  final int prev;
}

/// Saved preferences for the touchpad and the presenter.
class ClickerSettings extends ChangeNotifier {
  ClickerSettings(this._prefs);

  final SharedPreferences _prefs;

  static Future<ClickerSettings> load() async => ClickerSettings(await SharedPreferences.getInstance());

  static const double minSensitivity = 0.5;
  static const double maxSensitivity = 4;

  double get sensitivity => (_prefs.getDouble('sensitivity') ?? 1.6).clamp(minSensitivity, maxSensitivity);
  bool get naturalScroll => _prefs.getBool('natural_scroll') ?? true;
  SlideKeys get slideKeys => _prefs.getString('slide_keys') == 'pages' ? SlideKeys.pages : SlideKeys.arrows;
  bool get volumeKeys => _prefs.getBool('volume_keys') ?? true;
  bool get showTimer => _prefs.getBool('show_timer') ?? false;

  Future<void> setSensitivity(double v) => _set(() => _prefs.setDouble('sensitivity', v));
  Future<void> setNaturalScroll(bool v) => _set(() => _prefs.setBool('natural_scroll', v));
  Future<void> setSlideKeys(SlideKeys v) => _set(() => _prefs.setString('slide_keys', v.name));
  Future<void> setVolumeKeys(bool v) => _set(() => _prefs.setBool('volume_keys', v));
  Future<void> setShowTimer(bool v) => _set(() => _prefs.setBool('show_timer', v));

  Future<void> _set(Future<bool> Function() write) async {
    await write();
    notifyListeners();
  }
}
