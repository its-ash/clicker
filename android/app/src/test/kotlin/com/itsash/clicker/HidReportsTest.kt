package com.itsash.clicker

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class HidReportsTest {
    private fun bytes(vararg v: Int) = ByteArray(v.size) { v[it].toByte() }

    @Test
    fun descriptorDeclaresThreeReportIds() {
        val d = HidReports.DESCRIPTOR
        // "0x85 id" pairs for ids 1, 2, 3 appear in order.
        fun indexOfPair(id: Int): Int {
            for (i in 0 until d.size - 1) if (d[i] == 0x85.toByte() && d[i + 1] == id.toByte()) return i
            return -1
        }
        val a = indexOfPair(1)
        val b = indexOfPair(2)
        val c = indexOfPair(3)
        assertTrue(a in 0 until b)
        assertTrue(b < c)
    }

    @Test
    fun descriptorCollectionsAreBalanced() {
        // Every Collection (A1) item is closed by an End Collection (C0). Walk items by size.
        val d = HidReports.DESCRIPTOR
        var open = 0
        var i = 0
        while (i < d.size) {
            val prefix = d[i].toInt() and 0xFF
            val size = when (prefix and 0x03) { 0 -> 0; 1 -> 1; 2 -> 2; else -> 4 }
            if (prefix == 0xA1) open++
            if (prefix == 0xC0) open--
            assertTrue(open >= 0)
            i += 1 + size
        }
        assertEquals(i, d.size)
        assertEquals(0, open)
    }

    @Test
    fun keyboardReportLayout() {
        val r = HidReports.keyboard(HidReports.MOD_CTRL or HidReports.MOD_ALT, intArrayOf(0x04, 0x05))
        assertArrayEquals(bytes(0x05, 0, 0x04, 0x05, 0, 0, 0, 0), r)
        assertEquals(HidReports.KEYBOARD_SIZE, r.size)
    }

    @Test
    fun keyboardKeepsSixKeysAndDropsInvalid() {
        val r = HidReports.keyboard(0, intArrayOf(4, 5, 6, 7, 8, 9, 10, 0, 0x70))
        assertArrayEquals(bytes(0, 0, 4, 5, 6, 7, 8, 9), r)
    }

    @Test
    fun releaseIsAllZero() {
        assertArrayEquals(ByteArray(8), HidReports.keyboardRelease())
    }

    @Test
    fun mouseClampsDeltas() {
        val r = HidReports.mouse(HidReports.BTN_LEFT, 500, -500, 1000)
        assertArrayEquals(bytes(1, 127, 0x81, 127), r)
    }

    @Test
    fun mouseNegativeSmallDeltasAreTwosComplement() {
        val r = HidReports.mouse(0, -1, -2, -3)
        assertArrayEquals(bytes(0, 0xFF, 0xFE, 0xFD), r)
    }

    @Test
    fun mouseMasksButtons() {
        assertEquals(7, HidReports.mouse(0xFF, 0, 0)[0].toInt())
    }

    @Test
    fun splitMoveChunksLongMovement() {
        val parts = HidReports.splitMove(300, -20)
        assertEquals(listOf(127 to -20, 127 to 0, 46 to 0), parts)
        assertEquals(300, parts.sumOf { it.first })
        assertEquals(-20, parts.sumOf { it.second })
    }

    @Test
    fun splitMoveZeroIsEmpty() {
        assertTrue(HidReports.splitMove(0, 0).isEmpty())
    }

    @Test
    fun consumerIsLittleEndian() {
        assertArrayEquals(bytes(0xE9, 0x00), HidReports.consumer(HidReports.CONSUMER_VOLUME_UP))
        assertArrayEquals(bytes(0xCD, 0x00), HidReports.consumer(HidReports.CONSUMER_PLAY_PAUSE))
        assertArrayEquals(bytes(0, 0), HidReports.consumer(HidReports.CONSUMER_NONE))
        assertArrayEquals(bytes(0xFF, 0x03), HidReports.consumer(0xFFFF))
    }

    @Test
    fun strokesForLettersDigitsAndSymbols() {
        assertEquals(HidReports.Stroke(0x04, false), HidReports.strokeFor('a'))
        assertEquals(HidReports.Stroke(0x04, true), HidReports.strokeFor('A'))
        assertEquals(HidReports.Stroke(0x1E, false), HidReports.strokeFor('1'))
        assertEquals(HidReports.Stroke(0x27, false), HidReports.strokeFor('0'))
        assertEquals(HidReports.Stroke(0x1E, true), HidReports.strokeFor('!'))
        assertEquals(HidReports.Stroke(HidReports.KEY_ENTER, false), HidReports.strokeFor('\n'))
        assertNull(HidReports.strokeFor('é'))
    }

    @Test
    fun typeTextAddsShiftAndReleases() {
        val r = HidReports.typeText("Hi")
        assertEquals(4, r.size)
        assertArrayEquals(bytes(HidReports.MOD_SHIFT, 0, 0x0B, 0, 0, 0, 0, 0), r[0])
        assertArrayEquals(ByteArray(8), r[1])
        assertArrayEquals(bytes(0, 0, 0x0C, 0, 0, 0, 0, 0), r[2])
    }

    @Test
    fun typeTextAppliesModifiersAndSkipsUnknown() {
        val r = HidReports.typeText("cé", HidReports.MOD_CTRL)
        assertEquals(2, r.size)
        assertArrayEquals(bytes(HidReports.MOD_CTRL, 0, 0x06, 0, 0, 0, 0, 0), r[0])
    }

    @Test
    fun tapIsPressThenRelease() {
        val r = HidReports.tap(HidReports.KEY_F5)
        assertEquals(2, r.size)
        assertEquals(HidReports.KEY_F5, r[0][2].toInt())
        assertArrayEquals(ByteArray(8), r[1])
    }
}
