package com.example.keyboard.speech

import android.content.Context
import java.io.File
import java.io.IOException
import java.security.DigestInputStream
import java.security.MessageDigest
import java.util.zip.GZIPInputStream

/** Unpacks models from the app once, checking them on the way. */
class ModelStore(private val context: Context) {
    private data class Entry(val bytes: Long, val sha256: String)

    private val folder = File(context.noBackupFilesDir, "asr")

    private val entries: Map<String, Entry> by lazy {
        context.assets.open("asr/models.txt").bufferedReader().useLines { lines ->
            lines.filter { it.isNotBlank() }.associate {
                val (name, bytes, sha) = it.trim().split(" ")
                name.removeSuffix(".gz") to Entry(bytes.toLong(), sha)
            }
        }
    }

    /** Path of the unpacked file. The checksum is part of its name, so old revisions never match. */
    @Synchronized
    fun path(name: String): String {
        val entry = entries[name] ?: throw IOException("Unknown model")
        val target = File(folder, "${entry.sha256.take(12)}-$name")
        if (!target.exists()) {
            folder.mkdirs()
            removeStale()
            unpack(name, entry, target)
        }
        return target.path
    }

    /** Removes the unpacked files, so the next [path] unpacks and checks them again. */
    @Synchronized
    fun clear() {
        folder.listFiles()?.forEach { it.delete() }
    }

    private fun unpack(name: String, entry: Entry, target: File) {
        val temp = File(folder, "${target.name}.tmp")
        try {
            val digest = MessageDigest.getInstance("SHA-256")
            DigestInputStream(context.assets.open("asr/$name.gzip"), digest).use { packed ->
                val unpacked = GZIPInputStream(packed, 1 shl 16)
                temp.outputStream().use { out ->
                    val copied = unpacked.copyTo(out, 1 shl 16)
                    if (copied > entry.bytes * MAX_RATIO) throw IOException("Model is too large")
                    out.fd.sync()
                }
                // Anything after the gzip data must be part of the checksum too.
                val rest = ByteArray(4096)
                while (packed.read(rest) >= 0) Unit
            }
            val actual = digest.digest().joinToString("") { "%02x".format(it) }
            if (actual != entry.sha256) throw IOException("Model is damaged")
            if (!temp.renameTo(target)) throw IOException("Could not store the model")
        } finally {
            temp.delete()
        }
    }

    private fun removeStale() {
        val current = entries.map { (name, entry) -> "${entry.sha256.take(12)}-$name" }.toSet()
        folder.listFiles()?.filter { it.name !in current }?.forEach { it.delete() }
    }

    private companion object {
        const val MAX_RATIO = 6
    }
}
