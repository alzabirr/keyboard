package com.example.keyboard.bubble

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.os.SystemClock
import android.view.View
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.sin

/**
 * The voice as a wave that starts in the middle and runs out to both ends.
 * Without a voice it is a straight line that does not move at all.
 */
class VoiceLine(context: Context, color: Int) : View(context) {
    private class Line(val height: Float, val behind: Double, val alpha: Int, val width: Float)

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        this.color = color
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val path = Path()
    private val gate = VoiceGate()
    private var heard = 0f
    private var loud = 0f

    /** How far the wave swells now, and before that: one value for each step on the way to the ends. */
    private val swells = FloatArray(STEPS + 1)
    private var waiting = 0f
    private var run = 0.0
    private var last = 0L

    /** Faint until the microphone is really on. */
    var listening = false
        set(value) {
            field = value
            if (!value) heard = 0f
            invalidate()
        }

    fun add(level: Float) {
        heard = gate.voice(level)
        if (heard > 0f) invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val now = SystemClock.uptimeMillis()
        step((now - last).coerceAtMost(50) / 1000f)
        last = now

        val density = resources.displayMetrics.density
        // Room for the round ends, where all three lines meet in one point.
        val edge = 3 * density
        for (line in LINES) {
            path.rewind()
            for (i in 0..POINTS) {
                val u = i / POINTS.toDouble()
                val away = abs(2 * u - 1)
                val tall = height * .43 * swellAt(away) * line.height * sin(PI * u).coerceAtLeast(0.0).pow(1.4)
                val y = height / 2.0 - tall * sin(2 * PI * TURNS * (u - .5) - run - line.behind)
                val x = edge + (width - 2 * edge) * u.toFloat()
                if (i == 0) path.moveTo(x, y.toFloat()) else path.lineTo(x, y.toFloat())
            }
            paint.strokeWidth = line.width * density
            paint.alpha = if (listening) line.alpha else line.alpha / 3
            canvas.drawPath(path, paint)
        }
        if (heard > 0f || loud > 0f || swells.any { it > 0f }) postInvalidateOnAnimation()
    }

    private fun step(passed: Float) {
        waiting += passed
        while (waiting >= STEP_SECONDS) {
            waiting -= STEP_SECONDS
            // Quick to rise, slower to fall, like a voice. Eased twice, so the wave has no corners.
            loud += (heard - loud) * if (heard > loud) .22f else .09f
            if (heard == 0f && loud < .01f) loud = 0f
            var swell = swells[0] + (loud - swells[0]) * .2f
            if (loud == 0f && swell < .01f) swell = 0f
            swells.copyInto(swells, 1, 0, STEPS)
            swells[0] = swell
        }
        if (ValueAnimator.areAnimatorsEnabled()) run += passed * (5 + 6 * swells[0])
    }

    /** The swell on the way from the middle, 0, to an end, 1. */
    private fun swellAt(away: Double): Double {
        val at = away * (STEPS - 1)
        val step = at.toInt().coerceAtMost(STEPS - 1)
        return swells[step] + (swells[step + 1] - swells[step]) * (at - step)
    }

    private companion object {
        const val POINTS = 72
        const val TURNS = 2.2

        /** From the middle to the ends in a quarter of a second. */
        const val STEPS = 25
        const val STEP_SECONDS = .01f

        // One ribbon: the strong line last, on top.
        val LINES = listOf(
            Line(height = .4f, behind = 1.1, alpha = 60, width = 1.4f),
            Line(height = .7f, behind = .55, alpha = 115, width = 1.6f),
            Line(height = 1f, behind = 0.0, alpha = 255, width = 2.8f),
        )
    }
}
