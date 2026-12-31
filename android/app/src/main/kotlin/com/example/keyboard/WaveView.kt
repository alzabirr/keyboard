package com.example.keyboard

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.os.SystemClock
import android.view.View
import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin

/** Loudness as columns of dots. A voice moves through it, newest on the right. */
class WaveView(context: Context, private val columns: Int, color: Int) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
    private val levels = FloatArray(columns)
    private var skip = 0
    private var peak = 0f

    /** Faint until the microphone is really on. */
    var listening = true

    /** Moves by itself, as an ornament. */
    var playing = false

    fun add(level: Float) {
        peak = maxOf(peak, level)
        if (++skip % 2 != 0) return
        levels.copyInto(levels, 0, 1)
        levels[levels.lastIndex] = peak
        peak = 0f
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        paint.alpha = if (listening) 255 else 110
        val moving = playing && ValueAnimator.areAnimatorsEnabled()
        val time = if (moving) SystemClock.uptimeMillis() % 6283 / 1000.0 else 1.0
        val step = width / columns.toFloat()
        val tallest = ((height / step - 1) / 2).toInt().coerceIn(0, 3)
        for (i in 0 until columns) {
            val level = if (playing) ((sin(time * 3 + i * .55) * .5 + .5) * sin(PI * (i + .5) / columns)).toFloat() * .7f else levels[i]
            // Fewer dots towards both ends.
            val most = minOf(tallest, i, columns - 1 - i)
            val dots = (level * 5).roundToInt().coerceIn(0, most)
            for (k in -dots..dots) canvas.drawCircle(step * (i + .5f), height / 2f + k * step, step * .3f, paint)
        }
        if (moving) postInvalidateOnAnimation()
    }
}
