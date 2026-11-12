# Clicker (package: clicker / com.itsash.clicker)

Phone as a Bluetooth keyboard, mouse/touchpad and presentation remote for a laptop, tablet or TV, using
Android's `BluetoothHidDevice` (minSdk 28). Kotlin owns the HID link; Flutter is the UI
(Hosts, Touchpad, Keyboard, Presenter, Media tabs + Settings).

## Code layout

- `android/app/src/main/kotlin/com/itsash/clicker/`
  - `HidReports.kt`: pure (no Android types), tests in `src/test/.../HidReportsTest.kt`. Combined descriptor:
    report id 1 keyboard (8 bytes), 2 mouse with wheel (4 bytes, relative -127..127), 3 consumer control
    (16-bit usage). Builders for keyboard/mouse/consumer, `splitMove`, US-layout `strokeFor` / `typeText`.
  - `HidController.kt`: singleton. `register()` gets the HID_DEVICE proxy and calls `registerApp`; tracks the
    connected host, bonded device list, last host (SharedPreferences `clicker_prefs`), auto reconnect after
    registration, one sender thread so reports stay ordered. State strings: unsupported, bluetooth_off,
    no_permission, starting, idle, connecting, connected.
  - `HidService.kt`: `connectedDevice` foreground service, started on connect, stopped on disconnect, with a
    Disconnect notification action.
  - `MainActivity.kt`: channels (below), runtime permission request, volume keys (`dispatchKeyEvent`) that send
    next/previous while the Presenter tab is open.
- `lib/hid/`: `hid_models` (state/status/host), `hid_keys` (usage ids, mirrors HidReports.kt),
  `hid_platform` (`HidPlatform` interface for fakes + channel impl), `hid_store` (ChangeNotifier, drops sends
  while disconnected, one-shot modifiers, drag lock), `touchpad_engine` (pointer events to move/scroll/click,
  tested), `keyboard_capture` (sentinel-character trick to read the soft keyboard, tested), `clicker_settings`
  (SharedPreferences), `format`.
- `lib/screens/`: `home_screen` (UiBottomNav tabs, binds volume keys), `hosts_screen` (all unsupported /
  permission / Bluetooth-off states), `touchpad_screen`, `keyboard_screen`, `presenter_screen`, `media_screen`,
  `settings_screen` (ends with `UiAppearanceSection`, `UiUpdateSection(storeId: 'clicker')`, `UiDeveloperSection`).

## Channel contract

MethodChannel `com.itsash.clicker/control` (Dart: `lib/hid/hid_platform.dart`): `state`, `hasPermissions`,
`requestPermissions`, `register`, `bondedDevices`, `discoverable`, `enableBluetooth`, `openBluetoothSettings`,
`connect{address}`, `reconnect`, `disconnect`, `setAutoReconnect{value}`, `key{usage,modifiers}`,
`text{text,modifiers}`, `move{dx,dy,buttons}`, `click{button}`, `buttons{mask}`, `scroll{amount,buttons}`,
`consumer{usage}`, `setVolumeKeys{enabled,next,prev}`.
EventChannel `com.itsash.clicker/state`: state map (`state, message, hostName, hostAddress, lastAddress,
lastName, autoReconnect`) on every change. Keep key/usage constants in `HidReports.kt` and `hid_keys.dart` in sync.

## Commands

- `make run`, `make build`, `make test` (analyze + Dart tests), `make test-native` (Kotlin JVM tests, needs one
  `make build` first), `make clean`.
- Icon: `assets/icon/*.svg` -> `rsvg-convert -w 1024 -h 1024` to `*-1024.png`, then `dart run flutter_launcher_icons`.

## Conventions

- minSdk 28. UI only from `../theme` (read `../theme/COMPONENTS.md`).
- Only network use: `UiUpdateSection` in Settings. No analytics.
- Cannot be fully tested without two Bluetooth devices; the HID byte formats are covered by JVM tests.

## Release (Ash Store)

- `store.json` (id `clicker`, repo its-ash/clicker), `store.mk`, `index.html` + `CNAME` (`clicker.itsash.in`).
  See `../ash-store/store-kit/STORE.md`.
- `make deploy` = bump version -> build -> commit, tag `vX.Y.Z`, push -> GitHub release with `clicker.apk` ->
  topics, homepage, Pages. Never create releases, tags or asset names by hand.
- Do not edit `store.mk` here. Edit `../ash-store/store-kit/store.mk`, then run `make store-sync` at the
  workspace root.
