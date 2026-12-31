package com.example.keyboard.speech

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaRecorder

/** 16 kHz mono sound, in frames. */
interface SoundSource {
    /** Fills [frame] and returns the number of samples, or a value of 0 or less when it cannot. */
    fun read(frame: ShortArray): Int
    fun close()
}

class Microphone @SuppressLint("MissingPermission") constructor(context: Context) : SoundSource {
    private val audio = context.getSystemService(AudioManager::class.java)
    private val record = AudioRecord(
        MediaRecorder.AudioSource.VOICE_RECOGNITION,
        Dictation.SAMPLE_RATE,
        AudioFormat.CHANNEL_IN_MONO,
        AudioFormat.ENCODING_PCM_16BIT,
        Dictation.SAMPLE_RATE * 2 * 2, // two seconds
    )

    init {
        try {
            check(!inCall()) { "Phone call" }
            check(record.state == AudioRecord.STATE_INITIALIZED) { "Microphone unavailable" }
            record.startRecording()
            check(record.recordingState == AudioRecord.RECORDSTATE_RECORDING) { "Microphone busy" }
        } catch (e: RuntimeException) {
            record.release()
            throw e
        }
    }

    private var frames = 0

    override fun read(frame: ShortArray): Int {
        // Twice a second. Never listen in on a call, and notice when Android feeds silence instead of failing.
        if (frames++ % 12 == 11 && (inCall() || record.activeRecordingConfiguration?.isClientSilenced == true)) return 0
        return record.read(frame, 0, frame.size)
    }

    /** Ringing, or in a call of any app. */
    private fun inCall() = audio.mode != AudioManager.MODE_NORMAL

    override fun close() {
        runCatching { record.stop() }
        record.release()
    }
}
