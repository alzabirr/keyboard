package com.example.keyboard.ime

import android.Manifest
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.inputmethodservice.InputMethodService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.KeyEvent
import android.view.View
import android.view.WindowInsetsController
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import com.example.keyboard.MainActivity
import com.example.keyboard.Prefs
import com.example.keyboard.ScreenWatch
import com.example.keyboard.ime.VoicePanel.State
import com.example.keyboard.speech.Dictation
import com.example.keyboard.speech.DictationError
import com.example.keyboard.speech.Language

/**
 * The voice keyboard. Words appear in the field while the user speaks, as composing (underlined) text.
 * ✓ replaces them with the final sentence, ✕ removes them.
 */
class VoiceKeyboardService : InputMethodService(), VoicePanel.Actions, Dictation.Listener {
    private enum class Phase { IDLE, PREPARING, LISTENING, WRITING }

    private val main = Handler(Looper.getMainLooper())
    private lateinit var prefs: Prefs
    private lateinit var dictation: Dictation
    private var panel: VoicePanel? = null

    private var phase = Phase.IDLE
    private var selectionStart = -1
    private var selectionEnd = -1
    private var notice: String? = null // survives the switch to a new field
    private var before: CharSequence? = null // the character in front of the dictated text
    private val live = LiveText()
    private val screen = ScreenWatch(this, onOff = ::stopForLock, onUnlock = { if (phase == Phase.IDLE) showReady(notice) })

    private val warn = Runnable { panel?.show(State.Listening(prefs.language, "5 seconds left")) }
    private val timeUp = Runnable {
        notice = "Time is up. Tap the microphone to go on."
        onInsert()
    }
    private val forgetNotice = Runnable { notice = null }
    private val release = Runnable { dictation.release() }

    override fun onCreate() {
        super.onCreate()
        prefs = Prefs(this)
        dictation = Dictation(this, this)
        screen.start()
    }

    override fun onDestroy() {
        screen.stop()
        super.onDestroy() // closes the field first, which schedules a release
        reset()
        main.removeCallbacksAndMessages(null)
        dictation.destroy()
    }

    override fun onCreateInputView(): View = VoicePanel(this, this).also {
        panel = it
        showReady()
    }

    override fun onWindowShown() {
        super.onWindowShown()
        // Dark system buttons on the light panel.
        val light = WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
        window?.window?.insetsController?.setSystemBarsAppearance(light, light)
    }

    override fun onEvaluateFullscreenMode() = false

    /** Android hides screen keyboards when a physical one is attached. This one does what keys cannot. */
    override fun onEvaluateInputViewShown(): Boolean {
        super.onEvaluateInputViewShown()
        return true
    }

    override fun onStartInput(info: EditorInfo, restarting: Boolean) {
        super.onStartInput(info, restarting)
        interrupt()
        selectionStart = info.initialSelStart
        selectionEnd = info.initialSelEnd
    }

    override fun onStartInputView(info: EditorInfo, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        main.removeCallbacks(release)
        showNotice()
        if (FieldRules.kind(info.inputType) == FieldKind.TEXT && canRecord()) dictation.prepare(prefs.language)
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        super.onFinishInputView(finishingInput)
        interrupt()
        main.postDelayed(release, 60_000)
    }

    override fun onUpdateSelection(oldStart: Int, oldEnd: Int, newStart: Int, newEnd: Int, candidatesStart: Int, candidatesEnd: Int) {
        super.onUpdateSelection(oldStart, oldEnd, newStart, newEnd, candidatesStart, candidatesEnd)
        val moved = if (live.shown) !live.explains(newStart, newEnd, candidatesEnd)
        else newStart != selectionStart || newEnd != selectionEnd
        selectionStart = newStart
        selectionEnd = newEnd
        if (moved && phase != Phase.IDLE) {
            // The user took over, or the app cleared the field after Send. Keep whatever is there.
            currentInputConnection?.finishComposingText()
            interrupt()
            showNotice()
        }
    }

    // Buttons

    override fun onMic() {
        if (phase != Phase.IDLE || blocked() != null) return
        if (!canRecord()) return openApp("microphone")
        if (selectionStart != selectionEnd) return showReady("Text is selected. Tap where you want to type.")
        notice = null
        before = currentInputConnection?.getTextBeforeCursor(1, 0)
        live.start(selectionStart)
        phase = Phase.PREPARING
        panel?.show(State.Busy("Getting ready"))
        dictation.start(prefs.language)
    }

    override fun onCancel() {
        if (live.shown) currentInputConnection?.commitText("", 1) // replaces the composing text
        reset()
        showReady()
    }

    override fun onInsert() {
        if (phase != Phase.LISTENING) return
        stopTimers()
        phase = Phase.WRITING
        dictation.stop()
        panel?.show(State.Busy("Finishing"))
    }

