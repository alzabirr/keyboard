package com.example.keyboard

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.uiautomator.By
import androidx.test.uiautomator.Until
import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.Language
import com.example.keyboard.speech.Microphone
import java.io.File
import java.util.regex.Pattern
import org.junit.After
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The bubble in apps we did not write, in airplane mode. Nothing is saved or sent. Emulator only.
 * Google Messages hides its text from tests, so that one is checked by eye.
 */
@RunWith(AndroidJUnit4::class)
class RealAppsTest : VoiceTest() {
    private val service = "com.example.keyboard/com.example.keyboard.bubble.BubbleService"

    @Before fun setUp() {
        Prefs(context).apply { language = Language.ENGLISH; bubble = true }
        allowMicrophone()
        device.executeShellCommand("cmd connectivity airplane-mode enable")
        device.executeShellCommand("settings put secure show_ime_with_hard_keyboard 1")
        device.executeShellCommand("appops set com.example.keyboard SYSTEM_ALERT_WINDOW allow")
        device.executeShellCommand("settings put secure enabled_accessibility_services $service")
        Thread.sleep(1000)
    }

    @After fun tearDown() {
        Dictation.openSource = ::Microphone
        device.executeShellCommand("cmd connectivity airplane-mode disable")
        device.executeShellCommand("settings delete secure enabled_accessibility_services")
        device.executeShellCommand("settings put secure show_ime_with_hard_keyboard 0")
        device.pressHome()
    }

    private fun dictateInto(open: String, focus: () -> Unit) {
        // A search from an earlier run would get in the way.
        device.executeShellCommand("am force-stop com.google.android.settings.intelligence")
        device.executeShellCommand("am force-stop com.android.settings")
        device.executeShellCommand(open)
        Thread.sleep(3000)
        focus()
        find("Dictate in English")
        val words = By.text(Pattern.compile("Three works for me.*lunch\\.?"))
        val sound = play("en.wav")
        tap("Dictate in English")
        waitFor("Speech was not consumed") { sound.played }
        tap("Done")
        find("Dictate in English")
        if (device.wait(Until.findObject(words), 3000) == null) missing()
        // Cancel takes out only the second round.
        val again = play("en.wav")
        tap("Dictate in English")
        waitFor("Speech was not consumed") { again.played }
        tap("Cancel dictation")
        find("Dictate in English")
        if (device.wait(Until.findObject(words), 3000) == null) missing()
    }

    private fun missing(): Nothing {
        device.takeScreenshot(File(context.cacheDir, "missing.png"))
        throw AssertionError("Words are not in the field")
    }

    private fun firstField() = device.wait(Until.findObject(By.clazz("android.widget.EditText")), 10_000).click()

    @Test fun contacts() =
        dictateInto("am start -a android.intent.action.INSERT -t vnd.android.cursor.dir/contact") { firstField() }

    @Test fun settingsSearch() = dictateInto("am start -a android.settings.APP_SEARCH_SETTINGS") { firstField() }
}
