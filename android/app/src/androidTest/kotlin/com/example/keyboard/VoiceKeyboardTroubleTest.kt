package com.example.keyboard

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.uiautomator.By
import androidx.test.uiautomator.Until
import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.Language
import com.example.keyboard.speech.Microphone
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** What can go wrong around the voice keyboard. */
@RunWith(AndroidJUnit4::class)
class VoiceKeyboardTroubleTest : VoiceTest() {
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

    private val sentence = Regex("Three works for me.*lunch\\.?")

    private fun start(file: String) = play(file).also { tap("Start dictation") }

    private fun waitForWords() = waitFor("No live words") { text("message").contains("Three works", ignoreCase = true) }

    /** Leaves the keyboard long enough for it to let go of the model. */
    private fun restart(meanwhile: () -> Unit) {
        device.pressHome()
        Thread.sleep(62_000)
        meanwhile()
        openHost()
        tap("message")
    }

    @Test fun movingTheCursorStopsAndKeepsTheWords() {
        val sound = start("en.wav")
        waitForWords()
        moveCursorToStart("message")
        waitFor("Microphone still open") { sound.closed }
        val kept = text("message")
        Thread.sleep(1000)
        assertEquals(kept, text("message"))
        assertTrue(kept, kept.startsWith("Three works", ignoreCase = true))
    }

    @Test fun selectedTextIsNotReplaced() {
        find("message").text = "Hello"
        selectFirstWord("message")
        Thread.sleep(1000)
        tap("Start dictation")
        assertNotNull(device.wait(Until.findObject(By.textContains("Text is selected")), 5000))
        assertEquals("Hello", text("message"))
    }

    @Test fun lockingThePhoneClosesTheMicrophone() {
        val sound = playForever()
        tap("Start dictation")
        find("Done")
        sleepAndUnlock { waitFor("Microphone open with the screen off") { sound.closed } }
        // It must be usable again without tapping the field.
        find("Start dictation")
    }

    @Test fun turningThePhoneLeavesItUsable() {
        try {
            device.setOrientationLeft()
            Thread.sleep(2500)
            if (device.findObject(By.desc("Start dictation")) == null) tap("message")
            val sound = start("en.wav")
            waitFor("Speech was not consumed") { sound.played }
            tap("Done")
            find("Start dictation")
            assertTrue(text("message"), sentence.matches(text("message")))
        } finally {
            device.setOrientationNatural()
            device.unfreezeRotation()
        }
    }

    @Test fun stopsAfterOneMinute() {
        val sound = playForever()
        tap("Start dictation")
        find("Done")
        Thread.sleep(50_000)
        assertTrue("Stopped too early", !sound.closed)
        waitFor("Still listening after a minute") { sound.closed }
        find("Start dictation")
    }

    @Test fun aDamagedModelIsRepaired() {
        val first = start("en.wav")
        waitForWords()
        tap("Cancel dictation")
        waitFor("Microphone still open") { first.closed }
        restart { damageModels() }
        val sound = start("en.wav")
        waitFor("Damaged model was not repaired") { sound.played }
        tap("Done")
        find("Start dictation")
        assertTrue(text("message"), sentence.matches(text("message")))
    }

    @Test fun manyRecordingsInARow() {
        repeat(8) {
            val sound = start("en.wav")
            waitFor("Nothing in round $it") { text("message").isNotEmpty() }
            tap("Cancel dictation")
            waitFor("Microphone still open") { sound.closed }
            waitFor("Words left behind") { text("message").isEmpty() }
        }
    }
}
