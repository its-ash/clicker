import 'dart:async';

import 'package:flutter/foundation.dart';

import 'hid_keys.dart';
import 'hid_models.dart';
import 'hid_platform.dart';
import 'touchpad_engine.dart';

/// App-wide state of the Bluetooth link and every input action. Screens read [status] and call
/// the send methods; sends are silently dropped while not connected.
class HidStore extends ChangeNotifier implements TouchpadSink {
  HidStore(this._platform);

  final HidPlatform _platform;
  StreamSubscription<HidStatus>? _sub;

  HidStatus _status = const HidStatus();
  List<HostDevice> _hosts = const [];
  bool _permissionsGranted = false;
  bool _disposed = false;

  /// Mouse buttons held down (drag lock, or a button held on screen).
  int _held = 0;
  int _modifiers = 0;

  HidStatus get status => _status;
  List<HostDevice> get hosts => _hosts;
  bool get permissionsGranted => _permissionsGranted;
  bool get connected => _status.connected;
  int get heldButtons => _held;

  /// Modifier bits armed for the next key (Ctrl / Alt / Shift / Win toggles). Cleared after one key.
  int get modifiers => _modifiers;

  Future<void> start() async {
    _sub ??= _platform.states.listen(_onStatus, onError: (_) {});
    _status = await _platform.state();
    _permissionsGranted = await _platform.hasPermissions();
    _notify();
    if (_permissionsGranted) {
      await _platform.register();
      await refreshHosts();
    }
  }

  Future<bool> requestPermissions() async {
    _permissionsGranted = await _platform.requestPermissions();
    if (_permissionsGranted) {
      await _platform.register();
      _status = await _platform.state();
      await refreshHosts();
    }
    _notify();
    return _permissionsGranted;
  }

  void _onStatus(HidStatus s) {
    final wasConnected = _status.connected;
    _status = s;
    if (wasConnected && !s.connected) {
      _held = 0;
      _modifiers = 0;
    }
    _notify();
    refreshHosts();
  }

  Future<void> refreshHosts() async {
    if (!_permissionsGranted) return;
    _hosts = await _platform.bondedDevices();
    _notify();
  }

  Future<void> connect(HostDevice host) => _platform.connect(host.address).then((_) {});
  Future<bool> reconnect() => _platform.reconnect();
  Future<void> disconnect() => _platform.disconnect();
  Future<void> makeDiscoverable() => _platform.discoverable();
  Future<void> enableBluetooth() => _platform.enableBluetooth();
  Future<void> openBluetoothSettings() => _platform.openBluetoothSettings();

  Future<void> retryRegister() async {
    _status = await _platform.state();
    await _platform.register();
    _notify();
  }

  Future<void> setAutoReconnect(bool v) => _platform.setAutoReconnect(v);

  // --- keyboard ----------------------------------------------------------------------------

  void toggleModifier(int bit) {
    _modifiers ^= bit;
    _notify();
  }

  void _clearModifiers() {
    if (_modifiers == 0) return;
    _modifiers = 0;
    _notify();
  }

  /// One key with the armed modifiers (which are then released).
  void tapKey(int usage) {
    if (!connected) return;
    _platform.key(usage, modifiers: _modifiers);
    _clearModifiers();
  }

  /// A key with explicit modifiers, ignoring the armed ones (shortcuts).
  void shortcut(int usage, {int modifiers = 0}) {
    if (!connected) return;
    _platform.key(usage, modifiers: modifiers);
  }

  void typeText(String text) {
    if (!connected || text.isEmpty) return;
    _platform.text(text, modifiers: _modifiers);
    _clearModifiers();
  }

  // --- mouse (TouchpadSink) ----------------------------------------------------------------

  @override
  void move(int dx, int dy) {
    if (!connected) return;
    _platform.move(dx, dy, buttons: _held);
  }

  @override
  void scroll(int amount) {
    if (!connected) return;
    _platform.scroll(amount, buttons: _held);
  }

  @override
  void click(int button) {
    if (!connected) return;
    _platform.click(button);
  }

  /// Hold or release a mouse button (drag lock, press-and-hold buttons).
  void setButton(int button, bool down, {bool notify = true}) {
    final next = down ? (_held | button) : (_held & ~button);
    if (next == _held) return;
    _held = next;
    if (connected) _platform.buttons(_held);
    if (notify) _notify();
  }

  // --- media / presenter -------------------------------------------------------------------

  void consumer(int usage) {
    if (!connected) return;
    _platform.consumer(usage);
  }

  Future<void> setVolumeKeys({required bool enabled, int next = HidKey.right, int prev = HidKey.left}) =>
      _platform.setVolumeKeys(enabled: enabled, next: next, prev: prev);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
