package com.example.keyboard.bubble

/** The smallest change that turns the words already written into the new ones. */
data class LiveEdit(val delete: Int, val insert: String) {
    companion object {
        /**
         * [composing] characters at the end of [old] are being composed by the user's own keyboard.
         * Android replaces those on insert and skips them on delete, so they are not counted in [delete].
         */
        fun between(old: String, new: String, composing: Int = 0): LiveEdit {
            val kept = old.length - composing.coerceIn(0, old.length)
            var same = old.commonPrefixWith(new).length
            // Change whole words, so a letter and its marks are never split.
            if (same < old.length) while (same > 0 && !old[same - 1].isWhitespace()) same--
            same = minOf(same, kept)
            return LiveEdit(kept - same, new.substring(same))
        }
    }
}
