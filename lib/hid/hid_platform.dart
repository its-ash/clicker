import 'package:flutter/services.dart';

import 'hid_models.dart';

/// What the app needs from the native side. Faked in tests.
abstract class HidPlatform {
  Stream<HidStatus> get states;
  Future<HidStatus> state();
  Future<bool> hasPermissions();
  Future<bool> requestPermissions();
  Future<void> register();
  Future<List<HostDevice>> bondedDevices();
  Future<void> discoverable();
  Future<void> enableBluetooth();
  Future<void> openBluetoothSettings();
  Future<bool> connect(String address);
  Future<bool> reconnect();
  Future<void> disconnect();
  Future<void> setAutoReconnect(bool value);

  Future<void> key(int usage, {int modifiers = 0});
  Future<void> text(String text, {int modifiers = 0});
  Future<void> move(int dx, int dy, {int buttons = 0});
  Future<void> buttons(int mask);
  Future<void> click(int button);
  Future<void> scroll(int amount, {int buttons = 0});
  Future<void> consumer(int usage);
  Future<void> setVolumeKeys({required bool enabled, int next = 0, int prev = 0});
}

/// Talks to `MainActivity.kt` over `com.itsash.clicker/control` and `/state`.
class MethodChannelHidPlatform implements HidPlatform {
  static const _control = MethodChannel('com.itsash.clicker/control');
  static const _events = EventChannel('com.itsash.clicker/state');

  @override
  Stream<HidStatus> get states =>
      _events.receiveBroadcastStream().map((e) => HidStatus.fromMap(e as Map<dynamic, dynamic>));

  Future<void> _void(String method, [Map<String, Object?>? args]) async {
    try {
      await _control.invokeMethod<void>(method, args);
    } on PlatformException {
      // A failed send must never crash the UI; the state stream shows real problems.
    } on MissingPluginException {
      // Not on Android (tests, desktop).
    }
  }

  Future<bool> _bool(String method, [Map<String, Object?>? args]) async {
    try {
      return await _control.invokeMethod<bool>(method, args) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<HidStatus> state() async {
    try {
      final m = await _control.invokeMethod<Map<dynamic, dynamic>>('state');
      return m == null ? const HidStatus() : HidStatus.fromMap(m);
    } on PlatformException {
      return const HidStatus(state: HidState.unsupported);
    } on MissingPluginException {
      return const HidStatus(state: HidState.unsupported, message: 'Bluetooth keyboard mode needs Android.');
    }
  }

  @override
  Future<bool> hasPermissions() => _bool('hasPermissions');

  @override
  Future<bool> requestPermissions() => _bool('requestPermissions');

  @override
  Future<void> register() => _void('register');

  @override
  Future<List<HostDevice>> bondedDevices() async {
    try {
      final list = await _control.invokeMethod<List<dynamic>>('bondedDevices') ?? const [];
      return [for (final m in list) HostDevice.fromMap(m as Map<dynamic, dynamic>)];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<void> discoverable() => _void('discoverable');

  @override
  Future<void> enableBluetooth() => _void('enableBluetooth');

  @override
  Future<void> openBluetoothSettings() => _void('openBluetoothSettings');

  @override
  Future<bool> connect(String address) => _bool('connect', {'address': address});

  @override
  Future<bool> reconnect() => _bool('reconnect');

  @override
  Future<void> disconnect() => _void('disconnect');

  @override
  Future<void> setAutoReconnect(bool value) => _void('setAutoReconnect', {'value': value});

  @override
  Future<void> key(int usage, {int modifiers = 0}) => _void('key', {'usage': usage, 'modifiers': modifiers});

  @override
  Future<void> text(String text, {int modifiers = 0}) => _void('text', {'text': text, 'modifiers': modifiers});

  @override
  Future<void> move(int dx, int dy, {int buttons = 0}) => _void('move', {'dx': dx, 'dy': dy, 'buttons': buttons});

  @override
  Future<void> buttons(int mask) => _void('buttons', {'mask': mask});

  @override
  Future<void> click(int button) => _void('click', {'button': button});

  @override
  Future<void> scroll(int amount, {int buttons = 0}) => _void('scroll', {'amount': amount, 'buttons': buttons});

  @override
  Future<void> consumer(int usage) => _void('consumer', {'usage': usage});

  @override
  Future<void> setVolumeKeys({required bool enabled, int next = 0, int prev = 0}) =>
      _void('setVolumeKeys', {'enabled': enabled, 'next': next, 'prev': prev});
}
