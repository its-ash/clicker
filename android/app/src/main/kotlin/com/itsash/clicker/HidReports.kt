package com.itsash.clicker

/**
 * Pure HID helpers (no Android types, JVM tested): the combined report descriptor, report builders
 * and the ASCII -> usage table.
 *
 * Report ids: 1 keyboard (8 bytes), 2 mouse (4 bytes), 3 consumer control (2 bytes).
 * BluetoothHidDevice.sendReport takes the id separately, so the builders return the payload only.
 */
object HidReports {
    const val ID_KEYBOARD = 1
    const val ID_MOUSE = 2
    const val ID_CONSUMER = 3

    const val KEYBOARD_SIZE = 8
    const val MOUSE_SIZE = 4
    const val CONSUMER_SIZE = 2

    // Modifier bits of the keyboard report.
    const val MOD_CTRL = 0x01
    const val MOD_SHIFT = 0x02
    const val MOD_ALT = 0x04
    const val MOD_GUI = 0x08

    // Mouse button bits.
    const val BTN_LEFT = 0x01
    const val BTN_RIGHT = 0x02
    const val BTN_MIDDLE = 0x04

    /** Largest relative step one mouse report can carry. */
    const val MOUSE_MAX = 127

    private fun b(vararg v: Int): ByteArray = ByteArray(v.size) { v[it].toByte() }

    /** Keyboard (id 1) + mouse with wheel (id 2) + consumer control (id 3). */
    val DESCRIPTOR: ByteArray = b(
        // Keyboard
        0x05, 0x01, 0x09, 0x06, 0xA1, 0x01, 0x85, ID_KEYBOARD,
        0x05, 0x07, 0x19, 0xE0, 0x29, 0xE7, 0x15, 0x00, 0x25, 0x01, 0x75, 0x01, 0x95, 0x08, 0x81, 0x02, // modifiers
        0x95, 0x01, 0x75, 0x08, 0x81, 0x01, // reserved
        0x95, 0x05, 0x75, 0x01, 0x05, 0x08, 0x19, 0x01, 0x29, 0x05, 0x91, 0x02, // LEDs out
        0x95, 0x01, 0x75, 0x03, 0x91, 0x01, // LED padding
        0x95, 0x06, 0x75, 0x08, 0x15, 0x00, 0x25, 0x65, 0x05, 0x07, 0x19, 0x00, 0x29, 0x65, 0x81, 0x00, // keys
        0xC0,
        // Mouse
        0x05, 0x01, 0x09, 0x02, 0xA1, 0x01, 0x85, ID_MOUSE, 0x09, 0x01, 0xA1, 0x00,
        0x05, 0x09, 0x19, 0x01, 0x29, 0x03, 0x15, 0x00, 0x25, 0x01, 0x95, 0x03, 0x75, 0x01, 0x81, 0x02, // buttons
        0x95, 0x01, 0x75, 0x05, 0x81, 0x01, // padding
        0x05, 0x01, 0x09, 0x30, 0x09, 0x31, 0x09, 0x38, 0x15, 0x81, 0x25, 0x7F, 0x75, 0x08, 0x95, 0x03, 0x81, 0x06, // x y wheel
        0xC0, 0xC0,
        // Consumer control
        0x05, 0x0C, 0x09, 0x01, 0xA1, 0x01, 0x85, ID_CONSUMER,
        0x15, 0x00, 0x26, 0xFF, 0x03, 0x19, 0x00, 0x2A, 0xFF, 0x03, 0x75, 0x10, 0x95, 0x01, 0x81, 0x00,
        0xC0,
    )

    // Keyboard usages (HID usage page 0x07).
    const val KEY_ENTER = 0x28
    const val KEY_ESC = 0x29
    const val KEY_BACKSPACE = 0x2A
    const val KEY_TAB = 0x2B
    const val KEY_SPACE = 0x2C
    const val KEY_B = 0x05
    const val KEY_F5 = 0x3E
    const val KEY_HOME = 0x4A
    const val KEY_PAGE_UP = 0x4B
    const val KEY_DELETE = 0x4C
    const val KEY_END = 0x4D
    const val KEY_PAGE_DOWN = 0x4E
    const val KEY_RIGHT = 0x4F
    const val KEY_LEFT = 0x50
    const val KEY_DOWN = 0x51
    const val KEY_UP = 0x52

    // Consumer usages (usage page 0x0C).
    const val CONSUMER_NONE = 0x0000
    const val CONSUMER_NEXT = 0x00B5
    const val CONSUMER_PREV = 0x00B6
    const val CONSUMER_PLAY_PAUSE = 0x00CD
    const val CONSUMER_MUTE = 0x00E2
    const val CONSUMER_VOLUME_UP = 0x00E9
    const val CONSUMER_VOLUME_DOWN = 0x00EA

