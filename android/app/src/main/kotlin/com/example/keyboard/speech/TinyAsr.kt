package com.example.keyboard.speech

/** Native engine calls (voice_jni.c). Use from one thread. */
internal object TinyAsr {
    const val EXPECTED_VERSION = 10

    init {
        System.loadLibrary("voice")
    }

    external fun version(): Int
    external fun load(asrPath: String, vadPath: String): Long
    external fun freeModel(model: Long)
    external fun open(model: Long, lang: String): Long
    external fun push(session: Long, pcm: FloatArray, count: Int): ByteArray?
    external fun finish(session: Long): ByteArray?
    external fun close(session: Long)
}
