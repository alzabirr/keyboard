package com.example.keyboard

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

/** Drives the real keyboard and the real engine in another app, with computer speech as the microphone. */
@RunWith(AndroidJUnit4::class)
class VoiceKeyboardTest : VoiceTest() {
    private val ime = "com.example.keyboard/.ime.VoiceKeyboardService"
    private var previous = ""

    @Before fun setUp() {
        previous = device.executeShellCommand("settings get secure default_input_method").trim()
        device.executeShellCommand("ime enable $ime")
        device.executeShellCommand("ime set $ime")
        allowMicrophone()
        Prefs(context).language = Language.ENGLISH
        openHost()
        tap("message")
    }

    @After fun tearDown() {
        Dictation.openSource = ::Microphone
        device.executeShellCommand("ime set $previous")
        device.pressHome()
    }

    private fun speak(file: String): Recording {
        val sound = play(file)
        tap("Start dictation")
        find("Done")
        waitFor("Speech was not consumed") { sound.played }
        return sound
    }

    private fun waitForWords(field: String = "message") =
        waitFor("No live words in $field") { text(field).contains("Three works", ignoreCase = true) }

    @Test fun wordsAppearWhileSpeakingAndTheCheckFinishesThem() {
        val sound = play("en.wav")
        tap("Start dictation")
        waitFor("Nothing appeared while speaking") { text("message").isNotEmpty() }
        assertTrue("Still recording", !sound.closed)
        waitFor("Speech was not consumed") { sound.played }
        tap("Done")
        find("Start dictation")
        assertTrue(sound.closed)
        val first = text("message")
        assertTrue(first, Regex("Three works for me.*lunch\\.?").matches(first))

        tap("Speaking language: English. Change")
        tap("Bengali")
        speak("bn.wav")
        tap("Done")
        find("Start dictation")
        assertEquals("$first কাল বিকেল তিনটা দেখা হবে।", text("message"))

        tap("Delete last word")
        waitFor("Delete") { text("message") == "$first কাল বিকেল তিনটা দেখা " }
        tap("New line")
        waitFor("New line") { text("message").endsWith("দেখা \n") }
    }

    @Test fun cancelRemovesOnlyTheNewWords() {
        find("message").text = "Hello"
        val sound = speak("en.wav")
        waitForWords()
        assertTrue(text("message"), text("message").startsWith("Hello Three"))
        tap("Cancel dictation")
        find("Start dictation")
        waitFor("Microphone still open") { sound.closed }
        Thread.sleep(1000)
        assertEquals("Hello", text("message"))
    }

    @Test fun changingFieldStopsAndKeepsTheWords() {
        val sound = speak("en.wav")
        waitForWords()
        tap("single")
        assertNotNull(device.wait(Until.findObject(By.textContains("words so far were kept")), 5000))
        waitFor("Microphone still open") { sound.closed }
        val kept = text("message")
        Thread.sleep(1000)
        assertEquals(kept, text("message"))
        assertEquals("", text("single"))
        assertTrue("New line must be off in a one-line field", !find("New line").isEnabled)
    }

    @Test fun sendingWhileSpeakingDoesNotBringTheWordsBack() {
        val sound = play("en.wav")
        tap("Start dictation")
        waitFor("Nothing appeared") { text("message").isNotEmpty() }
        tap("send")
        waitFor("Microphone still open") { sound.closed }
        Thread.sleep(1500)
        assertEquals("", text("message"))
    }

    @Test fun wordsAppearInAWebPage() {
        val web = device.wait(Until.findObject(By.clazz("android.widget.EditText").text("web")), 1000)
            ?: device.wait(Until.findObject(By.clazz("android.webkit.WebView")), 10_000)
        web.click()
        Thread.sleep(1500)
        fun page() = device.findObjects(By.clazz("android.widget.EditText")).last().text.orEmpty()
        speak("en.wav")
        waitFor("No live words in the page: ${page()}") { page().contains("Three works", ignoreCase = true) }
        tap("Done")
        find("Start dictation")
        waitFor("Final words: ${page()}") { Regex("Three works for me.*lunch\\.?").matches(page()) }
    }

    @Test fun silenceSaysSo() {
        Dictation.openSource = {
            object : SoundSource {
                override fun read(frame: ShortArray): Int = frame.size.also { Thread.sleep(40); frame.fill(0) }
                override fun close() = Unit
            }
        }
        tap("Start dictation")
        find("Done")
        Thread.sleep(1000)
        tap("Done")
        assertNotNull(device.wait(Until.findObject(By.textContains("I heard nothing")), 10_000))
        assertEquals("", text("message"))
    }

    @Test fun passwordAndPhoneFieldsHaveNoMicrophone() {
        tap("password")
        assertNotNull(device.wait(Until.findObject(By.textContains("off in password fields")), 5000))
        assertNull(device.findObject(By.desc("Start dictation")))
        tap("phone")
        assertNotNull(device.wait(Until.findObject(By.textContains("does not take spoken text")), 5000))
        assertNull(device.findObject(By.desc("Start dictation")))
    }

    @Test fun realMicrophoneOpensAndCloses() {
        // The emulator's microphone. Only proves Android lets the keyboard record; the result is discarded.
        tap("Start dictation")
        find("Done")
        Thread.sleep(800)
        assertNotNull("Recording stopped by itself", device.findObject(By.desc("Done")))
        tap("Cancel dictation")
        find("Start dictation")
    }

    @Test fun otherKeyboardSwitchesAway() {
        device.wait(Until.findObject(By.text("Other keyboard")), 10_000).click()
        waitFor("Still the voice keyboard") {
            !device.executeShellCommand("settings get secure default_input_method").contains("com.example.keyboard")
        }
        // The model is released a minute after closing. That must not outlive the service.
        Thread.sleep(62_000)
    }
}
