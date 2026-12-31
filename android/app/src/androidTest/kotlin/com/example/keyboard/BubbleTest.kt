package com.example.keyboard

import android.graphics.Point
import android.graphics.Rect
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.uiautomator.By
import androidx.test.uiautomator.Until
import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.Language
import com.example.keyboard.speech.Microphone
import com.example.keyboard.speech.SoundSource
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** The real bubble beside the phone's own keyboard (Gboard on the emulator), typing into another app. */
@RunWith(AndroidJUnit4::class)
class BubbleTest : VoiceTest() {
    private val service = "com.example.keyboard/com.example.keyboard.bubble.BubbleService"
    private val sentence = Regex("Three works for me.*lunch\\.?")
    private var keyboard = ""

    @Before fun setUp() {
        keyboard = chosenKeyboard()
        assertTrue("Needs an ordinary keyboard, has $keyboard", !keyboard.contains("com.example.keyboard"))
        Prefs(context).apply {
            language = Language.ENGLISH
            bubble = true
            bubbleOnRight = true
            bubbleHeight = 0.44f
        }
        allowMicrophone()
        device.executeShellCommand("settings put secure show_ime_with_hard_keyboard 1")
        device.executeShellCommand("settings put secure enabled_accessibility_services $service")
        Thread.sleep(1000)
        openHost()
        tap("message")
    }

    @After fun tearDown() {
        Dictation.openSource = ::Microphone
        device.executeShellCommand("settings delete secure enabled_accessibility_services")
        device.executeShellCommand("settings put secure show_ime_with_hard_keyboard 0")
        device.pressHome()
    }

    private fun chosenKeyboard() = device.executeShellCommand("settings get secure default_input_method").trim()

    private fun start(file: String, mic: String = "Dictate in English") = play(file).also { tap(mic) }

    private fun waitForWords() = waitFor("No live words") { text("message").contains("Three works", ignoreCase = true) }

    @Test fun wordsAppearLiveAndTheKeyboardStaysTheSame() {
        val sound = start("en.wav")
        waitFor("Nothing appeared while speaking") { text("message").isNotEmpty() }
        assertTrue("Still recording", !sound.closed)
        waitFor("Speech was not consumed") { sound.played }
        tap("Done")
        find("Dictate in English")
        assertTrue(sound.closed)
        assertTrue(text("message"), sentence.matches(text("message")))
        assertEquals(keyboard, chosenKeyboard())
    }

    @Test fun bengaliIsWrittenCorrectly() {
        Prefs(context).language = Language.BENGALI
        tap("single")
        tap("message")
        val sound = start("bn.wav", "Dictate in Bengali")
        waitFor("Speech was not consumed") { sound.played }
        tap("Done")
        find("Dictate in Bengali")
        assertEquals("কাল বিকেল তিনটা দেখা হবে।", text("message"))
    }

    /** Types with the real on-screen keyboard, so its unfinished word is in play. */
    private fun typeOnKeyboard(letters: String) {
        for (letter in letters) {
            val key = device.wait(Until.findObject(By.desc(letter.toString())), 5000)
                ?: device.findObject(By.desc(letter.uppercase()))
                ?: throw AssertionError("No key $letter")
            key.click()
        }
    }

    @Test fun aHalfTypedWordIsKept() {
        typeOnKeyboard("hello")
        waitFor("Typing") { text("message").equals("hello", ignoreCase = true) }
        val typed = text("message")
        val sound = start("en.wav")
        waitFor("Speech was not consumed") { sound.played }
        tap("Done")
        find("Dictate in English")
        val all = text("message")
        assertTrue(all, all.startsWith("$typed ") && sentence.matches(all.removePrefix("$typed ")))
    }

    /** The keyboard may hold the whole word around the cursor. Android would replace it with our words. */
    @Test fun speakingInsideAWordLosesNothing() {
        typeOnKeyboard("hello")
        val typed = text("message")
        val field = find("message").visibleBounds
        for (x in listOf(field.left + 50, field.left + 4)) { // inside the word, then at its start
            device.click(x, field.centerY())
            Thread.sleep(1500)
            val sound = start("en.wav")
            waitFor("Speech was not consumed") { sound.played }
            val during = text("message")
            assertTrue(during, during.contains("Three works", ignoreCase = true) && during.length > 30)
            tap("Cancel dictation")
            find("Dictate in English")
            assertEquals(typed, text("message"))
        }
    }

    @Test fun cancelRemovesOnlyTheNewWords() {
        typeOnKeyboard("hello")
        val typed = text("message")
        val sound = start("en.wav")
        waitForWords()
        tap("Cancel dictation")
        find("Dictate in English")
        waitFor("Microphone still open") { sound.closed }
        Thread.sleep(1000)
        assertEquals(typed, text("message"))
    }

    @Test fun sendingWhileSpeakingDoesNotBringTheWordsBack() {
        val sound = start("en.wav")
        waitFor("Nothing appeared") { text("message").isNotEmpty() }
        device.pressBack() // the keyboard covers nothing here, but frees the button on small screens
        device.wait(Until.findObject(By.desc("send")), 3000)?.click()
        waitFor("Microphone still open") { sound.closed }
        Thread.sleep(1500)
        assertEquals("", text("message"))
    }

    @Test fun changingFieldStopsAndKeepsTheWords() {
        val sound = start("en.wav")
        waitForWords()
        tap("single")
        waitFor("Microphone still open") { sound.closed }
        Thread.sleep(1000)
        assertTrue(text("message").contains("Three", ignoreCase = true))
        assertEquals("", text("single"))
    }

    @Test fun hiddenInPasswordsAndOutsideTextFields() {
        find("Dictate in English")
        tap("password")
        assertTrue(device.wait(Until.gone(By.desc("Dictate in English")), 5000))
        tap("message")
        find("Dictate in English")
        device.pressHome()
        assertTrue(device.wait(Until.gone(By.desc("Dictate in English")), 5000))
    }

    @Test fun hiddenWithoutConsent() {
        Prefs(context).bubble = false
        tap("single")
        assertTrue(device.wait(Until.gone(By.desc("Dictate in English")), 5000))
    }

    @Test fun draggingMovesItWithoutRecording() {
        val mic = find("Dictate in English")
        val from: Rect = mic.visibleBounds
        mic.drag(Point(200, from.centerY() - 300), 800)
        Thread.sleep(800)
        val to = find("Dictate in English").visibleBounds
        assertTrue("$from to $to", to.left < 100 && to.top < from.top - 150)
        assertNull(device.findObject(By.desc("Cancel dictation")))
    }

    @Test fun realMicrophoneIsNotSilenced() {
        // Our own app is not on screen here, which is when Android may block or mute the microphone.
        tap("Dictate in English")
        find("Cancel dictation")
        Thread.sleep(2500) // longer than the check for a muted microphone
        assertNotNull("Recording stopped by itself", device.findObject(By.desc("Cancel dictation")))
        tap("Cancel dictation")
        find("Dictate in English")
    }

    @Test fun silenceSaysSo() {
        Dictation.openSource = {
            object : SoundSource {
                override fun read(frame: ShortArray): Int = frame.size.also { Thread.sleep(40); frame.fill(0) }
                override fun close() = Unit
            }
        }
        tap("Dictate in English")
        find("Cancel dictation")
        Thread.sleep(1500)
        tap("Done")
        assertNotNull(device.wait(Until.findObject(By.textContains("I heard nothing")), 10_000))
        find("Dictate in English")
        assertEquals("", text("message"))
    }
}
