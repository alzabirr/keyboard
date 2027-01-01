package com.example.keyboard.bubble

/** Tells a voice from the sound of the room, so that the wave stands still while nobody speaks. */
class VoiceGate {
    private val recent = FloatArray(FRAMES) { QUIET_ROOM }
    private var next = 0

    /** 0 while there is only the room, up to 1 for a clear voice. [level] comes every 40 ms. */
    fun voice(level: Float): Float {
        recent[next] = level
        next = (next + 1) % FRAMES
        // A voice pauses all the time, a fan does not: the quietest recent moment is the room.
        val room = recent.min().coerceAtMost(LOUDEST_ROOM)
        val from = room * 1.3f + .06f
        return ((level - from) / (CLEAR - from)).coerceIn(0f, 1f)
    }

    private companion object {
        const val FRAMES = 35
        const val QUIET_ROOM = .16f
        const val LOUDEST_ROOM = .3f
        const val CLEAR = .62f
    }
}
