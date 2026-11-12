# Clicker

Your phone as a Bluetooth keyboard, touchpad and presentation remote.

**[Website](https://clicker.itsash.in)** · **[Download APK](https://github.com/its-ash/clicker/releases/latest/download/clicker.apk)** · Get it in **[Ash Store](https://store.itsash.in)**

## Features

- Works with a laptop, tablet or smart TV over Bluetooth. Nothing to install on the other side.
- Touchpad: one finger moves, tap clicks, two-finger tap right-clicks, two-finger drag scrolls, Left / Right buttons, drag lock, speed setting.
- Keyboard: type with the phone keyboard; Enter, Backspace, arrows, Esc, Tab, Home / End, Page Up / Down; Ctrl, Alt, Shift and Win toggles.
- Presenter: big Next and Previous, Start (F5), End (Esc), Black screen (B), phone volume keys as Next / Previous, optional timer.
- Media: play / pause, next, previous, volume up / down, mute.
- Remembers the last host and reconnects by itself. A notification keeps the link alive while connected.
- Needs a phone that supports Bluetooth HID device mode; Clicker says so clearly when yours does not.

## Install

- **Ash Store**: install [Ash Store](https://store.itsash.in) once, then install and update Clicker from it.
- **APK**: download the [latest APK](https://github.com/its-ash/clicker/releases/latest/download/clicker.apk) on your phone and open it. Allow your browser to install unknown apps if Android asks.

Requires Android 9 or newer.

## Develop

Needs Flutter ≥ 3.44 and the shared theme package at `../theme`.

```bash
make run          # run on a connected device
make build        # release APK
make test         # flutter analyze + flutter test
make test-native  # Kotlin JVM tests for the HID reports (needs one make build first)
make deploy       # bump version, build, tag, push, GitHub release (see store.mk)
```

## Release

`make deploy` follows the Ash Store kit (`store.mk`, `store.json`): it bumps the
version in `pubspec.yaml`, builds, commits, tags `vX.Y.Z`, pushes, and publishes
a GitHub release with `clicker.apk`. Ash Store and the website pick up the new
version from that release.

## Project layout

```
android/app/src/main/kotlin/com/itsash/clicker/
  HidReports.kt      descriptor, report builders, key table (pure, tested)
  HidController.kt   BluetoothHidDevice registration, connect, send
  HidService.kt      connectedDevice foreground service
  MainActivity.kt    method + event channels, permissions, volume keys
android/app/src/test/   JVM tests for HidReports
lib/hid/             models, platform channel, store, touchpad engine, keyboard capture, settings
lib/screens/         home (tabs), hosts, touchpad, keyboard, presenter, media, settings
lib/widgets/         not-connected banner
assets/icon/         two-color pixel-art launcher icon
```

## License

MIT

Built by [itsash.in](https://itsash.in).
