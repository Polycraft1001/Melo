package org.francestudent.melo.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.OkHttpClient
import okhttp3.Request
import org.francestudent.melo.model.Track
import java.io.IOException

/** An imported track and what was found for it on YouTube Music. */
data class ImportMatch(val wanted: ImportedTrack, val track: Track?, val score: Double) {
    val isUnsure get() = track != null && score < TrackMatcher.GOOD_SCORE
}

sealed interface ImportReading {
    val name: String?

    /** YouTube playlists need no matching. */
    data class Playable(override val name: String, val tracks: List<Track>) : ImportReading

    /** [name] is null for a text list. */
    data class ToMatch(override val name: String?, val tracks: List<ImportedTrack>) : ImportReading
}

/** Reads a playlist from a link or a text, then finds its tracks on YouTube Music. */
class PlaylistImporter(private val source: InnerTubeClient, private val client: OkHttpClient = Http.client) {

    suspend fun read(input: ImportSource): ImportReading = withContext(Dispatchers.IO) {
        val reading = when (input) {
            is ImportSource.YouTube -> {
                val (name, tracks) = source.playlist(input.id)
                if (tracks.isEmpty()) throw PlaylistNotFoundException()
                return@withContext ImportReading.Playable(name, tracks)
            }
            is ImportSource.Spotify -> readSpotify(input)
            is ImportSource.Deezer -> readDeezer(input.id)
            is ImportSource.DeezerShortLink -> readDeezer(followDeezerLink(input.url))
            is ImportSource.AppleMusic -> PlaylistImportParser.appleMusic(get(input.url)).toReading()
            is ImportSource.SoundCloud -> readSoundCloud(input.url)
            is ImportSource.Text -> ImportReading.ToMatch(null, PlaylistImportParser.textList(input.text))
        }
        if (reading.tracks.isEmpty()) throw PlaylistNotFoundException()
        reading.copy(tracks = reading.tracks.take(MAX_TRACKS))
    }

    /** Best result for [wanted]; throws when the search itself fails. */
    suspend fun match(wanted: ImportedTrack): ImportMatch {
        // The ISRC points to the exact recording when YouTube Music knows it.
        wanted.isrc?.let { isrc ->
            val best = TrackMatcher.best(source.search(isrc, SearchCategory.Songs).tracks, wanted)
            if (best != null && best.second >= TrackMatcher.GOOD_SCORE) return ImportMatch(wanted, best.first, best.second)
        }
        val best = TrackMatcher.best(source.search(wanted.searchQuery, SearchCategory.Songs).tracks, wanted)
        return ImportMatch(wanted, best?.first, best?.second ?: 0.0)
    }

    private fun PlaylistImportParser.Parsed.toReading() = ImportReading.ToMatch(name, tracks)

    private fun get(url: String, headers: Map<String, String> = emptyMap()): String {
        val request = Request.Builder().url(url).header("User-Agent", Http.USER_AGENT)
        headers.forEach { (name, value) -> request.header(name, value) }
        return with(Http) { client.text(request.build()) }
    }

    private fun readSpotify(input: ImportSource.Spotify): ImportReading.ToMatch {
        val html = get("https://open.spotify.com/embed/${input.kind}/${input.id}")
        val embed = PlaylistImportParser.spotifyEmbed(html).toReading()
        // The embed page stops at 100 tracks: read the rest like the web player does.
        if (input.kind != "playlist" || embed.tracks.size < PlaylistImportParser.SPOTIFY_EMBED_LIMIT) return embed
        val full = try {
            readFullSpotify(input.id, PlaylistImportParser.spotifyToken(html))
        } catch (_: IOException) {
            emptyList() // Unofficial API: keep the first 100 tracks if it changes.
        }
        return if (full.size > embed.tracks.size) embed.copy(tracks = full) else embed
    }

    private fun readFullSpotify(id: String, token: String?): List<ImportedTrack> {
        val bundleUrl = PlaylistImportParser.spotifyBundleUrl(get("https://open.spotify.com/"))
        val hash = bundleUrl?.let { PlaylistImportParser.spotifyPlaylistHash(get(it)) }
        if (token == null || hash == null) return emptyList()
        val tracks = mutableListOf<ImportedTrack>()
        var offset = 0
        while (offset < MAX_TRACKS) {
            val variables =
                """{"uri":"spotify:playlist:$id","offset":$offset,"limit":500,"enableWatchFeedEntrypoint":false}"""
            val url = "https://api-partner.spotify.com/pathfinder/v1/query".toHttpUrl().newBuilder()
                .addQueryParameter("operationName", "fetchPlaylist")
                .addQueryParameter("variables", variables)
                .addQueryParameter("extensions", """{"persistedQuery":{"version":1,"sha256Hash":"$hash"}}""")
                .build()
            val headers = mapOf("Authorization" to "Bearer $token", "app-platform" to "WebPlayer")
            val page = PlaylistImportParser.spotifyPage(get(url.toString(), headers))
            tracks += page.tracks
            offset += page.itemCount
            if (page.itemCount == 0 || offset >= page.totalCount) break
        }
        return tracks
    }

    private fun followDeezerLink(url: String): String {
        val request = Request.Builder().url(url).header("User-Agent", Http.USER_AGENT).build()
        val target = client.newCall(request).execute().use { it.request.url.toString() }
        return (ImportSource.detect(target) as? ImportSource.Deezer)?.id ?: throw PlaylistNotFoundException()
    }

    private fun readDeezer(id: String): ImportReading.ToMatch {
        val base = "https://api.deezer.com/playlist/".toHttpUrl().newBuilder().addPathSegment(id).build()
        val name = PlaylistImportParser.deezerName(get(base.toString()))
        val tracks = mutableListOf<ImportedTrack>()
        var next: String? = "$base/tracks?limit=100&index=0"
        while (next != null && tracks.size < MAX_TRACKS) {
            val (page, following) = PlaylistImportParser.deezerPage(get(next))
            tracks += page
            next = following.takeIf { page.isNotEmpty() }
        }
        return ImportReading.ToMatch(name, tracks)
    }

    private fun readSoundCloud(url: String): ImportReading.ToMatch {
        val scripts = PlaylistImportParser.soundCloudScripts(get("https://soundcloud.com/"))
        val clientId = scripts.asReversed().firstNotNullOfOrNull { PlaylistImportParser.soundCloudClientId(get(it)) }
            ?: throw DecodingException("No SoundCloud client id")
        fun api(path: String, name: String, value: String) = get(
            "https://api-v2.soundcloud.com/$path".toHttpUrl().newBuilder()
                .addQueryParameter(name, value)
                .addQueryParameter("client_id", clientId)
                .build().toString(),
        )
        val (name, entries) = PlaylistImportParser.soundCloudPlaylist(api("resolve", "url", url))
        // Only the first rows are complete: the others are fetched 50 at a time.
        val fetched = entries.filter { it.track == null }.chunked(50).flatMap { missing ->
            val json = api("tracks", "ids", missing.joinToString(",") { it.id })
            PlaylistImportParser.soundCloudEntries(Json.parseToJsonElement(json))
        }.associate { it.id to it.track }
        return ImportReading.ToMatch(name, entries.mapNotNull { it.track ?: fetched[it.id] })
    }

    private companion object {
        /** Only stops a runaway pagination. */
        const val MAX_TRACKS = 10_000
    }
}
