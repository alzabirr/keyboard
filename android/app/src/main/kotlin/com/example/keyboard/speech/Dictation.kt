package com.example.keyboard.speech

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.annotation.VisibleForTesting
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.math.sqrt

enum class DictationError { MICROPHONE, MODEL, TOO_SLOW }

/**
 * One recording at a time: microphone thread → bounded queue → speech thread.
 * Call from the main thread; the listener is called there too. After [cancel] nothing more arrives.
 */
class Dictation(private val context: Context, private val listener: Listener) {
    interface Listener {
        fun onListening()
        fun onLevel(level: Float)

        /** The words so far. Each call replaces the one before. */
        fun onPartial(text: String)
        fun onText(text: String)
        fun onError(error: DictationError)
    }

    private class Job(val language: Language) {
        val frames = ArrayBlockingQueue<ShortArray>(FRAMES_PER_SECOND)
        @Volatile var stopped = false
        @Volatile var cancelled = false
        @Volatile var failure: DictationError? = null
    }

    private val store = ModelStore(context.applicationContext)
    private val main = Handler(Looper.getMainLooper())
    private val speech = Executors.newSingleThreadExecutor { Thread(it, "speech") }
    private var job: Job? = null

    // Speech thread only.
    private var model = 0L
    private var modelName: String? = null

    /** Loads the model ahead of the first tap. */
    fun prepare(language: Language) = speech.execute { runCatching { load(language) } }

    fun start(language: Language) {
        cancel()
        val next = Job(language)
        job = next
        speech.execute { run(next) }
    }

    /** Stops the microphone and finishes recognition. The text arrives in [Listener.onText]. */
    fun stop() {
        job?.stopped = true
    }

    fun cancel() {
        job?.cancelled = true
        job = null
    }

    /** Frees the model's memory. The next use loads it again. */
    fun release() {
        cancel()
        speech.execute(::unload)
    }

    fun destroy() {
        release()
        speech.shutdown()
    }

    private fun run(job: Job) {
        if (job.cancelled) return
        var session = 0L
        var capture: Thread? = null
        try {
            load(job.language)
            session = TinyAsr.open(model, job.language.code)
            val source = try {
                openSource(context)
            } catch (_: RuntimeException) {
                job.failure = DictationError.MICROPHONE
                return
            }
            capture = Thread({ capture(job, source) }, "microphone").apply { start() }
            post(job) { onListening() }

            val transcript = Transcript()
            val pcm = FloatArray(FRAME)
            var shown = ""
            while (!job.cancelled && job.failure == null) {
                val frame = job.frames.poll(20, TimeUnit.MILLISECONDS)
                if (frame == null) {
                    if (!capture.isAlive && job.frames.isEmpty()) break
                    continue
                }
                for (i in frame.indices) pcm[i] = frame[i] / 32768f
                transcript.apply(TinyAsr.push(session, pcm, frame.size))
                val words = transcript.text()
                if (words.isNotEmpty() && words != shown) {
                    shown = words
                    post(job) { onPartial(words) }
                }
            }
            if (job.cancelled || job.failure != null) return
            transcript.apply(TinyAsr.finish(session))
            val text = transcript.text()
            post(job) {
                this@Dictation.job = null
                onText(text)
            }
        } catch (_: Exception) {
            job.failure = DictationError.MODEL
        } catch (_: LinkageError) {
            job.failure = DictationError.MODEL // not a 64-bit ARM phone
        } finally {
            job.stopped = true
            capture?.join()
            job.frames.clear()
            if (session != 0L) TinyAsr.close(session)
            job.failure?.let { error ->
                post(job) {
                    this@Dictation.job = null
                    onError(error)
                }
            }
        }
    }

    private fun capture(job: Job, source: SoundSource) {
        try {
            while (!job.stopped && !job.cancelled) {
                val frame = ShortArray(FRAME)
                val count = source.read(frame)
                if (count <= 0) {
                    job.failure = DictationError.MICROPHONE
                    return
                }
                val samples = if (count == FRAME) frame else frame.copyOf(count)
                // The microphone keeps two more seconds while this waits.
                if (!job.frames.offer(samples, 1500, TimeUnit.MILLISECONDS)) {
                    if (!job.cancelled) job.failure = DictationError.TOO_SLOW
                    return
                }
                val level = loudness(samples)
                post(job) { onLevel(level) }
            }
        } finally {
            source.close()
        }
    }

    private fun post(job: Job, action: Listener.() -> Unit) {
        main.post { if (job === this.job && !job.cancelled) listener.action() }
    }

    private fun load(language: Language) {
        if (modelName == language.model) return
        unload()
        check(TinyAsr.version() == TinyAsr.EXPECTED_VERSION) { "Engine version" }
        model = try {
            open(language)
        } catch (_: RuntimeException) {
            // The unpacked copy may have been damaged since. The one inside the app is still good.
            store.clear()
            open(language)
        }
        modelName = language.model
    }

    private fun open(language: Language) = TinyAsr.load(store.path(language.model), store.path("silero_vad.onnx"))

    private fun unload() {
        if (model != 0L) TinyAsr.freeModel(model)
        model = 0L
        modelName = null
    }

    companion object {
        const val SAMPLE_RATE = 16_000
        const val FRAME = 640 // 40 ms
        private const val FRAMES_PER_SECOND = SAMPLE_RATE / FRAME

        /** Tests replace the microphone with recorded computer speech. */
        @VisibleForTesting
        var openSource: (Context) -> SoundSource = ::Microphone

        /** 0 for silence to 1 for loud speech. */
        fun loudness(samples: ShortArray): Float {
            if (samples.isEmpty()) return 0f
            var sum = 0.0
            for (s in samples) sum += s.toDouble() * s
            return (sqrt(sum / samples.size) / 5000).coerceAtMost(1.0).let(::sqrt).toFloat()
        }
    }
}
