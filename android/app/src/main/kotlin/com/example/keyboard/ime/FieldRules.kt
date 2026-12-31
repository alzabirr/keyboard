package com.example.keyboard.ime

import android.text.InputType

/** What the keyboard may do in a text field. See floating-voice-docs/03-ANDROID.md. */
enum class FieldKind { TEXT, PASSWORD, NOT_TEXT }

object FieldRules {
    fun kind(inputType: Int): FieldKind {
        val variation = inputType and InputType.TYPE_MASK_VARIATION
        return when (inputType and InputType.TYPE_MASK_CLASS) {
            InputType.TYPE_CLASS_TEXT -> when (variation) {
                InputType.TYPE_TEXT_VARIATION_PASSWORD,
                InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD,
                InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD -> FieldKind.PASSWORD
                else -> FieldKind.TEXT
            }
            InputType.TYPE_CLASS_NUMBER ->
                if (variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD) FieldKind.PASSWORD else FieldKind.NOT_TEXT
            else -> FieldKind.NOT_TEXT
        }
    }

    fun acceptsNewLine(inputType: Int) =
        kind(inputType) == FieldKind.TEXT && inputType and InputType.TYPE_TEXT_FLAG_MULTI_LINE != 0

    /** Puts a space between the last word and the new text when both would run together. */
    fun joined(before: CharSequence?, text: String): String {
        val last = before?.lastOrNull() ?: return text
        return if (last.isWhitespace() || last in "([{\"'“‘/") text else " $text"
    }

    /** How many characters Delete removes: the last word with the spaces after it. */
    fun lastWordLength(before: CharSequence): Int {
        var start = before.length
        while (start > 0 && before[start - 1].isWhitespace()) start--
        if (start == 0) return before.length
        while (start > 0 && !before[start - 1].isWhitespace()) start--
        if (start == 0 && before.length >= LOOK_BACK && before[0].isLowSurrogate()) start = 1
        return before.length - start
    }

    const val LOOK_BACK = 64
}
