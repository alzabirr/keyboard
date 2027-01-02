package com.example.keyboard.bubble

import android.Manifest
import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.InputMethod
import android.app.KeyguardManager
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.inputmethod.EditorInfo
import com.example.keyboard.MainActivity
import com.example.keyboard.Prefs
import com.example.keyboard.ScreenWatch
import com.example.keyboard.ime.FieldKind
import com.example.keyboard.ime.FieldRules
import com.example.keyboard.ime.VoiceKeyboardService
import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.DictationError

/**
 * The floating microphone, for people who keep their own keyboard.
 * Uses accessibility only to reach the focused text field. It sees no screen content and gets no events.
 */
class BubbleService : AccessibilityService(), Dictation.Listener, BubbleWindow.Actions {
    private enum class Phase { IDLE, PREPARING, LISTENING, FINISHING }

    private val main = Handler(Looper.getMainLooper())
    private lateinit var prefs: Prefs
    private lateinit var dictation: Dictation
    private lateinit var window: BubbleWindow
    private lateinit var sounds: BubbleSounds

    private var phase = Phase.IDLE
    private var fieldOpen = false
    private var cursor = -1
    private var composingStart = -1
    private var composingEnd = -1

    // One recording: `head` is a half-typed word taken over from the user's keyboard, `written` is all we own.
    private var head = ""
    private var written = ""
    private var before: CharSequence? = null

    private val screen = ScreenWatch(
        this,
        onOff = {
            stopKeepingWords()
            refresh()
        },
        onUnlock = ::refresh,
    )
    private val timeUp = Runnable { onDone() }
    private val release = Runnable { dictation.release() }
    private val showMic = Runnable { if (phase == Phase.IDLE) refresh() }

    override fun onServiceConnected() {
        prefs = Prefs(this)
        dictation = Dictation(this, this)
        window = BubbleWindow(this, prefs, this)
        sounds = BubbleSounds(this)
        running = this
        screen.start()
        refresh() // a field may already be open
    }

