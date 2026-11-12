import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/hid_keys.dart';
import '../hid/hid_store.dart';
import '../widgets/not_connected_banner.dart';

/// Media keys through the consumer control report.
class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key, required this.store, required this.onOpenHosts});

  final HidStore store;
  final VoidCallback onOpenHosts;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        Widget pad(String label, IconData icon, int usage, {bool primary = false}) => _MediaKey(
          label: label,
          icon: icon,
          primary: primary,
          onTap: () => store.consumer(usage),
        );
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            NotConnectedBanner(store: store, onOpenHosts: onOpenHosts),
            Row(
              children: [
                Expanded(child: pad('Previous', Icons.skip_previous_rounded, HidConsumer.prev)),
                const UiGap(UiSpace.md),
                Expanded(child: pad('Play / Pause', Icons.play_arrow_rounded, HidConsumer.playPause, primary: true)),
                const UiGap(UiSpace.md),
                Expanded(child: pad('Next', Icons.skip_next_rounded, HidConsumer.next)),
              ],
            ),
            const UiGap(UiSpace.md),
            Row(
              children: [
                Expanded(child: pad('Vol -', Icons.volume_down_rounded, HidConsumer.volumeDown)),
                const UiGap(UiSpace.md),
                Expanded(child: pad('Mute', Icons.volume_off_rounded, HidConsumer.mute)),
                const UiGap(UiSpace.md),
                Expanded(child: pad('Vol +', Icons.volume_up_rounded, HidConsumer.volumeUp)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MediaKey extends StatelessWidget {
  const _MediaKey({required this.label, required this.icon, required this.onTap, this.primary = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: UiCard(
        variant: primary ? UiCardVariant.filled : UiCardVariant.outlined,
        selected: primary,
        onTap: onTap,
        semanticLabel: label,
        padding: const EdgeInsets.all(UiSpace.sm),
        child: Center(
          child: UiColumn(
            gap: UiSpace.xs,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: primary ? context.colors.accent : context.colors.text),
              Text(label, style: context.text.labelMedium, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
