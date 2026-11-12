/// What the system keyboard produced since the last reset.
class KeyboardInput {
  const KeyboardInput({this.text = '', this.backspaces = 0});

  final String text;
  final int backspaces;

  bool get isEmpty => text.isEmpty && backspaces == 0;
}

/// Reads the system keyboard through a text field that always holds one invisible sentinel
/// character. The field never accumulates text:
///
/// - typed characters come after the sentinel, are sent, and the field resets;
/// - Backspace deletes the sentinel (the value no longer starts with it) and is sent as Backspace.
abstract final class KeyboardCapture {
  static const String sentinel = '\u{200B}';

  static KeyboardInput interpret(String value) {
    if (value == sentinel) return const KeyboardInput();
    if (value.startsWith(sentinel)) {
      return KeyboardInput(text: value.substring(1).replaceAll(sentinel, ''));
    }
    final rest = value.replaceAll(sentinel, '');
    if (rest.isEmpty) return const KeyboardInput(backspaces: 1);
    // The sentinel was replaced (for example a selection was typed over): treat it as typed text.
    return KeyboardInput(text: rest);
  }
}
