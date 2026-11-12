import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import 'hid/clicker_settings.dart';
import 'hid/hid_platform.dart';
import 'hid/hid_store.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await ClickerSettings.load();
  runApp(ClickerApp(store: HidStore(MethodChannelHidPlatform()), settings: settings));
}

class ClickerApp extends StatelessWidget {
  const ClickerApp({super.key, required this.store, required this.settings});

  final HidStore store;
  final ClickerSettings settings;

  @override
  Widget build(BuildContext context) {
    return UiApp(
      title: 'Clicker',
      home: HomeScreen(store: store, settings: settings),
    );
  }
}
