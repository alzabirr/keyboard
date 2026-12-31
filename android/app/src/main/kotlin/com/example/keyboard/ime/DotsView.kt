package com.example.keyboard.ime

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.view.View
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/** The dotted circle: still rings when ready, spokes that follow the voice when listening. */
class DotsView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var shown = 0f
    private var phase = 0f

    var listening = false
        set(value) {
            field = value
            if (!value) shown = 0f
            invalidate()
        }

    fun setLevel(level: Float) {
        // Rise quickly, fall slowly.
        shown += (level - shown) * if (level > shown) 0.6f else 0.2f
        if (ValueAnimator.areAnimatorsEnabled()) phase += 0.05f
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val unit = minOf(width, height) / 260f
        canvas.translate(width / 2f, height / 2f)
        for (i in 0 until SPOKES) {
            val angle = 2 * PI * i / SPOKES
            val x = cos(angle).toFloat() * unit
            val y = sin(angle).toFloat() * unit
            if (listening) {
                paint.color = Color.BLACK or 0x111111
                val wave = 0.55 + 0.45 * sin(angle * 5 + phase) * cos(angle * 2 - phase / 2)
                val count = 1 + (shown * 6 * wave).roundToInt().coerceIn(0, 5)
                for (k in 0 until count) {
                    val r = 58f + k * 12f
                    canvas.drawCircle(x * r, y * r, (2.6f + 0.15f * k) * unit, paint)
                }
            } else {
                paint.color = Color.rgb(0x7D, 0x7D, 0x7D)
                var r = 16f
                while (r <= 124f) {
                    canvas.drawCircle(x * r, y * r, 1.3f * unit, paint)
                    r += 12f
                }
            }
        }
    }

    private companion object {
        const val SPOKES = 36
    }
}