    override fun onDestroy() {
        running = null
        if (::window.isInitialized) {
            screen.stop()
            reset()
            main.removeCallbacksAndMessages(null)
            window.hide()
            dictation.destroy()
            sounds.release()
        }
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) = Unit
    override fun onInterrupt() = Unit

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (::window.isInitialized) window.place()
    }

    override fun onCreateInputMethod(): InputMethod = object : InputMethod(this) {
        override fun onStartInput(attribute: EditorInfo, restarting: Boolean) {
            super.onStartInput(attribute, restarting)
            stopKeepingWords()
            cursor = if (attribute.initialSelStart == attribute.initialSelEnd) attribute.initialSelStart else SELECTED
            composingStart = -1
            composingEnd = -1
            fieldOpen = FieldRules.kind(attribute.inputType) == FieldKind.TEXT
            refresh()
        }

        override fun onFinishInput() {
            super.onFinishInput()
            stopKeepingWords()
            fieldOpen = false
            refresh()
        }

        override fun onUpdateSelection(
            oldSelStart: Int, oldSelEnd: Int, newSelStart: Int, newSelEnd: Int, candidatesStart: Int, candidatesEnd: Int,
        ) {
            super.onUpdateSelection(oldSelStart, oldSelEnd, newSelStart, newSelEnd, candidatesStart, candidatesEnd)
            cursor = if (newSelStart == newSelEnd) newSelStart else SELECTED
            composingStart = candidatesStart
            composingEnd = candidatesEnd
        }
    }

    private fun refresh() {
        if (!::window.isInitialized) return
        val wanted = fieldOpen && prefs.bubble && Settings.canDrawOverlays(this) && !VoiceKeyboardService.isChosen(this) &&
            !getSystemService(KeyguardManager::class.java).isKeyguardLocked
        if (wanted) {
            window.showMicrophone(prefs.language)
        } else {
            main.removeCallbacks(showMic)
            window.hide()
        }
    }

    // Buttons

    override fun onMic() {
        if (phase != Phase.IDLE || !fieldOpen) return
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            startActivity(
                Intent(this, MainActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            )
            return
        }
        if (cursor == SELECTED) return say("Text is selected")
        val composing = composingLength()
        val text = textBefore(composing + 1) ?: return say("This app is not supported")
        head = text.takeLast(composing)
        written = head
        before = if (head.isEmpty()) text.takeLast(1) else head
        main.removeCallbacks(release)
        main.removeCallbacks(showMic)
        phase = Phase.PREPARING
        sounds.open()
        window.showRecording(listening = false, canFinish = false)
        dictation.start(prefs.language)
    }

    override fun onCancel() {
        write(head)
        reset()
        sounds.close()
        refresh()
    }

    override fun onDone() {
        if (phase != Phase.LISTENING) return
        main.removeCallbacks(timeUp)
        phase = Phase.FINISHING
        window.showRecording(listening = false, canFinish = false)
        dictation.stop()
        sounds.close()
    }

    // Dictation

    override fun onListening() {
        if (phase != Phase.PREPARING) return
        phase = Phase.LISTENING
        window.showRecording(listening = true, canFinish = true)
        main.postDelayed(timeUp, 60_000)
    }

    override fun onLevel(level: Float) {
        if (phase == Phase.LISTENING) window.setLevel(level)
    }

    override fun onPartial(text: String) {
        if (phase != Phase.LISTENING && phase != Phase.FINISHING) return
        if (!write(head + FieldRules.joined(before, text))) {
            reset()
            say("Stopped. Words kept")
        }
    }

    override fun onText(text: String) {
        val ok = write(if (text.isBlank()) head else head + FieldRules.joined(before, text))
        reset()
        when {
            !ok -> say("Stopped. Words kept")
            text.isBlank() -> say("I heard nothing")
            else -> refresh()
        }
    }

    override fun onError(error: DictationError) {
        reset()
        say(
            when (error) {
                DictationError.MICROPHONE -> "Microphone not available"
                DictationError.MODEL -> "Speech could not start"
                DictationError.TOO_SLOW -> "Phone could not keep up"
            }
        )
    }

    /**
     * Changes the words we wrote into [target]. First checks that exactly those words are still in front of the
     * cursor. If the user typed, moved or sent the message, it changes nothing and returns false.
     */
    private fun write(target: String): Boolean {
        if (target == written) return true
        val input = inputMethod?.currentInputConnection ?: return false
        if (!fieldOpen || textBefore(written.length) != written) return false
        releaseWordAroundCursor()
        val composing = composingLength()
        val edit = LiveEdit.between(written, target, composing)
        if (edit.delete > 0) input.deleteSurroundingText(edit.delete, 0)
        if (edit.insert.isNotEmpty() || composing > 0) input.commitText(edit.insert, 1, null)
        composingStart = -1
        composingEnd = -1
        written = target
        return true
    }

    /** Up to [length] characters before the cursor, or null when there is a selection or the app does not say. */
    private fun textBefore(length: Int): String? {
        val around = inputMethod?.currentInputConnection?.getSurroundingText(length, 0, 0) ?: return null
        if (around.selectionStart != around.selectionEnd || around.selectionStart < 0) return null
        return around.text.substring(0, around.selectionStart).takeLast(length)
    }

    /**
     * With the cursor inside or before a word, the user's keyboard may hold that whole word, and Android would
     * replace it with ours. Writing the same word back frees it. The cursor then returns to its place.
     */
    private fun releaseWordAroundCursor() {
        if (composingStart < 0 || cursor !in composingStart..<composingEnd) return
        val input = inputMethod?.currentInputConnection ?: return
        val around = input.getSurroundingText(cursor - composingStart, composingEnd - cursor, 0) ?: return
        val stale = around.offset + around.selectionStart != cursor || around.text.length != composingEnd - composingStart
        if (!stale) {
            input.commitText(around.text.toString(), 1, null)
            input.setSelection(cursor, cursor)
        }
        composingStart = -1
        composingEnd = -1
    }

    /** Length of the word the user's keyboard is still composing right before the cursor. */
    private fun composingLength() =
        if (composingStart >= 0 && composingEnd == cursor && cursor > composingStart) cursor - composingStart else 0

    private fun stopKeepingWords() {
        if (phase != Phase.IDLE) reset()
    }

    private fun reset() {
        main.removeCallbacks(timeUp)
        phase = Phase.IDLE
        head = ""
        written = ""
        before = null
        dictation.cancel()
        main.removeCallbacks(release)
        main.postDelayed(release, 60_000)
    }

    private fun say(message: String) {
        window.showMessage(message)
        main.removeCallbacks(showMic)
        main.postDelayed(showMic, 2_500)
    }

    companion object {
        private const val SELECTED = -2
        private var running: BubbleService? = null

        /** The switch in the app changed. The permission stays, so turning on again takes one tap. */
        fun update() {
            val service = running ?: return
            if (!service.prefs.bubble) service.stopKeepingWords()
            service.refresh()
        }
    }
}
