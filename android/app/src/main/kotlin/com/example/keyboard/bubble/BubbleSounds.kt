package com.example.keyboard.bubble

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import com.example.keyboard.R

/** A short soft sound when the bubble opens and when it closes. Silent when the phone is on silent or vibrate. */
class BubbleSounds(context: Context) {
    private val pool = SoundPool.Builder()
        .setMaxStreams(1)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        .build()
    private val opened = pool.load(context, R.raw.bubble_open, 1)
    private val closed = pool.load(context, R.raw.bubble_close, 1)

    fun open() = play(opened)
    fun close() = play(closed)
    fun release() = pool.release()

    private fun play(sound: Int) {
        pool.play(sound, VOLUME, VOLUME, 1, 0, 1f)
    }

    private companion object {
        const val VOLUME = .2f
    }
}
