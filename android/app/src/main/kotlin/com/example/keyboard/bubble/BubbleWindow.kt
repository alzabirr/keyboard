package com.example.keyboard.bubble

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Outline
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.RippleDrawable
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.ViewOutlineProvider
import android.view.WindowManager
import android.view.animation.PathInterpolator
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import com.example.keyboard.Prefs
import com.example.keyboard.R
import com.example.keyboard.speech.Language
import kotlin.math.hypot
import kotlin.math.roundToInt

/** The bubble itself. Its window is only as big as what is drawn, so the app behind stays usable. */
class BubbleWindow(private val context: Context, private val prefs: Prefs, private val actions: Actions) {
    interface Actions {
        fun onMic()
        fun onCancel()
        fun onDone()
    }

    private val windows = context.getSystemService(WindowManager::class.java)
    private val root = FrameLayout(context)
    private var shown = false
    private var small = false
    private var wave: VoiceLine? = null
    private var done: View? = null

    private val params = WindowManager.LayoutParams(
        WindowManager.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
        PixelFormat.TRANSLUCENT,
    ).apply { title = "Wave Text bubble" }

    @SuppressLint("ClickableViewAccessibility") // a touch that is not a drag becomes performClick
    fun showMicrophone(language: Language) = show {
        addView(button(R.drawable.ic_logo, "Dictate in ${language.englishName}", 10) { actions.onMic() }.apply {
            background = body()
            setOnTouchListener(Dragging())
        }, FrameLayout.LayoutParams(dp(SIZE), dp(SIZE)))
        small = true
    }

    fun showRecording(listening: Boolean, canFinish: Boolean) {
        val opens = shown && small
        if (wave == null) show {
            addView(LinearLayout(context).apply {
                gravity = Gravity.CENTER_VERTICAL
                background = body()
                addView(button(R.drawable.ic_close, "Cancel dictation", 15) { actions.onCancel() }, LinearLayout.LayoutParams(dp(SIZE), dp(SIZE)))
                addView(
                    VoiceLine(context, INK).also { wave = it },
                    LinearLayout.LayoutParams(dp(72), dp(SIZE)),
                )
                addView(button(R.drawable.ic_check, "Done", 15, Color.WHITE, block()) { actions.onDone() }.also { done = it }, LinearLayout.LayoutParams(dp(SIZE), dp(SIZE)))
                if (opens) open(this)
            })
        }
        // Changed in place, so the opening and the wave run on.
        wave?.listening = listening
        done?.isEnabled = canFinish
        done?.alpha = if (canFinish) 1f else 0.35f
    }

