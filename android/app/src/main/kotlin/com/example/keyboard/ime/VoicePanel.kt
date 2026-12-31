package com.example.keyboard.ime

import android.content.Context
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.example.keyboard.R
import com.example.keyboard.speech.Language

/** Everything the keyboard draws. It holds no text from the field or the recording. */
class VoicePanel(context: Context, private val actions: Actions) : FrameLayout(context) {
    interface Actions {
        fun onMic()
        fun onCancel()
        fun onInsert()
        fun onDelete()
        fun onNewLine()
        fun onOtherKeyboard()
        fun onLanguage(language: Language)
        fun onLanguageSettings()
    }

    sealed interface State {
        /** [message] replaces the hint. With [dictation] off only Other keyboard is useful. */
        data class Ready(
            val language: Language,
            val message: String? = null,
            val dictation: Boolean = true,
            val newLine: Boolean = true,
        ) : State
        data class Listening(val language: Language, val message: String? = null) : State
        data class Busy(val message: String) : State
        data class Languages(val current: Language) : State
    }

    private val landscape = resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
    private val circle = dp(if (landscape) 128 else 208)
    private var dots: DotsView? = null

    init {
        setBackgroundColor(PAPER)
        setOnApplyWindowInsetsListener { _, insets ->
            val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            setPadding(bars.left, 0, bars.right, bars.bottom)
            insets
        }
    }

    fun setLevel(level: Float) {
        dots?.setLevel(level)
    }

