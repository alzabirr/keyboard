package com.example.keyboard

import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.Transcript
import org.junit.Assert.assertEquals
import org.junit.Test

class TranscriptTest {
    private val transcript = Transcript()
    private fun words(vararg w: String) = w.joinToString(",", "[", "]") { """{"text":"$it","start":0,"end":1}""" }
    private fun send(json: String) = transcript.apply(json.toByteArray())

    @Test fun partialsAreReplacedByTheFinalSentenceOnce() {
        send("""[{"type":"partial","open":${words("meet")},"tail":[]}]""")
        assertEquals("meet", transcript.text())
        send("""[{"type":"partial","open":${words("meet")},"tail":${words("at")}}]""")
        assertEquals("meet at", transcript.text())
        send("""[{"type":"commit","words":${words("Meet", "at", "ten.")}},{"type":"partial","open":[],"tail":[]}]""")
        assertEquals("Meet at ten.", transcript.text())
    }

    @Test fun replaceOverwritesFinalWords() {
        send("""[{"type":"commit","words":${words("one")}}]""")
        send("""[{"type":"replace","words":${words("One", "two.")}}]""")
        assertEquals("One two.", transcript.text())
    }

    @Test fun endOfTurnIsNotTextAndEllipsisIsDropped() {
        send("""[{"type":"eou","at":2.9,"p":0.48},{"type":"commit","words":${words("after", "lunch...")}}]""")
        assertEquals("after lunch", transcript.text())
    }

    @Test fun bengaliSurvives() {
        send("""[{"type":"commit","words":${words("কাল", "বিকেল", "তিনটা", "দেখা", "হবে।")}}]""")
        assertEquals("কাল বিকেল তিনটা দেখা হবে।", transcript.text())
    }

    @Test fun bengaliSentenceEndsOnce() {
        send("""[{"type":"commit","words":${words("দেখা", "হবে।.")}}]""")
        assertEquals("দেখা হবে।", transcript.text())
        send("""[{"type":"replace","words":${words("দেখা", "হবে।", ".", "আজ", "2.5")}}]""")
        assertEquals("দেখা হবে। আজ 2.5", transcript.text())
    }

    @Test fun nothingSaid() {
        transcript.apply(null)
        send("[]")
        assertEquals("", transcript.text())
    }

    @Test fun loudnessIsZeroForSilenceAndCapped() {
        assertEquals(0f, Dictation.loudness(ShortArray(640)), 0f)
        assertEquals(1f, Dictation.loudness(ShortArray(640) { Short.MAX_VALUE }), 0f)
    }
}
