import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../hid/hid_keys.dart';
import '../hid/hid_store.dart';
import '../hid/keyboard_capture.dart';
import '../widgets/not_connected_banner.dart';

/// The phone's keyboard types on the host. Special keys and modifier toggles sit below.
class KeyboardScreen extends StatefulWidget {
  const KeyboardScreen({super.key, required this.store, required this.onOpenHosts});

  final HidStore store;
  final VoidCallback onOpenHosts;

  @override
  State<KeyboardScreen> createState() => _KeyboardScreenState();
}

class _KeyboardScreenState extends State<KeyboardScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _reset() {
    _controller.value = const TextEditingValue(
      text: KeyboardCapture.sentinel,
      selection: TextSelection.collapsed(offset: 1),
    );
  }

  void _onChanged(String value) {
    final input = KeyboardCapture.interpret(value);
    for (var i = 0; i < input.backspaces; i++) {
      widget.store.tapKey(HidKey.backspace);
    }
    widget.store.typeText(input.text);
    _reset();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final mods = store.modifiers;
        Widget key(String label, int usage) =>
            UiButton(label, size: UiSize.sm, variant: UiButtonVariant.secondary, onPressed: () => store.tapKey(usage));
        Widget mod(String label, int bit) => UiToggleButton(
          label,
          selected: mods & bit != 0,
          onChanged: (_) => store.toggleModifier(bit),
        );
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            NotConnectedBanner(store: store, onOpenHosts: widget.onOpenHosts),
            UiTextField(
              label: 'Type here',
              hint: 'Tap and type on the phone keyboard',
              controller: _controller,
              focusNode: _focus,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.send,
              onChanged: _onChanged,
              onSubmitted: (_) {
                store.tapKey(HidKey.enter);
                _focus.requestFocus();
              },
              helper: 'Characters go straight to the host. A toggle below applies to the next key only.',
            ),
            const UiGap(UiSpace.lg),
            Wrap(
              spacing: UiSpace.sm,
              runSpacing: UiSpace.sm,
              children: [
                mod('Ctrl', HidMod.ctrl),
                mod('Alt', HidMod.alt),
                mod('Shift', HidMod.shift),
                mod('Win', HidMod.gui),
              ],
            ),
            const UiGap(UiSpace.lg),
            Wrap(
              spacing: UiSpace.sm,
              runSpacing: UiSpace.sm,
              children: [
                key('Esc', HidKey.esc),
                key('Tab', HidKey.tab),
                key('Enter', HidKey.enter),
                key('Backspace', HidKey.backspace),
                key('Del', HidKey.delete),
                key('Home', HidKey.home),
                key('End', HidKey.end),
                key('PgUp', HidKey.pageUp),
                key('PgDn', HidKey.pageDown),
              ],
            ),
            const UiGap(UiSpace.lg),
            Center(
              child: SizedBox(
                width: 216,
                child: UiColumn(
                  gap: UiSpace.sm,
                  children: [
                    UiIconButton(Icons.keyboard_arrow_up_rounded, tooltip: 'Up', onPressed: () => store.tapKey(HidKey.up)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        UiIconButton(Icons.keyboard_arrow_left_rounded, tooltip: 'Left', onPressed: () => store.tapKey(HidKey.left)),
                        UiIconButton(Icons.keyboard_arrow_down_rounded, tooltip: 'Down', onPressed: () => store.tapKey(HidKey.down)),
                        UiIconButton(Icons.keyboard_arrow_right_rounded, tooltip: 'Right', onPressed: () => store.tapKey(HidKey.right)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
