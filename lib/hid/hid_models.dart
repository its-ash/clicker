/// Connection state reported by the native HID controller (`HidController.stateName`).
enum HidState {
  unsupported,
  bluetoothOff,
  noPermission,
  starting,
  idle,
  connecting,
  connected;

  static HidState parse(String? s) => switch (s) {
    'unsupported' => unsupported,
    'bluetooth_off' => bluetoothOff,
    'no_permission' => noPermission,
    'idle' => idle,
    'connecting' => connecting,
    'connected' => connected,
    _ => starting,
  };
}

/// Snapshot of the HID link. Wire format: see `HidController.stateMap` in Kotlin.
class HidStatus {
  const HidStatus({
    this.state = HidState.starting,
    this.message,
    this.hostName,
    this.hostAddress,
    this.lastAddress,
    this.lastName,
    this.autoReconnect = true,
  });

  final HidState state;
  final String? message;
  final String? hostName;
  final String? hostAddress;
  final String? lastAddress;
  final String? lastName;
  final bool autoReconnect;

  bool get connected => state == HidState.connected;

  factory HidStatus.fromMap(Map<dynamic, dynamic> m) => HidStatus(
    state: HidState.parse(m['state'] as String?),
    message: m['message'] as String?,
    hostName: m['hostName'] as String?,
    hostAddress: m['hostAddress'] as String?,
    lastAddress: m['lastAddress'] as String?,
    lastName: m['lastName'] as String?,
    autoReconnect: m['autoReconnect'] as bool? ?? true,
  );
}

/// A paired Bluetooth device the phone can connect to.
class HostDevice {
  const HostDevice({required this.name, required this.address, this.connected = false, this.last = false});

  final String name;
  final String address;
  final bool connected;
  final bool last;

  factory HostDevice.fromMap(Map<dynamic, dynamic> m) => HostDevice(
    name: m['name'] as String? ?? (m['address'] as String? ?? ''),
    address: m['address'] as String? ?? '',
    connected: m['connected'] as bool? ?? false,
    last: m['last'] as bool? ?? false,
  );
}