    fun show(state: State) {
        removeAllViews()
        dots = null
        val content = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(if (landscape) 8 else 14), dp(16), dp(8))
        }
        when (state) {
            is State.Ready -> content.ready(state)
            is State.Listening -> content.recording(state.message ?: "Listening in ${state.language.englishName}", true, true)
            is State.Busy -> content.recording(state.message, false, false)
            is State.Languages -> content.languages(state)
        }
        addView(content, LayoutParams(LayoutParams.MATCH_PARENT, dp(if (landscape) 208 else 320)))
        addView(View(context).apply { setBackgroundColor(LINE) }, LayoutParams(LayoutParams.MATCH_PARENT, dp(1)))
    }

    private fun LinearLayout.ready(state: State.Ready) {
        addView(row {
            addView(pill(state.language.ownName, R.drawable.ic_globe, "Speaking language: ${state.language.englishName}. Change", outlined = true) {
                show(State.Languages(state.language))
            })
            addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
            addView(pill("Other keyboard", R.drawable.ic_keyboard, null, outlined = false) { actions.onOtherKeyboard() })
        })
        if (!state.dictation) {
            addView(label(state.message.orEmpty(), 18f), LinearLayout.LayoutParams(MATCH, 0, 1f))
            return
        }
        addView(controls(
            round(R.drawable.ic_newline, "New line", OUTLINE, state.newLine) { actions.onNewLine() },
            round(R.drawable.ic_delete, "Delete last word", OUTLINE, true) { actions.onDelete() },
            microphone = true, listening = false,
        ), LinearLayout.LayoutParams(MATCH, 0, 1f))
        state.message?.let { addView(status(it)) }
    }

    private fun LinearLayout.recording(message: String, listening: Boolean, canInsert: Boolean) {
        addView(status(message), LinearLayout.LayoutParams(MATCH, dp(48)))
        addView(controls(
            round(R.drawable.ic_close, "Cancel dictation", OUTLINE, true) { actions.onCancel() },
            round(R.drawable.ic_check, "Done", FILLED, canInsert) { actions.onInsert() },
            microphone = false, listening = listening,
        ), LinearLayout.LayoutParams(MATCH, 0, 1f))
    }

    private fun LinearLayout.languages(state: State.Languages) {
        val back = { show(State.Ready(state.current)); actions.onLanguage(state.current) }
        addView(row {
            addView(label("Speak in", 20f).apply {
                typeface = Typeface.create("serif", Typeface.NORMAL)
                gravity = Gravity.CENTER_VERTICAL
            }, LinearLayout.LayoutParams(0, dp(48), 1f))
            addView(round(R.drawable.ic_close, "Close languages", PLAIN, true) { back() }, LinearLayout.LayoutParams(dp(48), dp(48)))
        })
        val list = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        Language.entries.chunked(2).forEach { pair ->
            list.addView(LinearLayout(context).apply {
                pair.forEach { language ->
                    val chosen = language == state.current
                    addView(TextView(context).apply {
                        text = language.ownName
                        textSize = 18f
                        gravity = Gravity.CENTER
                        setTextColor(if (chosen) Color.WHITE else INK)
                        contentDescription = language.englishName
                        isSelected = chosen
                        minimumHeight = dp(60)
                        background = shape(if (chosen) FILLED else OUTLINE, 30f)
                        setOnClickListener { actions.onLanguage(language) }
                    }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { setMargins(dp(4), dp(6), dp(4), dp(6)) })
                }
                if (pair.size == 1) addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
            })
        }
        addView(ScrollView(context).apply { addView(list) }, LinearLayout.LayoutParams(MATCH, 0, 1f))
        addView(pill("Language settings", null, null, outlined = false) { actions.onLanguageSettings() })
    }

    private fun controls(left: View, right: View, microphone: Boolean, listening: Boolean) = FrameLayout(context).apply {
        val side = dp(60)
        addView(left, LayoutParams(side, side, Gravity.START or Gravity.CENTER_VERTICAL))
        addView(DotsView(context).also { dots = it; it.listening = listening || !microphone }, LayoutParams(circle, circle, Gravity.CENTER))
        if (microphone) {
            val size = circle * 96 / 208
            addView(round(R.drawable.ic_mic, "Start dictation", FILLED, true) { actions.onMic() }.apply {
                setPadding(size * 3 / 10, size * 3 / 10, size * 3 / 10, size * 3 / 10)
            }, LayoutParams(size, size, Gravity.CENTER))
        }
        addView(right, LayoutParams(side, side, Gravity.END or Gravity.CENTER_VERTICAL))
    }

    private fun row(fill: LinearLayout.() -> Unit) = LinearLayout(context).apply {
        gravity = Gravity.CENTER_VERTICAL
        fill()
    }

    private fun status(message: String) = label(message, 16f).apply {
        accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
    }

    private fun label(value: String, size: Float) = TextView(context).apply {
        text = value
        textSize = size
        gravity = Gravity.CENTER
        setTextColor(INK)
    }

    private fun pill(value: String, icon: Int?, description: String?, outlined: Boolean, action: () -> Unit) = TextView(context).apply {
        text = value
        textSize = 16f
        maxLines = 1
        ellipsize = TextUtils.TruncateAt.END
        gravity = Gravity.CENTER
        minHeight = dp(48)
        setTextColor(INK)
        contentDescription = description
        setPadding(dp(if (outlined) 14 else 8), 0, dp(if (outlined) 16 else 8), 0)
        compoundDrawablePadding = dp(8)
        icon?.let { setCompoundDrawablesRelativeWithIntrinsicBounds(it, 0, 0, 0) }
        background = shape(if (outlined) OUTLINE else PLAIN, 24f)
        setOnClickListener { action() }
        accessibilityDelegate = buttonRole
    }

    private fun round(icon: Int, description: String, style: Int, enabled: Boolean, action: () -> Unit) = ImageButton(context).apply {
        setImageResource(icon)
        imageTintList = ColorStateList.valueOf(if (style == FILLED) Color.WHITE else INK)
        scaleType = android.widget.ImageView.ScaleType.FIT_CENTER
        val pad = dp(if (style == PLAIN) 12 else 17)
        setPadding(pad, pad, pad, pad)
        contentDescription = description
        background = shape(style, 200f)
        isEnabled = enabled
        alpha = if (enabled) 1f else 0.3f
        setOnClickListener { action() }
    }

    private fun shape(style: Int, radius: Float): Drawable {
        val body = GradientDrawable().apply {
            cornerRadius = px(radius)
            setColor(if (style == FILLED) INK else Color.TRANSPARENT)
            if (style == OUTLINE) setStroke(dp(1), BORDER)
        }
        val mask = GradientDrawable().apply { cornerRadius = px(radius); setColor(Color.WHITE) }
        return RippleDrawable(ColorStateList.valueOf(if (style == FILLED) 0x40FFFFFF else 0x20000000), body, mask)
    }

    private fun px(value: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics)
    private fun dp(value: Int) = px(value.toFloat()).toInt()

    private companion object {
        const val MATCH = LinearLayout.LayoutParams.MATCH_PARENT
        val INK = Color.rgb(0x11, 0x11, 0x11)
        val PAPER = Color.rgb(0xF4, 0xF4, 0xF4)
        val LINE = Color.rgb(0xD2, 0xD2, 0xD2)
        val BORDER = Color.rgb(0x8A, 0x8A, 0x8A)
        const val PLAIN = 0
        const val OUTLINE = 1
        const val FILLED = 2

        val buttonRole = object : View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(host: View, info: android.view.accessibility.AccessibilityNodeInfo) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = android.widget.Button::class.java.name
            }
        }
    }
}
