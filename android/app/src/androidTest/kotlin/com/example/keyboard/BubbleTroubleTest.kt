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

/** What can go wrong around the bubble. The real bubble beside the phone's own keyboard (Gboard on the emulator), typing into another app. */
@RunWith(AndroidJUnit4::class)
class BubbleTroubleTest : VoiceTest() {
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

    /** Turns the service off and on, which lets go of the model. */
    private fun restart(meanwhile: () -> Unit) {
        device.executeShellCommand("settings delete secure enabled_accessibility_services")
        Thread.sleep(1500)
        meanwhile()
        device.executeShellCommand("settings put secure enabled_accessibility_services $service")
        Thread.sleep(1500)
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
        tap("Dictate in English")
        assertNotNull(device.wait(Until.findObject(By.textContains("Text is selected")), 5000))
        assertEquals("Hello", text("message"))
    }

    @Test fun wordsAppearInAWebPage() {
        device.wait(Until.findObject(By.clazz("android.webkit.WebView")), 10_000).click()
        Thread.sleep(1500)
        fun page() = device.findObjects(By.clazz("android.widget.EditText")).last().text.orEmpty()
        val sound = start("en.wav")
        waitFor("Speech was not consumed") { sound.played }
        tap("Done")
        find("Dictate in English")
        waitFor("Final words: ${page()}") { sentence.matches(page()) }
    }

    @Test fun lockingThePhoneClosesTheMicrophone() {
        val sound = playForever()
        tap("Dictate in English")
        find("Done")
        sleepAndUnlock { waitFor("Microphone open with the screen off") { sound.closed } }
        // It must be usable again without tapping the field.
        find("Dictate in English")
    }

    @Test fun turningThePhoneLeavesItUsable() {
        try {
            device.setOrientationLeft()
            Thread.sleep(2500)
            if (device.findObject(By.desc("Dictate in English")) == null) tap("message")
            val sound = start("en.wav")
            waitFor("Speech was not consumed") { sound.played }
            tap("Done")
            find("Dictate in English")
            // Sideways, the usual keyboard may cover the whole app with its own copy of the field.
            if (device.findObject(By.desc("message")) == null) device.pressBack()
            assertTrue(text("message"), sentence.matches(text("message")))
        } finally {
            device.setOrientationNatural()
            device.unfreezeRotation()
        }
    }

    @Test fun stopsAfterOneMinute() {
        val sound = playForever()
        tap("Dictate in English")
        find("Done")
        Thread.sleep(50_000)
        assertTrue("Stopped too early", !sound.closed)
        waitFor("Still listening after a minute") { sound.closed }
        find("Dictate in English")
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
        find("Dictate in English")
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
