package org.francestudent.melo.offline

import okhttp3.OkHttpClient
import okhttp3.Request
import org.francestudent.melo.data.Http
import org.francestudent.melo.data.StreamResolver
import java.io.File
import java.io.IOException
import java.net.URI

/**
 * Downloaded tracks: one folder each, with the audio segments and an HLS playlist pointing to them.
 * ExoPlayer plays that playlist like the online one.
 */
class OfflineFiles(
    private val root: File,
    private val resolver: StreamResolver,
    private val client: OkHttpClient = Http.client,
) {
    /** Local playlist of a fully downloaded track. */
    fun playlist(trackId: String): File? = File(folder(trackId), PLAYLIST).takeIf { it.exists() }

    fun delete(trackId: String) {
        folder(trackId).deleteRecursively()
    }

    fun sizeInBytes(): Long = root.walkTopDown().filter { it.isFile }.sumOf { it.length() }

    /** Blocking. Segments already on disk are kept, so an interrupted download resumes. */
    fun download(trackId: String, onProgress: (Float) -> Unit) {
        if (playlist(trackId) != null) return
        val folder = folder(trackId)
        if (!folder.isDirectory && !folder.mkdirs()) throw IOException("Cannot create the download folder")
        val url = resolver.resolve(trackId)
        try {
            val (local, segments) = localPlaylist(request(url) { it.string() }, url)
            segments.forEachIndexed { index, segment ->
                val target = File(folder, segmentName(index))
                if (!target.exists()) {
                    writeWhole(target) { file ->
                        request(segment) { body -> file.outputStream().use { body.byteStream().copyTo(it) } }
                    }
                }
                onProgress((index + 1f) / segments.size)
            }
            // Written last: its presence means that the download is complete.
            writeWhole(File(folder, PLAYLIST)) { it.writeText(local) }
        } catch (error: IOException) {
            resolver.invalidate(trackId)
            throw error
        }
    }

    private fun folder(trackId: String): File {
        require(trackId.matches(Regex("[A-Za-z0-9_-]+"))) { "Unexpected track id" }
        return File(root, trackId)
    }

    private fun <T> request(url: String, read: (okhttp3.ResponseBody) -> T): T {
        val request = Request.Builder().url(url).header("User-Agent", Http.USER_AGENT).build()
        return client.newCall(request).execute().use { response ->
            if (!response.isSuccessful) throw IOException("HTTP ${response.code}")
            read(response.body)
        }
    }

    /** A file never exists half-written under its final name. */
    private fun writeWhole(target: File, write: (File) -> Unit) {
        val temporary = File(target.path + ".part")
        write(temporary)
        if (!temporary.renameTo(target)) throw IOException("Cannot save ${target.name}")
    }

    companion object {
        private const val PLAYLIST = "index.m3u8"
        private val unsupportedTags = listOf("#EXT-X-MAP", "#EXT-X-KEY", "#EXT-X-BYTERANGE")

        private fun segmentName(index: Int) = "$index.aac"

        /** The same playlist with local file names, and the URLs to download. */
        fun localPlaylist(playlist: String, baseUrl: String): Pair<String, List<String>> {
            val segments = mutableListOf<String>()
            val lines = playlist.lines().map { it.trim() }.filter { it.isNotEmpty() }.map { line ->
                if (unsupportedTags.any { line.startsWith(it) }) throw IOException("Unsupported playlist: $line")
                if (line.startsWith("#")) return@map line
                segments += URI(baseUrl).resolve(line).toString()
                segmentName(segments.lastIndex)
            }
            if (segments.isEmpty() || "#EXT-X-ENDLIST" !in lines) throw IOException("Incomplete playlist")
            return lines.joinToString("\n", postfix = "\n") to segments
        }
    }
}
