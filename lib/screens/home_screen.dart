import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/clicker_settings.dart';
import '../hid/hid_models.dart';
import '../hid/hid_store.dart';
import 'hosts_screen.dart';
import 'keyboard_screen.dart';
import 'media_screen.dart';
import 'presenter_screen.dart';
import 'settings_screen.dart';
import 'touchpad_screen.dart';

const int _presenterTab = 3;

/// Five tabs (Hosts, Touchpad, Keyboard, Presenter, Media) over one shared [HidStore].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.settings});

  final HidStore store;
  final ClickerSettings settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _tab = 0;
  bool _volumeBound = false;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.store.start();
    widget.store.addListener(_syncVolume);
    widget.settings.addListener(_syncVolume);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.removeListener(_syncVolume);
    widget.settings.removeListener(_syncVolume);
    widget.store.setVolumeKeys(enabled: false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.store.refreshHosts();
      widget.store.start();
    }
  }

  /// Volume keys act as slide keys only on the Presenter tab while connected.
  void _syncVolume() {
    final want = !_settingsOpen && _tab == _presenterTab && widget.settings.volumeKeys && widget.store.connected;
    final keys = widget.settings.slideKeys;
    if (want == _volumeBound && !want) return;
    _volumeBound = want;
    widget.store.setVolumeKeys(enabled: want, next: keys.next, prev: keys.prev);
  }

  void _goTo(int i) {
    setState(() => _tab = i);
    _syncVolume();
  }

  Future<void> _openSettings() async {
    // Volume keys keep their normal job outside the Presenter tab.
    _settingsOpen = true;
    _syncVolume();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SettingsScreen(store: widget.store, settings: widget.settings)),
    );
    _settingsOpen = false;
    if (mounted) _syncVolume();
  }

  static const _items = [
    UiNavItem(Icons.bluetooth_outlined, 'Hosts', selectedIcon: Icons.bluetooth_connected_rounded),
    UiNavItem(Icons.touch_app_outlined, 'Touchpad', selectedIcon: Icons.touch_app_rounded),
    UiNavItem(Icons.keyboard_outlined, 'Keyboard', selectedIcon: Icons.keyboard_rounded),
    UiNavItem(Icons.slideshow_outlined, 'Presenter', selectedIcon: Icons.slideshow_rounded),
    UiNavItem(Icons.play_circle_outline_rounded, 'Media', selectedIcon: Icons.play_circle_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = widget.store.status;
        final subtitle = switch (s.state) {
          HidState.connected => 'Connected to ${s.hostName ?? 'host'}',
          HidState.connecting => 'Connecting...',
          HidState.unsupported => 'Bluetooth keyboard mode unavailable',
          _ => 'Not connected',
        };
        void openHosts() => _goTo(0);
        return UiScaffold(
          appBar: UiAppBar(
            title: 'Clicker',
            subtitle: subtitle,
            actions: [UiIconButton(Icons.settings_rounded, tooltip: 'Settings', onPressed: _openSettings)],
          ),
          bottomBar: UiBottomNav(items: _items, index: _tab, onChanged: _goTo),
          body: IndexedStack(
            index: _tab,
            children: [
              HostsScreen(store: widget.store),
              TouchpadScreen(store: widget.store, settings: widget.settings, onOpenHosts: openHosts),
              KeyboardScreen(store: widget.store, onOpenHosts: openHosts),
              PresenterScreen(store: widget.store, settings: widget.settings, onOpenHosts: openHosts),
              MediaScreen(store: widget.store, onOpenHosts: openHosts),
            ],
          ),
        );
      },
    );
  }
}
