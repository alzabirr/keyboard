package com.example.keyboard.ime

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.Drawable
import android.view.View
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/** The rings of dots around the microphone, or around a [sign] when there is none. */
class DotsView(context: Context, night: Boolean, private val sign: Drawable? = null) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val big = if (night) Color.rgb(0x44, 0x44, 0x44) else Color.rgb(0xD2, 0xD2, 0xD2)
    private val small = if (night) Color.rgb(0x66, 0x66, 0x66) else Color.rgb(0xA6, 0xA6, 0xA6)

    override fun onDraw(canvas: Canvas) {
        val unit = minOf(width, height) / 260f
        canvas.translate(width / 2f, height / 2f)
        for (i in 0 until SPOKES) {
            val angle = 2 * PI * i / SPOKES
            val x = cos(angle).toFloat() * unit
            val y = sin(angle).toFloat() * unit
            paint.color = big
            canvas.drawCircle(x * 88, y * 88, 5 * unit, paint)
            paint.color = small
            for (r in 104..128 step 12) canvas.drawCircle(x * r, y * r, 1.4f * unit, paint)
        }
        if (sign == null) return
        paint.color = Color.WHITE
        canvas.drawCircle(0f, 0f, 60 * unit, paint)
        val half = (30 * unit).roundToInt()
        sign.setBounds(-half, -half, half, half)
        sign.draw(canvas)
    }

    private companion object {
        const val SPOKES = 36
    }
}
