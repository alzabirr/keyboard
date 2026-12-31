package com.example.keyboard.bubble

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Outline
import android.graphics.PixelFormat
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
import com.example.keyboard.WaveView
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
    private var round = false
    private var wave: WaveView? = null

    private val params = WindowManager.LayoutParams(
        WindowManager.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
        PixelFormat.TRANSLUCENT,
    ).apply { title = "Wave Text bubble" }

    @SuppressLint("ClickableViewAccessibility") // a touch that is not a drag becomes performClick
    fun showMicrophone(language: Language) = show {
        addView(button(R.drawable.ic_mic, "Dictate in ${language.englishName}", 18) { actions.onMic() }.apply {
            background = body()
            setOnTouchListener(Dragging())
        }, FrameLayout.LayoutParams(dp(64), dp(64)))
        round = true
    }

    fun showRecording(listening: Boolean, canFinish: Boolean) {
        val opens = shown && round
        show {
            addView(LinearLayout(context).apply {
                gravity = Gravity.CENTER_VERTICAL
                background = body()
                addView(button(R.drawable.ic_close, "Cancel dictation", 18) { actions.onCancel() }, LinearLayout.LayoutParams(dp(60), dp(64)))
                addView(
                    WaveView(context, 11, Color.WHITE).also { wave = it; it.listening = listening },
                    LinearLayout.LayoutParams(dp(108), dp(64)),
                )
                addView(button(R.drawable.ic_check, "Done", 20, INK, disc()) { actions.onDone() }.apply {
                    isEnabled = canFinish
                    alpha = if (canFinish) 1f else 0.35f
                }, LinearLayout.LayoutParams(dp(64), dp(64)))
                if (opens) open(this)
            })
        }
    }

    /** The round bubble grows into the capsule, away from the edge it rests at. */
    private fun open(capsule: View) {
        if (!ValueAnimator.areAnimatorsEnabled()) return
        val right = prefs.bubbleOnRight
        var share = 0f
        capsule.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                val seen = view.height + ((view.width - view.height) * share).roundToInt()
                val left = if (right) view.width - seen else 0
                outline.setRoundRect(left, 0, left + seen, view.height, view.height / 2f)
            }
        }
        capsule.clipToOutline = true
        ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 260
            interpolator = PathInterpolator(.23f, 1f, .32f, 1f)
            addUpdateListener {
                share = it.animatedValue as Float
                capsule.invalidateOutline()
            }
            start()
        }
    }

    fun showMessage(message: String) = show {
        addView(TextView(context).apply {
            text = message
            textSize = 15f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            minHeight = dp(64)
            setPadding(dp(22), dp(8), dp(22), dp(8))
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
        round = false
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
                }
                MotionEvent.ACTION_MOVE -> {
                    if (!moving && hypot(dx, dy) > slop) moving = true
                    if (moving) {
                        view.isPressed = false
                        params.x = (startX + if (prefs.bubbleOnRight) -dx else dx).roundToInt()
                        params.y = (startY + dy).roundToInt().coerceIn(dp(32), screenHeight() - dp(140))
                        windows.updateViewLayout(root, params)
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    view.isPressed = false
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

    private fun button(icon: Int, description: String, padding: Int, colour: Int = Color.WHITE, behind: Drawable? = null, action: () -> Unit) = ImageButton(context).apply {
        setImageResource(icon)
        imageTintList = ColorStateList.valueOf(colour)
        // A button's own shadow would be cut off at the window's edge and show as a square.
        stateListAnimator = null
        elevation = 0f
        scaleType = ImageView.ScaleType.FIT_CENTER
        contentDescription = description
        background = RippleDrawable(ColorStateList.valueOf(if (behind == null) 0x40FFFFFF else 0x20000000), behind, null)
        // After the background, whose own inset would replace it.
        setPadding(dp(padding), dp(padding), dp(padding), dp(padding))
        setOnClickListener { action() }
    }

    /** Black with a light edge, so it stays visible on dark apps. */
    private fun body() = GradientDrawable().apply {
        cornerRadius = dp(32).toFloat()
        setColor(INK)
        setStroke(dp(1), 0x66FFFFFF)
    }

    private fun disc() = InsetDrawable(GradientDrawable().apply {
        shape = GradientDrawable.OVAL
        setColor(Color.WHITE)
    }, dp(8))

    private fun dp(value: Int) = (value * context.resources.displayMetrics.density).roundToInt()

    private companion object {
        val INK = Color.rgb(0x11, 0x11, 0x11)
    }
}
