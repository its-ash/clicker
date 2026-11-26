import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/clicker_settings.dart';
import '../hid/hid_keys.dart';
import '../hid/hid_store.dart';
import '../hid/touchpad_engine.dart';
import '../widgets/not_connected_banner.dart';

/// One finger moves, tap clicks, two-finger tap right-clicks, two-finger drag scrolls.
class TouchpadScreen extends StatefulWidget {
  const TouchpadScreen({super.key, required this.store, required this.settings, required this.onOpenHosts});

  final HidStore store;
  final ClickerSettings settings;
  final VoidCallback onOpenHosts;

  @override
  State<TouchpadScreen> createState() => _TouchpadScreenState();
}

class _TouchpadScreenState extends State<TouchpadScreen> {
  late final TouchpadEngine _engine = TouchpadEngine(widget.store);

  @override
  void dispose() {
    _engine.cancel();
    widget.store.setButton(HidButton.left | HidButton.right, false, notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.settings]),
      builder: (context, _) {
        final store = widget.store;
        _engine
          ..sensitivity = widget.settings.sensitivity
          ..naturalScroll = widget.settings.naturalScroll;
        final dragLock = store.heldButtons & HidButton.left != 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NotConnectedBanner(store: store, onOpenHosts: widget.onOpenHosts),
            Expanded(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _engine.down(e.pointer, e.localPosition, e.timeStamp),
                onPointerMove: (e) => _engine.moved(e.pointer, e.localPosition),
                onPointerUp: (e) => _engine.up(e.pointer, e.timeStamp),
                onPointerCancel: (e) => _engine.cancelPointer(e.pointer),
                child: UiSurface(
                  tone: dragLock ? UiStatus.accent : null,
                  child: SizedBox.expand(
                    child: Center(
                      child: Text(
                        dragLock
                            ? 'Drag lock on. Move to drag.'
                            : 'Move with one finger\nTap to click\nTwo-finger tap to right-click\nTwo fingers up or down to scroll',
                        textAlign: TextAlign.center,
                        style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const UiGap(UiSpace.md),
            Row(
              children: [
                Expanded(child: _HoldButton(label: 'Left', store: store, button: HidButton.left)),
                const UiGap(UiSpace.md),
                Expanded(child: _HoldButton(label: 'Right', store: store, button: HidButton.right)),
              ],
            ),
            const UiGap(UiSpace.md),
            Row(
              children: [
                UiToggleButton(
                  'Drag lock',
                  icon: Icons.open_with_rounded,
                  selected: dragLock,
                  onChanged: (v) => store.setButton(HidButton.left, v),
                ),
                const UiGap(UiSpace.md),
                Expanded(
                  child: UiSlider(
                    label: 'Speed',
                    value: widget.settings.sensitivity,
                    min: ClickerSettings.minSensitivity,
                    max: ClickerSettings.maxSensitivity,
                    format: (v) => '${v.toStringAsFixed(1)}x',
                    onChanged: widget.settings.setSensitivity,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// A mouse button that stays down while the finger does (so it can drag).
class _HoldButton extends StatelessWidget {
  const _HoldButton({required this.label, required this.store, required this.button});

  final String label;
  final HidStore store;
  final int button;

  @override
  Widget build(BuildContext context) {
    final down = store.heldButtons & button != 0;
    return Listener(
      onPointerDown: (_) => store.setButton(button, true),
      onPointerUp: (_) => store.setButton(button, false),
      onPointerCancel: (_) => store.setButton(button, false),
      child: IgnorePointer(
        child: UiButton(
          label,
          size: UiSize.lg,
          expand: true,
          variant: down ? UiButtonVariant.primary : UiButtonVariant.secondary,
          onPressed: () {},
        ),
      ),
    );
  }
}
