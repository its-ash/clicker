import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/clicker_settings.dart';
import '../hid/hid_store.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store, required this.settings});

  final HidStore store;
  final ClickerSettings settings;

  @override
  Widget build(BuildContext context) {
    return UiScaffold(
      appBar: const UiAppBar(title: 'Settings'),
      scrollable: true,
      body: ListenableBuilder(
        listenable: Listenable.merge([store, settings]),
        builder: (context, _) => UiColumn(
          gap: UiSpace.lg,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UiListGroup(
              header: 'Connection',
              footer: 'When Clicker starts, it connects to the last host again by itself.',
              children: [
                UiSwitchTile(
                  'Reconnect automatically',
                  icon: Icons.sync_rounded,
                  value: store.status.autoReconnect,
                  onChanged: store.setAutoReconnect,
                ),
              ],
            ),
            UiListGroup(
              header: 'Touchpad',
              children: [
                UiSwitchTile(
                  'Natural scrolling',
                  subtitle: 'Two fingers up moves the page up.',
                  icon: Icons.swap_vert_rounded,
                  value: settings.naturalScroll,
                  onChanged: settings.setNaturalScroll,
                ),
              ],
            ),
            const UiAppearanceSection(),
            const UiUpdateSection(storeId: 'clicker'),
            const UiDeveloperSection(),
          ],
        ),
      ),
    );
  }
}