    /** Keyboard report: modifier byte, reserved, up to 6 pressed keys (extra keys are dropped). */
    fun keyboard(modifiers: Int, keys: IntArray = IntArray(0)): ByteArray {
        val r = ByteArray(KEYBOARD_SIZE)
        r[0] = (modifiers and 0xFF).toByte()
        var n = 0
        for (k in keys) {
            if (k !in 1..0x65 || n == 6) continue
            r[2 + n] = k.toByte()
            n++
        }
        return r
    }

    fun keyboardRelease(): ByteArray = ByteArray(KEYBOARD_SIZE)

    fun clampDelta(v: Int): Int = v.coerceIn(-MOUSE_MAX, MOUSE_MAX)

    /** Mouse report. dx, dy and wheel are clamped to -127..127 (signed bytes). */
    fun mouse(buttons: Int, dx: Int, dy: Int, wheel: Int = 0): ByteArray = b(
        buttons and 0x07,
        clampDelta(dx) and 0xFF,
        clampDelta(dy) and 0xFF,
        clampDelta(wheel) and 0xFF,
    )

    /** Splits a long movement into reports of at most 127 per axis. Empty for (0, 0). */
    fun splitMove(dx: Int, dy: Int): List<Pair<Int, Int>> {
        val out = ArrayList<Pair<Int, Int>>()
        var x = dx
        var y = dy
        while (x != 0 || y != 0) {
            val sx = clampDelta(x)
            val sy = clampDelta(y)
            out.add(sx to sy)
            x -= sx
            y -= sy
        }
        return out
    }

    /** Consumer report: one 16-bit usage, little endian. 0 releases. */
    fun consumer(usage: Int): ByteArray {
        val u = usage.coerceIn(0, 0x3FF)
        return b(u and 0xFF, (u shr 8) and 0xFF)
    }

    /** One key press: the usage and whether Shift is needed. */
    data class Stroke(val usage: Int, val shift: Boolean)

    /** US layout: printable ASCII, newline and tab to a stroke. Null when the host cannot type it. */
    fun strokeFor(c: Char): Stroke? {
        return when (c) {
            in 'a'..'z' -> Stroke(0x04 + (c - 'a'), false)
            in 'A'..'Z' -> Stroke(0x04 + (c - 'A'), true)
            in '1'..'9' -> Stroke(0x1E + (c - '1'), false)
            '0' -> Stroke(0x27, false)
            '\n' -> Stroke(KEY_ENTER, false)
            '\t' -> Stroke(KEY_TAB, false)
            ' ' -> Stroke(KEY_SPACE, false)
            '!' -> Stroke(0x1E, true)
            '@' -> Stroke(0x1F, true)
            '#' -> Stroke(0x20, true)
            '$' -> Stroke(0x21, true)
            '%' -> Stroke(0x22, true)
            '^' -> Stroke(0x23, true)
            '&' -> Stroke(0x24, true)
            '*' -> Stroke(0x25, true)
            '(' -> Stroke(0x26, true)
            ')' -> Stroke(0x27, true)
            '-' -> Stroke(0x2D, false)
            '_' -> Stroke(0x2D, true)
            '=' -> Stroke(0x2E, false)
            '+' -> Stroke(0x2E, true)
            '[' -> Stroke(0x2F, false)
            '{' -> Stroke(0x2F, true)
            ']' -> Stroke(0x30, false)
            '}' -> Stroke(0x30, true)
            '\\' -> Stroke(0x31, false)
            '|' -> Stroke(0x31, true)
            ';' -> Stroke(0x33, false)
            ':' -> Stroke(0x33, true)
            '\'' -> Stroke(0x34, false)
            '"' -> Stroke(0x34, true)
            '`' -> Stroke(0x35, false)
            '~' -> Stroke(0x35, true)
            ',' -> Stroke(0x36, false)
            '<' -> Stroke(0x36, true)
            '.' -> Stroke(0x37, false)
            '>' -> Stroke(0x37, true)
            '/' -> Stroke(0x38, false)
            '?' -> Stroke(0x38, true)
            else -> null
        }
    }

    /**
     * Reports to type [text] (press + release per character) with [modifiers] held on every key.
     * Characters outside the US layout are skipped. A repeated key gets a release between presses,
     * which this format always has.
     */
    fun typeText(text: String, modifiers: Int = 0): List<ByteArray> {
        val out = ArrayList<ByteArray>()
        for (c in text) {
            val s = strokeFor(c) ?: continue
            val mods = modifiers or (if (s.shift) MOD_SHIFT else 0)
            out.add(keyboard(mods, intArrayOf(s.usage)))
            out.add(keyboardRelease())
        }
        return out
    }

    /** Press + release of one usage with modifiers. */
    fun tap(usage: Int, modifiers: Int = 0): List<ByteArray> =
        listOf(keyboard(modifiers, intArrayOf(usage)), keyboardRelease())
}