    /** The small bubble opens sideways, away from the edge it rests at. */
    private fun open(row: View) {
        if (!ValueAnimator.areAnimatorsEnabled()) return
        val right = prefs.bubbleOnRight
        var share = 0f
        val seen = Rect()
        fun measure() {
            val width = row.height + ((row.width - row.height) * share).roundToInt()
            val left = if (right) row.width - width else 0
            seen.set(left, 0, left + width, row.height)
        }
        row.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                measure()
                outline.setRoundRect(seen, dp(CORNER).toFloat())
            }
        }
        row.clipToOutline = true
        ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 260
            interpolator = PathInterpolator(.23f, 1f, .32f, 1f)
            addUpdateListener {
                share = it.animatedValue as Float
                if (row.height == 0) return@addUpdateListener
                row.invalidateOutline()
                // The edge line moves along with the opening.
                measure()
                row.background.bounds = seen
                row.invalidate()
            }
            start()
        }
    }

    fun showMessage(message: String) = show {
        addView(TextView(context).apply {
            text = message
            textSize = 15f
            setTextColor(INK)
            gravity = Gravity.CENTER
            minHeight = dp(SIZE)
            setPadding(dp(16), dp(8), dp(16), dp(8))
            background = body()
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        })
    }

    fun setLevel(level: Float) {
        wave?.add(level)
    }

    fun hide() {
        if (shown) windows.removeView(root)
        shown = false
    }

    /** Puts the bubble back at its saved edge and height, also after the screen turned. */
    fun place() {
        params.gravity = Gravity.TOP or if (prefs.bubbleOnRight) Gravity.RIGHT else Gravity.LEFT
        params.x = dp(12)
        params.y = (height * screenHeight()).roundToInt()
        if (shown) windows.updateViewLayout(root, params)
    }

    private fun show(fill: FrameLayout.() -> Unit) {
        wave = null
        done = null
        small = false
        root.removeAllViews()
        root.fill()
        place()
        if (!shown) windows.addView(root, params)
        shown = true
    }

    private var height: Float
        get() = if (screenWidth() > screenHeight()) prefs.bubbleHeightSideways else prefs.bubbleHeight
        set(value) = if (screenWidth() > screenHeight()) prefs.bubbleHeightSideways = value else prefs.bubbleHeight = value

    private fun screenHeight() = windows.currentWindowMetrics.bounds.height()
    private fun screenWidth() = windows.currentWindowMetrics.bounds.width()

    /** Moves the bubble with the finger and lets it rest at the nearer edge. A drag never starts recording. */
    private inner class Dragging : View.OnTouchListener {
        private val slop = ViewConfiguration.get(context).scaledTouchSlop
        private var downX = 0f
        private var downY = 0f
        private var startX = 0
        private var startY = 0
        private var moving = false

        override fun onTouch(view: View, event: MotionEvent): Boolean {
            val dx = event.rawX - downX
            val dy = event.rawY - downY
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX
                    downY = event.rawY
                    startX = params.x
                    startY = params.y
                    moving = false
                    view.isPressed = true
                    shrink(view, true)
                }
                MotionEvent.ACTION_MOVE -> {
                    if (!moving && hypot(dx, dy) > slop) moving = true
                    if (moving) {
                        view.isPressed = false
                        shrink(view, false)
                        params.x = (startX + if (prefs.bubbleOnRight) -dx else dx).roundToInt()
                        params.y = (startY + dy).roundToInt().coerceIn(dp(32), screenHeight() - dp(140))
                        windows.updateViewLayout(root, params)
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    view.isPressed = false
                    shrink(view, false)
                    if (moving) {
                        prefs.bubbleOnRight = event.rawX > screenWidth() / 2
                        height = params.y.toFloat() / screenHeight()
                        place()
                    } else if (event.actionMasked == MotionEvent.ACTION_UP) {
                        view.performClick()
                    }
                }
            }
            return true
        }
    }

    /** Gives way under the finger. */
    private fun shrink(view: View, down: Boolean) {
        val size = if (down) .88f else 1f
        view.animate().scaleX(size).scaleY(size).setDuration(120).start()
    }

    private fun button(icon: Int, description: String, padding: Int, colour: Int = INK, behind: Drawable? = null, action: () -> Unit) = ImageButton(context).apply {
        setImageResource(icon)
        imageTintList = ColorStateList.valueOf(colour)
        // A button's own shadow would be cut off at the window's edge and show as a square.
        stateListAnimator = null
        elevation = 0f
        scaleType = ImageView.ScaleType.FIT_CENTER
        contentDescription = description
        background = RippleDrawable(ColorStateList.valueOf(if (behind == null) 0x20000000 else 0x40FFFFFF), behind, null)
        // After the background, whose own inset would replace it.
        setPadding(dp(padding), dp(padding), dp(padding), dp(padding))
        setOnClickListener { action() }
    }

    /** White like the app's icon, with a dark edge, so it can be seen on light and dark apps. */
    private fun body() = GradientDrawable().apply {
        cornerRadius = dp(CORNER).toFloat()
        setColor(Color.WHITE)
        setStroke((1.5f * context.resources.displayMetrics.density).roundToInt(), INK)
    }

    private fun block() = InsetDrawable(GradientDrawable().apply {
        cornerRadius = dp(10).toFloat()
        setColor(INK)
    }, dp(7))

    private fun dp(value: Int) = (value * context.resources.displayMetrics.density).roundToInt()

    private companion object {
        val INK = Color.rgb(0x11, 0x11, 0x11)

        /** The smallest that is still easy to touch. */
        const val SIZE = 48
        const val CORNER = 15
    }
}
