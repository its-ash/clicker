import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/hid_store.dart';

/// Shown at the top of the control screens while no host is connected.
class NotConnectedBanner extends StatelessWidget {
  const NotConnectedBanner({super.key, required this.store, required this.onOpenHosts});

  final HidStore store;
  final VoidCallback onOpenHosts;

  @override
  Widget build(BuildContext context) {
    if (store.connected) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: UiSpace.md),
      child: UiAlert(
        'Connect to a laptop, tablet or TV first. Your taps below are ignored until then.',
        title: 'Not connected',
        status: UiStatus.warning,
        action: UiButton('Open Hosts', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: onOpenHosts),
      ),
    );
  }
}
