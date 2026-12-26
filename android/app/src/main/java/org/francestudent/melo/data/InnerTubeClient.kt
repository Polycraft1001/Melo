package org.francestudent.melo.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonObject
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.francestudent.melo.model.Track
import java.io.IOException
import java.util.Locale
import java.util.concurrent.TimeUnit

enum class SearchCategory(val params: String) {
    Songs("EgWKAQIIAWoMEA4QChADEAQQCRAF"),
    Videos("EgWKAQIQAWoMEA4QChADEAQQCRAF"),
}

/** Shared HTTP plumbing. */
object Http {
    const val USER_AGENT =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    val client: OkHttpClient = OkHttpClient.Builder().callTimeout(15, TimeUnit.SECONDS).build()

    val jsonType = "application/json".toMediaType()

    /** Blocking: never call from the main thread. */
    fun OkHttpClient.text(request: Request): String = newCall(request).execute().use { response ->
        if (!response.isSuccessful) throw IOException("HTTP ${response.code}")
        response.body.string()
    }
}

/** YouTube Music's internal API (`WEB_REMIX` client), as in the iOS app. */
class InnerTubeClient(private val client: OkHttpClient = Http.client) {

    suspend fun search(query: String, category: SearchCategory): SearchPage =
        InnerTubeParser.searchPage(post("search", mapOf("query" to query, "params" to category.params)))

    suspend fun more(continuation: String): SearchPage =
        InnerTubeParser.searchPage(post("search", emptyMap(), continuation))

/** Name and all the tracks of a YouTube playlist. */
    suspend fun playlist(id: String): Pair<String, List<Track>> {
        val first = InnerTubeParser.playlistPage(post("browse", mapOf("browseId" to "VL" + id.removePrefix("VL"))))
        val title = first.title ?: throw PlaylistNotFoundException()
        val tracks = first.tracks.toMutableList()
        var token = first.continuation
        var pages = 1
// 100 tracks per page; the limit only guards against an endless loop.
        while (token != null && pages++ < 200) {
            val page = InnerTubeParser.playlistPage(post("browse", mapOf("continuation" to token)))
            if (page.tracks.isEmpty()) break
            tracks += page.tracks
            token = page.continuation.takeIf { it != token }
        }
        return title to tracks
    }

    private suspend fun post(
        endpoint: String,
        fields: Map<String, String>,
        continuation: String? = null,
    ): String = withContext(Dispatchers.IO) {
        val url = "https://music.youtube.com/youtubei/v1/$endpoint?prettyPrint=false".toHttpUrl().newBuilder()
        if (continuation != null) {
            url.addQueryParameter("ctoken", continuation)
                .addQueryParameter("continuation", continuation)
                .addQueryParameter("type", "next")
        }
        val locale = Locale.getDefault()
        val body = buildJsonObject {
            putJsonObject("context") {
                putJsonObject("client") {
                    put("clientName", "WEB_REMIX")
                    put("clientVersion", "1.20241211.01.00")
                    put("hl", if (locale.language == "en") "en" else "fr")
                    put("gl", locale.country.takeIf { it.length == 2 } ?: "FR")
                }
            }
            fields.forEach { (name, value) -> put(name, value) }
        }
        val request = Request.Builder()
            .url(url.build())
            .header("Origin", "https://music.youtube.com")
            .header("User-Agent", Http.USER_AGENT)
            .post(body.toString().toRequestBody(Http.jsonType))
            .build()
        with(Http) { client.text(request) }
    }
}
