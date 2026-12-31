package com.example.keyboard.ime

import android.animation.ValueAnimator
import android.content.Context
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.animation.PathInterpolator
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.example.keyboard.Prefs
import com.example.keyboard.R
import com.example.keyboard.WaveView
import com.example.keyboard.speech.Language
import kotlin.math.hypot

/** Everything the keyboard draws: light when ready, black while it listens. It holds no text from the field or the recording. */
class VoicePanel(context: Context, private val prefs: Prefs, private val actions: Actions) : FrameLayout(context) {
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
        /** With [dictation] off only Other keyboard is useful, and [sign] with [message] says why. */
        data class Ready(
            val language: Language,
            val message: String? = null,
            val dictation: Boolean = true,
            val sign: Int = R.drawable.ic_lock,
            val newLine: Boolean = true,
        ) : State
        data class Listening(val language: Language, val message: String? = null) : State
        data class Busy(val message: String) : State
        data class Languages(val current: Language) : State
    }

    private val landscape = resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
    // Leaves room for the round buttons beside it on a narrow phone.
    private val circle = dp(if (landscape) 128 else (resources.configuration.screenWidthDp - 168).coerceIn(120, 208))
    private var wave: WaveView? = null

    /** The app's dark mode. */
    private var night = prefs.dark
    private val ink get() = if (night) LIGHT else INK
    private val paper get() = if (night) NIGHT else PAPER
    private val listening get() = if (night) Color.BLACK else INK
    private var microphone: View? = null

    // Black spreads from the microphone, and goes back into it.
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val outline = Path()
    private val centre = Rect()
    private var listens = false
    private var black = 0f
    private var spreading: ValueAnimator? = null

    init {
        setWillNotDraw(false)
        setOnApplyWindowInsetsListener { _, insets ->
            val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            setPadding(bars.left, 0, bars.right, bars.bottom)
            insets
        }
    }

    override fun onSizeChanged(width: Int, height: Int, oldWidth: Int, oldHeight: Int) {
        val top = px(30f)
        outline.rewind()
        outline.addRoundRect(0f, 0f, width.toFloat(), height.toFloat(), floatArrayOf(top, top, top, top, 0f, 0f, 0f, 0f), Path.Direction.CW)
    }

    override fun onDraw(canvas: Canvas) {
        paint.color = if (black == 1f) listening else paper
        canvas.drawPath(outline, paint)
        if (black == 0f || black == 1f) return
        val x = if (centre.isEmpty) width / 2f else centre.exactCenterX()
        val y = if (centre.isEmpty) height / 2f else centre.exactCenterY()
        val farthest = hypot(maxOf(x, width - x), maxOf(y, height - y))
        canvas.save()
        canvas.clipPath(outline)
        paint.color = listening
        canvas.drawCircle(x, y, farthest * black, paint)
        canvas.restore()
    }

    fun setLevel(level: Float) {
        wave?.add(level)
    }

    fun show(state: State) {
        microphone?.takeIf { it.isLaidOut }?.let {
            it.getDrawingRect(centre)
            offsetDescendantRectToMyCoords(it, centre)
        }
        if (night != prefs.dark) {
            night = prefs.dark
            invalidate()
        }
        removeAllViews()
        wave = null
        microphone = null
        val content = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(if (landscape) 8 else 14), dp(16), dp(8))
        }
        when (state) {
            is State.Ready -> if (state.dictation) content.ready(state) else content.blocked(state)
            is State.Listening -> content.recording(state.message ?: "Listening in ${state.language.englishName}", true)
            is State.Busy -> content.recording(state.message, false)
            is State.Languages -> content.languages(state)
        }
        addView(content, LayoutParams(LayoutParams.MATCH_PARENT, dp(if (landscape) 208 else 320)))
        turn(state is State.Listening || state is State.Busy, content)
    }

    /** The system's own buttons have to stay visible. */
    fun fitSystemButtons() {
        val dark = WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
        windowInsetsController?.setSystemBarsAppearance(if (listens || night) 0 else dark, dark)
    }

    private fun turn(toDark: Boolean, content: View) {
        val changes = toDark != listens
        listens = toDark
        fitSystemButtons()
        if (!changes) return
        spreading?.cancel()
        val goal = if (listens) 1f else 0f
        if (!isShown || !ValueAnimator.areAnimatorsEnabled()) {
            black = goal
            invalidate()
            return
        }
        content.alpha = 0f
        content.animate().alpha(1f).setStartDelay(90).setDuration(180)
        spreading = ValueAnimator.ofFloat(black, goal).apply {
            duration = 320
            interpolator = PathInterpolator(.4f, 0f, .2f, 1f)
            addUpdateListener {
                black = it.animatedValue as Float
                invalidate()
            }
            start()
        }
    }

    private fun LinearLayout.ready(state: State.Ready) {
        addView(row {
            addView(pill(state.language.englishName, R.drawable.ic_globe, "Speaking language: ${state.language.englishName}. Change", WHITE) {
                show(State.Languages(state.language))
            })
            addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
            addView(pill("Other keyboard", R.drawable.ic_keyboard, null, PLAIN) { actions.onOtherKeyboard() })
        })
        val controls = FrameLayout(context)
        controls.addView(DotsView(context, night), LayoutParams(circle, circle, Gravity.CENTER))
        val size = circle * 100 / 208
        val pad = size * 3 / 10
        controls.addView(round(R.drawable.ic_mic, "Start dictation", BLACK, true) { actions.onMic() }.apply {
            setPadding(pad, pad, pad, pad)
            microphone = this
        }, LayoutParams(size, size, Gravity.CENTER))
        controls.addView(
            round(R.drawable.ic_newline, "New line", WHITE, state.newLine) { actions.onNewLine() },
            LayoutParams(dp(64), dp(64), Gravity.START or Gravity.CENTER_VERTICAL),
        )
        controls.addView(
            round(R.drawable.ic_delete, "Delete last word", WHITE, true) { actions.onDelete() },
            LayoutParams(dp(64), dp(64), Gravity.END or Gravity.CENTER_VERTICAL),
        )
        addView(controls, LinearLayout.LayoutParams(MATCH, 0, 1f))
        state.message?.let { addView(status(it, ink)) }
    }

    private fun LinearLayout.blocked(state: State.Ready) {
        addView(DotsView(context, night, context.getDrawable(state.sign)), LinearLayout.LayoutParams(MATCH, 0, 1f))
        addView(status(state.message.orEmpty(), ink).apply {
            textSize = 18f
            typeface = SEMIBOLD
            setPadding(0, dp(8), 0, dp(if (landscape) 8 else 16))
        })
        addView(row {
            gravity = Gravity.CENTER
            background = shape(BLACK, 28f)
            contentDescription = "Other keyboard"
            minimumHeight = dp(if (landscape) 48 else 56)
            addView(android.widget.ImageView(context).apply {
                setImageResource(R.drawable.ic_keyboard)
                imageTintList = ColorStateList.valueOf(mark(BLACK))
            })
            addView(label("Other keyboard", 18f, mark(BLACK)).apply {
                typeface = SEMIBOLD
                setPadding(dp(12), 0, 0, 0)
                importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
            })
            setOnClickListener { actions.onOtherKeyboard() }
            accessibilityDelegate = buttonRole
        }, LinearLayout.LayoutParams(MATCH, LinearLayout.LayoutParams.WRAP_CONTENT))
    }

    private fun LinearLayout.recording(message: String, listening: Boolean) {
        val cancel = round(R.drawable.ic_close, "Cancel dictation", GREY, true) { actions.onCancel() }
        val done = round(R.drawable.ic_check, "Done", BRIGHT, listening) { actions.onInsert() }
        val dots = WaveView(context, 25, Color.WHITE).also { wave = it; it.listening = listening }
        val button = dp(68)
        addView(status(message, Color.WHITE), LinearLayout.LayoutParams(MATCH, dp(if (landscape) 40 else 48)))
        if (landscape) {
            addView(row {
                addView(cancel, LinearLayout.LayoutParams(button, button))
                addView(dots, LinearLayout.LayoutParams(0, dp(110), 1f).apply { setMargins(dp(24), 0, dp(24), 0) })
                addView(done, LinearLayout.LayoutParams(button, button))
            }, LinearLayout.LayoutParams(MATCH, 0, 1f))
        } else {
            addView(dots, LinearLayout.LayoutParams(MATCH, 0, 1f).apply { setMargins(dp(12), 0, dp(12), 0) })
            addView(row {
                addView(cancel, LinearLayout.LayoutParams(button, button))
                addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
                addView(done, LinearLayout.LayoutParams(button, button))
            }, LinearLayout.LayoutParams(MATCH, dp(92)).apply { setMargins(dp(12), 0, dp(12), 0) })
        }
    }

    private fun LinearLayout.languages(state: State.Languages) {
        val back = { show(State.Ready(state.current)); actions.onLanguage(state.current) }
        addView(row {
            addView(label("Speak in", 24f, ink).apply {
                typeface = SEMIBOLD
                gravity = Gravity.CENTER_VERTICAL
                setPadding(dp(8), 0, 0, 0)
                isAccessibilityHeading = true
            }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
            addView(round(R.drawable.ic_close, "Close languages", WHITE, true) { back() }.apply {
                setPadding(dp(14), dp(14), dp(14), dp(14))
            }, LinearLayout.LayoutParams(dp(48), dp(48)))
        })
        val list = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        Language.entries.chunked(2).forEach { pair ->
            list.addView(LinearLayout(context).apply {
                pair.forEach { language ->
                    addView(card(language, language == state.current), LinearLayout.LayoutParams(0, MATCH, 1f).apply {
                        setMargins(dp(4), dp(8), dp(4), dp(4))
                    })
                }
                if (pair.size == 1) addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
            })
        }
        addView(ScrollView(context).apply { addView(list) }, LinearLayout.LayoutParams(MATCH, 0, 1f))
        addView(pill("Language settings  ›", null, "Language settings", PLAIN) { actions.onLanguageSettings() })
    }

    private fun card(language: Language, chosen: Boolean) = LinearLayout(context).apply {
        val colour = if (chosen) Color.WHITE else ink
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER_VERTICAL
        minimumHeight = dp(if (landscape) 72 else 144)
        setPadding(dp(18), dp(12), dp(16), dp(12))
        background = shape(if (chosen) CHOSEN else WHITE, 26f)
        contentDescription = language.englishName
        isSelected = chosen
        accessibilityDelegate = buttonRole
        setOnClickListener { actions.onLanguage(language) }
        addView(row {
            addView(label(language.englishName, 19f, colour).apply {
                typeface = SEMIBOLD
                gravity = Gravity.START
                importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
            }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
            if (chosen) addView(android.widget.ImageView(context).apply {
                setImageResource(R.drawable.ic_check)
                imageTintList = ColorStateList.valueOf(colour)
            })
        })
        if (!landscape) {
            val dots = WaveView(context, 14, if (chosen) Color.WHITE else if (night) NIGHT_FAINT else FAINT).apply { playing = chosen }
            addView(dots, LinearLayout.LayoutParams(MATCH, dp(70)).apply { topMargin = dp(8) })
        }
    }

    private fun row(fill: LinearLayout.() -> Unit) = LinearLayout(context).apply {
        gravity = Gravity.CENTER_VERTICAL
        fill()
    }

    private fun status(message: String, colour: Int) = label(message, 17f, colour).apply {
        accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
    }

    private fun label(value: String, size: Float, colour: Int) = TextView(context).apply {
        text = value
        textSize = size
        gravity = Gravity.CENTER
        setTextColor(colour)
    }

    private fun pill(value: String, icon: Int?, description: String?, style: Int, action: () -> Unit) = TextView(context).apply {
        text = value
        textSize = 16f
        maxLines = 1
        ellipsize = TextUtils.TruncateAt.END
        gravity = Gravity.CENTER
        minHeight = dp(48)
        setTextColor(ink)
        compoundDrawableTintList = ColorStateList.valueOf(ink)
        contentDescription = description
        setPadding(dp(if (style == WHITE) 14 else 8), 0, dp(if (style == WHITE) 18 else 8), 0)
        compoundDrawablePadding = dp(8)
        icon?.let { setCompoundDrawablesRelativeWithIntrinsicBounds(it, 0, 0, 0) }
        background = shape(style, 24f)
        setOnClickListener { action() }
        accessibilityDelegate = buttonRole
    }

    private fun round(icon: Int, description: String, style: Int, enabled: Boolean, action: () -> Unit) = ImageButton(context).apply {
        setImageResource(icon)
        imageTintList = ColorStateList.valueOf(mark(style))
        scaleType = android.widget.ImageView.ScaleType.FIT_CENTER
        val pad = dp(20)
        setPadding(pad, pad, pad, pad)
        contentDescription = description
        background = shape(style, 200f)
        isEnabled = enabled
        alpha = if (enabled) 1f else 0.3f
        setOnClickListener { action() }
    }

    private fun fill(style: Int) = when (style) {
        WHITE -> if (night) RAISED else Color.WHITE
        BLACK -> if (night) LIGHT else INK
        CHOSEN -> if (night) LIFTED else INK
        GREY -> DARK
        BRIGHT -> Color.WHITE
        else -> Color.TRANSPARENT
    }

    /** What stands on [fill]. */
    private fun mark(style: Int) = when (style) {
        BLACK -> if (night) INK else Color.WHITE
        CHOSEN, GREY -> Color.WHITE
        BRIGHT -> INK
        else -> ink
    }

    private fun shape(style: Int, radius: Float): Drawable {
        val body = GradientDrawable().apply {
            cornerRadius = px(radius)
            setColor(fill(style))
        }
        val mask = GradientDrawable().apply { cornerRadius = px(radius); setColor(Color.WHITE) }
        return RippleDrawable(ColorStateList.valueOf(if (mark(style) == INK) 0x20000000 else 0x40FFFFFF), body, mask)
    }

    private fun px(value: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics)
    private fun dp(value: Int) = px(value.toFloat()).toInt()

    private companion object {
        const val MATCH = LinearLayout.LayoutParams.MATCH_PARENT
        val INK = Color.rgb(0x11, 0x11, 0x11)
        val PAPER = Color.rgb(0xEF, 0xEF, 0xEF)
        val DARK = Color.rgb(0x33, 0x33, 0x33)
        val FAINT = Color.rgb(0xB4, 0xB4, 0xB4)
        val LIGHT = Color.rgb(0xF2, 0xF2, 0xF2)
        val NIGHT = Color.rgb(0x12, 0x12, 0x12)
        val RAISED = Color.rgb(0x26, 0x26, 0x26)
        val LIFTED = Color.rgb(0x3D, 0x3D, 0x3D)
        val NIGHT_FAINT = Color.rgb(0x66, 0x66, 0x66)
        val SEMIBOLD: Typeface = Typeface.create(Typeface.DEFAULT, 600, false)
        const val PLAIN = 0
        const val WHITE = 1
        const val BLACK = 2
        const val GREY = 3
        const val CHOSEN = 4
        const val BRIGHT = 5

        val buttonRole = object : View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(host: View, info: android.view.accessibility.AccessibilityNodeInfo) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = android.widget.Button::class.java.name
            }
        }
    }
}
