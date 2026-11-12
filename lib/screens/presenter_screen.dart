import 'dart:async';

import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/clicker_settings.dart';
import '../hid/format.dart';
import '../hid/hid_keys.dart';
import '../hid/hid_store.dart';
import '../widgets/not_connected_banner.dart';

/// Slideshow remote: big Next / Previous, start, end, black screen, optional timer.
class PresenterScreen extends StatefulWidget {
  const PresenterScreen({super.key, required this.store, required this.settings, required this.onOpenHosts});

  final HidStore store;
  final ClickerSettings settings;
  final VoidCallback onOpenHosts;

  @override
  State<PresenterScreen> createState() => _PresenterScreenState();
}

class _PresenterScreenState extends State<PresenterScreen> {
  Timer? _ticker;
  final _watch = Stopwatch();

  bool get _running => _watch.isRunning;

  void _toggleTimer() {
    setState(() {
      if (_watch.isRunning) {
        _watch.stop();
        _ticker?.cancel();
      } else {
        _watch.start();
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
      }
    });
  }

  void _resetTimer() {
    setState(() {
      _watch.reset();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.settings]),
      builder: (context, _) {
        final store = widget.store;
        final settings = widget.settings;
        final keys = settings.slideKeys;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            NotConnectedBanner(store: store, onOpenHosts: widget.onOpenHosts),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _BigKey(
                    label: 'Previous',
                    icon: Icons.chevron_left_rounded,
                    onTap: () => store.tapKey(keys.prev),
                  ),
                ),
                const UiGap(UiSpace.md),
                Expanded(
                  flex: 3,
                  child: _BigKey(
                    label: 'Next',
                    icon: Icons.chevron_right_rounded,
                    primary: true,
                    onTap: () => store.tapKey(keys.next),
                  ),
                ),
              ],
            ),
            const UiGap(UiSpace.md),
            Row(
              children: [
                Expanded(
                  child: UiButton(
                    'Start',
                    icon: Icons.slideshow_rounded,
                    variant: UiButtonVariant.secondary,
                    expand: true,
                    onPressed: () => store.shortcut(HidKey.f5),
                  ),
                ),
                const UiGap(UiSpace.sm),
                Expanded(
                  child: UiButton(
                    'End',
                    icon: Icons.stop_rounded,
                    variant: UiButtonVariant.secondary,
                    expand: true,
                    onPressed: () => store.shortcut(HidKey.esc),
                  ),
                ),
                const UiGap(UiSpace.sm),
                Expanded(
                  child: UiButton(
                    'Black',
                    icon: Icons.brightness_1_rounded,
                    variant: UiButtonVariant.secondary,
                    expand: true,
                    onPressed: () => store.shortcut(HidKey.b),
                  ),
                ),
              ],
            ),
            const UiGap(UiSpace.lg),
            if (settings.showTimer) ...[
              UiCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatElapsed(_watch.elapsed),
                        style: context.text.headlineMedium,
                      ),
                    ),
                    UiButton(
                      _running ? 'Pause' : 'Start',
                      size: UiSize.sm,
                      icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      onPressed: _toggleTimer,
                    ),
                    const UiGap(UiSpace.sm),
                    UiIconButton(Icons.restart_alt_rounded, tooltip: 'Reset timer', onPressed: _resetTimer),
                  ],
                ),
              ),
              const UiGap(UiSpace.lg),
            ],
            UiListGroup(
              header: 'Presenter options',
              children: [
                UiSwitchTile(
                  'Volume keys change slides',
                  subtitle: 'Volume down is next, volume up is previous while this tab is open.',
                  icon: Icons.volume_up_rounded,
                  value: settings.volumeKeys,
                  onChanged: settings.setVolumeKeys,
                ),
                UiSwitchTile(
                  'Show timer',
                  icon: Icons.timer_outlined,
                  value: settings.showTimer,
                  onChanged: settings.setShowTimer,
                ),
              ],
            ),
            const UiGap(UiSpace.md),
            UiSegmentedControl<SlideKeys>(
              const [
                UiSegment(SlideKeys.arrows, label: 'Arrow keys'),
                UiSegment(SlideKeys.pages, label: 'Page Up / Down'),
              ],
              value: keys,
              expand: true,
              onChanged: settings.setSlideKeys,
            ),
          ],
        );
      },
    );
  }
}

class _BigKey extends StatelessWidget {
  const _BigKey({required this.label, required this.icon, required this.onTap, this.primary = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 220,
      child: UiCard(
        variant: primary ? UiCardVariant.filled : UiCardVariant.outlined,
        selected: primary,
        onTap: onTap,
        semanticLabel: label,
        child: Center(
          child: UiColumn(
            gap: UiSpace.sm,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 72, color: primary ? c.accent : c.text),
              Text(label, style: context.text.titleLarge),
            ],
          ),
        ),
      ),
    );
  }
}
