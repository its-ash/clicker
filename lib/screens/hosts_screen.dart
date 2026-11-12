import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/hid_models.dart';
import '../hid/hid_store.dart';

/// Pair, connect and disconnect. Handles every "cannot work yet" state with a clear message.
class HostsScreen extends StatelessWidget {
  const HostsScreen({super.key, required this.store});

  final HidStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.status;
    return switch (s.state) {
      HidState.unsupported => _Unsupported(message: s.message, onRetry: store.retryRegister),
      HidState.noPermission => _Centered(
        UiEmptyState(
          title: 'Allow Bluetooth',
          message: 'Clicker needs Bluetooth permission to appear as a keyboard and mouse, and notifications to show the connection.',
          icon: Icons.bluetooth_rounded,
          action: UiButton('Allow', icon: Icons.check_rounded, onPressed: store.requestPermissions),
        ),
      ),
      HidState.bluetoothOff => _Centered(
        UiEmptyState(
          title: 'Bluetooth is off',
          message: 'Turn Bluetooth on to connect to your laptop, tablet or TV.',
          icon: Icons.bluetooth_disabled_rounded,
          action: UiButton('Turn on Bluetooth', icon: Icons.bluetooth_rounded, onPressed: store.enableBluetooth),
        ),
      ),
      HidState.starting => const _Centered(UiSpinner()),
      _ => store.permissionsGranted ? _Hosts(store: store) : _Centered(
        UiEmptyState(
          title: 'Allow Bluetooth',
          message: 'Clicker needs Bluetooth permission to list paired devices.',
          icon: Icons.bluetooth_rounded,
          action: UiButton('Allow', icon: Icons.check_rounded, onPressed: store.requestPermissions),
        ),
      ),
    };
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(child: child));
}

/// Message for phones where BluetoothHidDevice is missing or registerApp fails.
class _Unsupported extends StatelessWidget {
  const _Unsupported({this.message, required this.onRetry});

  final String? message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return _Centered(
      UiErrorState(
        title: 'This phone does not support Bluetooth keyboard mode',
        message: 'Clicker needs the Bluetooth HID device profile (Android 9 or newer). '
            'Some phones turn it off or do not include it.'
            '${message == null ? '' : '\n\nDetails: $message'}',
        icon: Icons.keyboard_alt_outlined,
        retryLabel: 'Try again',
        onRetry: onRetry,
      ),
    );
  }
}

class _Hosts extends StatelessWidget {
  const _Hosts({required this.store});

  final HidStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.status;
    final connecting = s.state == HidState.connecting;
    final (label, tone) = switch (s.state) {
      HidState.connected => ('Connected to ${s.hostName ?? 'host'}', UiStatus.success),
      HidState.connecting => ('Connecting...', UiStatus.info),
      _ => ('Not connected', UiStatus.neutral),
    };
    return RefreshIndicator(
      onRefresh: store.refreshHosts,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UiCard(
            child: UiColumn(
              gap: UiSpace.md,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(label, style: context.text.titleMedium)),
                    UiStatusPill(
                      s.connected ? 'Live' : (connecting ? 'Wait' : 'Idle'),
                      status: tone,
                      pulse: s.connected || connecting,
                    ),
                  ],
                ),
                if (s.connected)
                  UiButton('Disconnect', variant: UiButtonVariant.outline, icon: Icons.link_off_rounded, onPressed: store.disconnect)
                else ...[
                  UiButton(
                    'Make discoverable',
                    icon: Icons.bluetooth_searching_rounded,
                    onPressed: store.makeDiscoverable,
                  ),
                  if (s.lastAddress != null)
                    UiButton(
                      'Reconnect to ${s.lastName ?? 'last host'}',
                      variant: UiButtonVariant.outline,
                      icon: Icons.history_rounded,
                      loading: connecting,
                      onPressed: store.reconnect,
                    ),
                ],
              ],
            ),
          ),
          const UiGap(UiSpace.lg),
          UiListGroup(
            header: 'Paired devices',
            footer: store.hosts.isEmpty
                ? null
                : 'Tap a device to connect. Your laptop, tablet or TV must be paired with this phone first.',
            children: [
              for (final h in store.hosts)
                UiListTile(
                  h.name,
                  subtitle: h.last && !h.connected ? 'Last used' : null,
                  icon: Icons.computer_rounded,
                  iconStatus: h.connected ? UiStatus.success : UiStatus.accent,
                  trailing: h.connected ? const UiStatusPill('Connected', status: UiStatus.success) : null,
                  chevron: !h.connected,
                  onTap: h.connected ? null : () => store.connect(h),
                ),
              if (store.hosts.isEmpty)
                const UiListTile('No paired devices yet', subtitle: 'Follow the steps below to pair one.', icon: Icons.info_outline_rounded),
            ],
          ),
          const UiGap(UiSpace.lg),
          UiListGroup(
            header: 'Pair a new device',
            footer: '1. Tap Make discoverable.\n'
                '2. On your laptop, tablet or TV open Bluetooth settings and add a new device.\n'
                '3. Pick this phone and confirm the code. Then tap it in the list above if it does not connect by itself.',
            children: [
              UiListTile(
                'Open Bluetooth settings',
                icon: Icons.settings_bluetooth_rounded,
                chevron: true,
                onTap: store.openBluetoothSettings,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
