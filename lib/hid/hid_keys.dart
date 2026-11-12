/// HID usage ids and modifier bits. Kept in sync with `HidReports.kt`.
abstract final class HidKey {
  static const int enter = 0x28;
  static const int esc = 0x29;
  static const int backspace = 0x2A;
  static const int tab = 0x2B;
  static const int space = 0x2C;
  static const int b = 0x05;
  static const int f5 = 0x3E;
  static const int home = 0x4A;
  static const int pageUp = 0x4B;
  static const int delete = 0x4C;
  static const int end = 0x4D;
  static const int pageDown = 0x4E;
  static const int right = 0x4F;
  static const int left = 0x50;
  static const int down = 0x51;
  static const int up = 0x52;
}

/// Modifier bits of the keyboard report.
abstract final class HidMod {
  static const int ctrl = 0x01;
  static const int shift = 0x02;
  static const int alt = 0x04;
  static const int gui = 0x08;
}

/// Mouse button bits.
abstract final class HidButton {
  static const int left = 0x01;
  static const int right = 0x02;
  static const int middle = 0x04;
}

/// Consumer control usages (media keys).
abstract final class HidConsumer {
  static const int next = 0x00B5;
  static const int prev = 0x00B6;
  static const int playPause = 0x00CD;
  static const int mute = 0x00E2;
  static const int volumeUp = 0x00E9;
  static const int volumeDown = 0x00EA;
}