    override fun onDelete() {
        val input = currentInputConnection ?: return
        if (phase != Phase.IDLE || blocked() != null) return
        if (selectionStart != selectionEnd) {
            input.commitText("", 1)
            return
        }
        val before = input.getTextBeforeCursor(FieldRules.LOOK_BACK, 0)
        if (before == null) sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL)
        else if (before.isNotEmpty()) input.deleteSurroundingText(FieldRules.lastWordLength(before), 0)
    }

    override fun onNewLine() {
        if (phase == Phase.IDLE && FieldRules.acceptsNewLine(inputType())) currentInputConnection?.commitText("\n", 1)
    }

    override fun onOtherKeyboard() {
        reset()
        if (!switchToPreviousInputMethod() && !switchToNextInputMethod(false)) getSystemService(InputMethodManager::class.java).showInputMethodPicker()
    }

    override fun onLanguage(language: Language) {
        if (language != prefs.language) {
            prefs.language = language
            if (canRecord()) dictation.prepare(language)
        }
        showReady()
    }

    override fun onLanguageSettings() = openApp("languages")

    // Dictation

    override fun onListening() {
        if (phase != Phase.PREPARING) return
        phase = Phase.LISTENING
        panel?.show(State.Listening(prefs.language))
        main.postDelayed(warn, 55_000)
        main.postDelayed(timeUp, 60_000)
    }

    override fun onLevel(level: Float) {
        if (phase == Phase.LISTENING) panel?.setLevel(level)
    }

    override fun onPartial(text: String) {
        if (phase != Phase.LISTENING && phase != Phase.WRITING) return
        val words = FieldRules.joined(before, text)
        live.sent(words)
        currentInputConnection?.setComposingText(words, 1)
    }

    override fun onText(text: String) {
        if (phase == Phase.WRITING) insert(text)
    }

    override fun onError(error: DictationError) {
        currentInputConnection?.finishComposingText()
        reset()
        showReady(
            when (error) {
                DictationError.MICROPHONE -> "The microphone is not available. Try again."
                DictationError.MODEL -> "Speech could not start. Check free storage."
                DictationError.TOO_SLOW -> "The phone could not keep up. Try again."
            }
        )
    }

    /** Replaces the live words with the final sentence. Tried once, never repeated. */
    private fun insert(text: String) {
        val replaceLive = live.shown
        reset()
        if (text.isNotBlank()) currentInputConnection?.commitText(FieldRules.joined(before, text), 1)
        else if (replaceLive) currentInputConnection?.commitText("", 1)
        if (text.isBlank() && notice == null) notice = "I heard nothing. Try again."
        showNotice()
    }

    // State

    private fun reset() {
        stopTimers()
        phase = Phase.IDLE
        live.clear()
        dictation.cancel()
    }

    /** The field went away. A running recording is dropped and the next field says so. */
    private fun interrupt() {
        if (phase != Phase.IDLE) notice = if (live.shown) KEPT else CHANGED
        reset()
    }

    private fun stopForLock() {
        if (phase == Phase.IDLE) return
        currentInputConnection?.finishComposingText()
        interrupt()
        showNotice()
    }

    private fun showNotice() {
        showReady(notice)
        // Moving to another field redraws the panel more than once, so the message stays for a moment.
        main.removeCallbacks(forgetNotice)
        main.postDelayed(forgetNotice, 4_000)
    }

    private fun stopTimers() {
        main.removeCallbacks(warn)
        main.removeCallbacks(timeUp)
    }

    private fun showReady(message: String? = null) {
        val blocked = blocked()
        panel?.show(
            State.Ready(
                language = prefs.language,
                message = blocked ?: message ?: if (canRecord()) null else "Tap the microphone to allow it",
                dictation = blocked == null,
                newLine = FieldRules.acceptsNewLine(inputType()),
            )
        )
    }

    private fun blocked(): String? = when {
        getSystemService(KeyguardManager::class.java).isKeyguardLocked -> "Unlock the phone to speak."
        FieldRules.kind(inputType()) == FieldKind.PASSWORD -> "Voice is off in password fields."
        FieldRules.kind(inputType()) == FieldKind.NOT_TEXT -> "This field does not take spoken text."
        else -> null
    }

    private fun inputType() = currentInputEditorInfo?.inputType ?: 0

    private fun canRecord() = checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun openApp(page: String) {
        reset()
        startActivity(
            Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(MainActivity.PAGE, page)
        )
    }

    companion object {
        /** Whether this is the keyboard Android opens now. */
        fun isChosen(context: Context): Boolean {
            val name = context.packageName
            return if (Build.VERSION.SDK_INT >= 34) {
                context.getSystemService(InputMethodManager::class.java).currentInputMethodInfo?.packageName == name
            } else {
                Settings.Secure.getString(context.contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
                    ?.startsWith("$name/") == true
            }
        }

        private const val CHANGED = "The text field changed, so nothing was inserted."
        private const val KEPT = "Stopped listening. Your words so far were kept."
    }
}
