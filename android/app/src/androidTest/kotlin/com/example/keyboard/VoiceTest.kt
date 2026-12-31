package com.example.keyboard

import android.Manifest
import android.app.UiAutomation
import android.content.Context
import android.content.Intent
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.By
import androidx.test.uiautomator.Configurator
import androidx.test.uiautomator.StaleObjectException
import androidx.test.uiautomator.UiDevice
import androidx.test.uiautomator.UiObject2
import androidx.test.uiautomator.Until
import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.SoundSource
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.regex.Pattern

/** Computer speech in place of the microphone, and a separate app to type into. */
abstract class VoiceTest {
    // Test automation normally switches accessibility services off, and the bubble is one.
    init {
        Configurator.getInstance().uiAutomationFlags = UiAutomation.FLAG_DONT_SUPPRESS_ACCESSIBILITY_SERVICES
    }

    protected val instrumentation = InstrumentationRegistry.getInstrumentation()!!
    protected val context: Context = instrumentation.targetContext
    protected val device: UiDevice = UiDevice.getInstance(instrumentation)

    class Recording(bytes: ByteArray) : SoundSource {
        private val samples = ShortArray((bytes.size - 4096) / 2).also {
            ByteBuffer.wrap(bytes, 4096, it.size * 2).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().get(it)
        }
        private var at = 0
        @Volatile var played = false
        @Volatile var closed = false

        override fun read(frame: ShortArray): Int {
            Thread.sleep(40)
            for (i in frame.indices) frame[i] = samples.getOrElse(at + i) { 0 }
            at += frame.size
            if (at > samples.size + 4800) played = true
            return frame.size
        }

        override fun close() {
            closed = true
        }
    }

    protected fun allowMicrophone() = instrumentation
        .getUiAutomation(UiAutomation.FLAG_DONT_SUPPRESS_ACCESSIBILITY_SERVICES)
        .grantRuntimePermission(context.packageName, Manifest.permission.RECORD_AUDIO)

    protected fun openHost() {
        val host = Intent().setClassName(instrumentation.context.packageName, "com.example.keyboard.host.HostActivity")
        context.startActivity(host.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
    }

    /** Our app or the test app only: other keyboards also have a key called "Done". */
    protected fun find(name: String): UiObject2 =
        device.wait(Until.findObject(By.desc(name).pkg(Pattern.compile("com\\.example\\.keyboard.*"))), 20_000) ?: run {
            device.takeScreenshot(java.io.File(context.cacheDir, "missing.png"))
            throw AssertionError("Not on screen: $name")
        }

    /** Finds and taps, once more if the panel was redrawn in between. */
    protected fun tap(name: String) = try {
        find(name).click()
    } catch (_: StaleObjectException) {
        find(name).click()
    }

    protected fun text(name: String) = find(name).text.orEmpty()

    protected fun play(file: String) = Recording(instrumentation.context.assets.open(file).readBytes()).also { sound ->
        Dictation.openSource = { sound }
    }

    /** Speech that never ends, to reach the time limit. */
    class Silence : SoundSource {
        @Volatile var closed = false
        override fun read(frame: ShortArray): Int = frame.size.also { Thread.sleep(40); frame.fill(0) }
        override fun close() { closed = true }
    }

    protected fun playForever() = Silence().also { sound -> Dictation.openSource = { sound } }

    protected fun sleepAndUnlock(whileOff: () -> Unit) {
        device.sleep()
        Thread.sleep(1500)
        try {
            whileOff()
        } finally {
            device.wakeUp()
            device.executeShellCommand("wm dismiss-keyguard")
        }
        Thread.sleep(1500)
    }

    /** Overwrites the unpacked speech model with rubbish of the same size. */
    protected fun damageModels() {
        val files = java.io.File(context.noBackupFilesDir, "asr").listFiles().orEmpty()
        check(files.isNotEmpty()) { "No models unpacked yet" }
        files.forEach { it.writeBytes(ByteArray(it.length().toInt()) { 7 }) }
    }

    protected fun selectFirstWord(name: String) {
        val field = find(name).visibleBounds
        device.swipe(field.left + 40, field.top + 40, field.left + 40, field.top + 40, 200)
    }

    protected fun moveCursorToStart(name: String) {
        val field = find(name).visibleBounds
        device.click(field.left + 4, field.top + 40)
    }

    protected fun waitFor(message: String, condition: () -> Boolean) {
        val end = System.currentTimeMillis() + 20_000
        while (!condition()) {
            if (System.currentTimeMillis() > end) throw AssertionError(message)
            Thread.sleep(50)
        }
    }
}
