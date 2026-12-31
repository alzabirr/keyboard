package com.example.keyboard

import android.text.InputType.*
import com.example.keyboard.ime.FieldKind.*
import com.example.keyboard.ime.FieldRules
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FieldRulesTest {
    @Test fun passwordsAreNeverText() {
        for (v in listOf(TYPE_TEXT_VARIATION_PASSWORD, TYPE_TEXT_VARIATION_VISIBLE_PASSWORD, TYPE_TEXT_VARIATION_WEB_PASSWORD))
            assertEquals(PASSWORD, FieldRules.kind(TYPE_CLASS_TEXT or v or TYPE_TEXT_FLAG_MULTI_LINE))
        assertEquals(PASSWORD, FieldRules.kind(TYPE_CLASS_NUMBER or TYPE_NUMBER_VARIATION_PASSWORD))
    }

    @Test fun onlyTextFieldsTakeSpeech() {
        assertEquals(TEXT, FieldRules.kind(TYPE_CLASS_TEXT))
        assertEquals(TEXT, FieldRules.kind(TYPE_CLASS_TEXT or TYPE_TEXT_VARIATION_WEB_EDIT_TEXT))
        for (t in listOf(TYPE_NULL, TYPE_CLASS_NUMBER, TYPE_CLASS_PHONE, TYPE_CLASS_DATETIME)) assertEquals(NOT_TEXT, FieldRules.kind(t))
    }

    @Test fun newLineOnlyInMultiLineText() {
        assertTrue(FieldRules.acceptsNewLine(TYPE_CLASS_TEXT or TYPE_TEXT_FLAG_MULTI_LINE))
        assertFalse(FieldRules.acceptsNewLine(TYPE_CLASS_TEXT))
    }

    @Test fun spaceIsAddedOnlyBetweenWords() {
        assertEquals("hi", FieldRules.joined("", "hi"))
        assertEquals("hi", FieldRules.joined(null, "hi"))
        assertEquals("hi", FieldRules.joined("\n", "hi"))
        assertEquals("hi", FieldRules.joined("(", "hi"))
        assertEquals(" hi", FieldRules.joined("।", "hi"))
    }

    @Test fun deleteRemovesTheLastWord() {
        assertEquals(6, FieldRules.lastWordLength("see you after "))
        assertEquals("হবে।".length, FieldRules.lastWordLength("দেখা হবে।"))
        assertEquals(2, FieldRules.lastWordLength("  "))
        assertEquals(0, FieldRules.lastWordLength(""))
    }

    @Test fun deleteNeverSplitsAnEmoji() {
        val cut = ("😀".repeat(40)).takeLast(FieldRules.LOOK_BACK - 1) + "a"
        assertTrue(cut[0].isLowSurrogate())
        assertEquals(cut.length - 1, FieldRules.lastWordLength(cut))
    }
}
