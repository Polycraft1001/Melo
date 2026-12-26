package org.francestudent.melo.data

import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonObject
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.IOException
import java.net.URI
import java.util.concurrent.ConcurrentHashMap

/** YouTube refuses to serve this track. */
class StreamUnavailableException(val reason: Reason) : IOException("Stream unavailable: $reason") {
    enum class Reason { ExtractionFailed, AgeRestricted, RegionBlocked, Unavailable, LiveStream, NoCompatibleFormat }
}

/**
 * Finds the audio-only HLS playlist of a track, like the iOS `InnerTubeStreamResolver`:
 * the `VISIONOS` client needs no player JS, but it does need a `visitorData` value.
 *
 * Blocking: it is called from ExoPlayer's loading threads.
 */
class StreamResolver(private val client: OkHttpClient = Http.client) {
    data class PlayerResponse(val hlsManifestUrl: String, val expiresInSeconds: Long?)

    private class CachedStream(val url: String, val expiresAt: Long)

    private val streams = ConcurrentHashMap<String, CachedStream>()
    private var visitorData: String? = null

    fun resolve(trackId: String): String {
        streams[trackId]?.takeIf { it.expiresAt > System.currentTimeMillis() }?.let { return it.url }
        return try {
            attempt(trackId, visitor(refresh = false))
        } catch (error: StreamUnavailableException) {
            if (error.reason != StreamUnavailableException.Reason.ExtractionFailed) throw error
            // Stale or refused visitor data: retry once with a fresh one.
            attempt(trackId, visitor(refresh = true))
        }
    }

    /** Forgets a URL that failed to play. */
    fun invalidate(trackId: String) {
        streams.remove(trackId)
    }

    private fun attempt(trackId: String, visitor: String): String {
        val body = buildJsonObject {
            putJsonObject("context") {
                putJsonObject("client") {
                    put("clientName", "VISIONOS")
                    put("clientVersion", CLIENT_VERSION)
                    put("deviceMake", "Apple")
                    put("deviceModel", "RealityDevice17,1")
                    put("osName", "visionOS")
                    put("osVersion", "26.5.23O471")
                    put("hl", "fr")
                    put("gl", "FR")
                    put("visitorData", visitor)
                }
            }
            put("videoId", trackId)
            put("contentCheckOk", true)
            put("racyCheckOk", true)
        }
        val player = parsePlayerResponse(
            text(
                Request.Builder()
                    .url("https://www.youtube.com/youtubei/v1/player?prettyPrint=false")
                    .header("X-YouTube-Client-Name", "101")
                    .header("X-YouTube-Client-Version", CLIENT_VERSION)
                    .header("X-Goog-Visitor-Id", visitor)
                    .post(body.toString().toRequestBody(Http.jsonType)),
            ),
        )
        val master = text(Request.Builder().url(player.hlsManifestUrl))
        val url = bestAudioPlaylist(master, player.hlsManifestUrl)
            ?: throw StreamUnavailableException(StreamUnavailableException.Reason.NoCompatibleFormat)
        // Renewed 10 minutes early, so that a song never expires while it plays.
        val lifetime = ((player.expiresInSeconds ?: 3600) - 600).coerceAtLeast(60)
        streams[trackId] = CachedStream(url, System.currentTimeMillis() + lifetime * 1000)
        return url
    }

    @Synchronized
    private fun visitor(refresh: Boolean): String {
        if (!refresh) visitorData?.let { return it }
        val body = """{"context":{"client":{"clientName":"WEB","clientVersion":"2.20260101.00.00"}}}"""
        val response = text(
            Request.Builder()
                .url("https://www.youtube.com/youtubei/v1/visitor_id?prettyPrint=false")
                .post(body.toRequestBody(Http.jsonType)),
        )
        val value = parseVisitorData(response) ?: throw DecodingException("No visitorData")
        visitorData = value
        return value
    }

    private fun text(request: Request.Builder): String =
        with(Http) { client.text(request.header("User-Agent", USER_AGENT).build()) }

    companion object {
        private const val CLIENT_VERSION = "1.02"

        fun parseVisitorData(json: String): String? =
            parseJson(json)["responseContext"]["visitorData"].string?.takeIf { it.isNotEmpty() }

        fun parsePlayerResponse(json: String): PlayerResponse {
            val root = parseJson(json)
            val playability = root["playabilityStatus"]
            val failure = when (playability["status"].string) {
                "OK" -> null
                "LOGIN_REQUIRED" -> {
                    val reason = playability["reason"].string.orEmpty().lowercase()
                    // \b: "age" must not match inside another word.
                    if (Regex("""\bage\b|âge""").containsMatchIn(reason)) {
                        StreamUnavailableException.Reason.AgeRestricted
                    } else {
                        StreamUnavailableException.Reason.ExtractionFailed
                    }
                }
                "UNPLAYABLE" -> StreamUnavailableException.Reason.RegionBlocked
                "ERROR" -> StreamUnavailableException.Reason.Unavailable
                else -> StreamUnavailableException.Reason.ExtractionFailed
            }
            if (failure != null) throw StreamUnavailableException(failure)

            val streaming = root["streamingData"]
            val url = streaming["hlsManifestUrl"].string ?: throw StreamUnavailableException(
                if (root["videoDetails"]["isLive"].string == "true") {
                    StreamUnavailableException.Reason.LiveStream
                } else {
                    StreamUnavailableException.Reason.NoCompatibleFormat
                },
            )
            return PlayerResponse(url, streaming["expiresInSeconds"].string?.toLongOrNull())
        }

        /** Audio rendition of an HLS master playlist, AAC-LC (`mp4a.40.2`) preferred over HE-AAC. */
        fun bestAudioPlaylist(master: String, baseUrl: String): String? {
            val audio = linkedMapOf<String, String>()
            val lcGroups = mutableSetOf<String>()
            for (line in master.lineSequence().map { it.trim() }) {
                if (line.startsWith("#EXT-X-MEDIA:") && attribute("TYPE", line) == "AUDIO") {
                    val group = attribute("GROUP-ID", line) ?: continue
                    audio[group] = attribute("URI", line) ?: continue
                } else if (line.startsWith("#EXT-X-STREAM-INF:")) {
                    val group = attribute("AUDIO", line) ?: continue
                    if (attribute("CODECS", line)?.contains("mp4a.40.2") == true) lcGroups += group
                }
            }
            val group = audio.keys.firstOrNull { it in lcGroups } ?: audio.keys.firstOrNull() ?: return null
            return URI(baseUrl).resolve(audio.getValue(group)).toString()
        }

        /** Reads `KEY=value` or `KEY="value"` from an HLS tag line. */
        fun attribute(key: String, line: String): String? {
            val match = Regex("""[:,]${Regex.escape(key)}=(?:"([^"]*)"|([^,]*))""").find(line) ?: return null
            return match.groups[1]?.value ?: match.groups[2]?.value
        }
    }
}
