import 'dart:async';

import 'package:clicker/hid/hid_keys.dart';
import 'package:clicker/hid/hid_models.dart';
import 'package:clicker/hid/hid_platform.dart';
import 'package:clicker/hid/hid_store.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePlatform implements HidPlatform {
  final controller = StreamController<HidStatus>.broadcast();
  final calls = <String>[];
  bool granted = true;
  HidStatus current = const HidStatus(state: HidState.idle);

  @override
  Stream<HidStatus> get states => controller.stream;
  @override
  Future<HidStatus> state() async => current;
  @override
  Future<bool> hasPermissions() async => granted;
  @override
  Future<bool> requestPermissions() async {
    calls.add('requestPermissions');
    granted = true;
    return true;
  }

  @override
  Future<void> register() async => calls.add('register');
  @override
  Future<List<HostDevice>> bondedDevices() async => const [HostDevice(name: 'Laptop', address: 'AA')];
  @override
  Future<void> discoverable() async => calls.add('discoverable');
  @override
  Future<void> enableBluetooth() async {}
  @override
  Future<void> openBluetoothSettings() async {}
  @override
  Future<bool> connect(String address) async {
    calls.add('connect:$address');
    return true;
  }

  @override
  Future<bool> reconnect() async => true;
  @override
  Future<void> disconnect() async => calls.add('disconnect');
  @override
  Future<void> setAutoReconnect(bool value) async {}
  @override
  Future<void> key(int usage, {int modifiers = 0}) async => calls.add('key:$usage:$modifiers');
  @override
  Future<void> text(String text, {int modifiers = 0}) async => calls.add('text:$text:$modifiers');
  @override
  Future<void> move(int dx, int dy, {int buttons = 0}) async => calls.add('move:$dx:$dy:$buttons');
  @override
  Future<void> buttons(int mask) async => calls.add('buttons:$mask');
  @override
  Future<void> click(int button) async => calls.add('click:$button');
  @override
  Future<void> scroll(int amount, {int buttons = 0}) async => calls.add('scroll:$amount:$buttons');
  @override
  Future<void> consumer(int usage) async => calls.add('consumer:$usage');
  @override
  Future<void> setVolumeKeys({required bool enabled, int next = 0, int prev = 0}) async =>
      calls.add('volume:$enabled:$next:$prev');
}

void main() {
  late FakePlatform platform;
  late HidStore store;

  Future<void> connect() async {
    platform.controller.add(const HidStatus(state: HidState.connected, hostName: 'Laptop'));
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    platform = FakePlatform();
    store = HidStore(platform);
    await store.start();
  });

  tearDown(() => store.dispose());

  test('start registers the HID device when permissions are granted and loads hosts', () {
    expect(platform.calls, contains('register'));
    expect(store.hosts.single.name, 'Laptop');
  });

  test('without permission nothing is registered until requested', () async {
    final p = FakePlatform()..granted = false;
    final s = HidStore(p);
    await s.start();
    expect(p.calls, isNot(contains('register')));
    expect(s.permissionsGranted, isFalse);
    expect(await s.requestPermissions(), isTrue);
    expect(p.calls, contains('register'));
    s.dispose();
  });

  test('sends are dropped while not connected', () {
    store.tapKey(HidKey.enter);
    store.typeText('hi');
    store.move(1, 1);
    store.consumer(HidConsumer.mute);
    expect(platform.calls.where((c) => c.startsWith('key') || c.startsWith('text') || c.startsWith('move') || c.startsWith('consumer')), isEmpty);
  });

  test('connected: keys, text, mouse and media reach the platform', () async {
    await connect();
    store.tapKey(HidKey.enter);
    store.typeText('hi');
    store.move(3, -4);
    store.scroll(2);
    store.click(HidButton.left);
    store.consumer(HidConsumer.playPause);
    expect(platform.calls, containsAll(['key:40:0', 'text:hi:0', 'move:3:-4:0', 'scroll:2:0', 'click:1', 'consumer:205']));
  });

  test('armed modifiers apply to one key, then clear', () async {
    await connect();
    store.toggleModifier(HidMod.ctrl);
    store.toggleModifier(HidMod.shift);
    expect(store.modifiers, HidMod.ctrl | HidMod.shift);
    store.typeText('c');
    expect(platform.calls, contains('text:c:3'));
    expect(store.modifiers, 0);
  });

  test('shortcut ignores armed modifiers', () async {
    await connect();
    store.toggleModifier(HidMod.alt);
    store.shortcut(HidKey.f5);
    expect(platform.calls, contains('key:62:0'));
    expect(store.modifiers, HidMod.alt);
  });

  test('drag lock holds the button and moves carry it', () async {
    await connect();
    store.setButton(HidButton.left, true);
    store.move(5, 5);
    store.setButton(HidButton.left, false);
    expect(platform.calls, containsAllInOrder(['buttons:1', 'move:5:5:1', 'buttons:0']));
  });

  test('disconnect clears held buttons and modifiers', () async {
    await connect();
    store.setButton(HidButton.left, true);
    store.toggleModifier(HidMod.gui);
    platform.controller.add(const HidStatus(state: HidState.idle));
    await Future<void>.delayed(Duration.zero);
    expect(store.heldButtons, 0);
    expect(store.modifiers, 0);
    expect(store.connected, isFalse);
  });
}
