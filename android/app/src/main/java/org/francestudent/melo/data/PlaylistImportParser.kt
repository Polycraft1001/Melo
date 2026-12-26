package org.francestudent.melo.data

import kotlinx.serialization.json.JsonElement
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import org.francestudent.melo.model.Track
import java.text.Normalizer
import kotlin.math.abs

/** A track read from another service, before it is matched on YouTube Music. */
data class ImportedTrack(
    val title: String,
    val artist: String,
    val durationSeconds: Double? = null,
    /** International code of the recording, when the source gives it. */
    val isrc: String? = null,
) {
    val searchQuery get() = if (artist.isEmpty()) title else "$artist $title"
}

/** The link is valid but leads to nothing readable (private, deleted or empty playlist). */
class PlaylistNotFoundException : Exception()

/** Where a pasted link or text comes from. */
sealed interface ImportSource {
    data class YouTube(val id: String) : ImportSource
    data class Spotify(val kind: String, val id: String) : ImportSource
    data class Deezer(val id: String) : ImportSource
    data class DeezerShortLink(val url: String) : ImportSource
    data class AppleMusic(val url: String) : ImportSource
    data class SoundCloud(val url: String) : ImportSource
    data class Text(val text: String) : ImportSource

    companion object {
        /** Null when there is nothing to read; anything that is not a known link is a text list. */
        fun detect(input: String): ImportSource? {
            val text = input.trim()
            if (text.isEmpty()) return null
            return detectLink(text) ?: Text(text)
        }

        private fun detectLink(text: String): ImportSource? {
            if (text.startsWith("spotify:")) {
                val parts = text.split(":")
                return if (parts.size == 3 && parts[1] in spotifyKinds) Spotify(parts[1], parts[2]) else null
            }
            if ("\n" in text) return null
            val url = (if (text.startsWith("http")) text else "https://$text").toHttpUrlOrNull() ?: return null
            val host = url.host
            val path = url.pathSegments.filter { it.isNotEmpty() }
            fun after(name: String) = path.getOrNull(path.indexOf(name) + 1).takeIf { name in path }
            fun isOn(domain: String) = host == domain || host.endsWith(".$domain")
            return when {
                isOn("youtube.com") || host == "youtu.be" ->
                    url.queryParameter("list")?.takeIf { it.isNotEmpty() }?.let(::YouTube)
                isOn("spotify.com") -> spotifyKinds.firstNotNullOfOrNull { kind -> after(kind)?.let { Spotify(kind, it) } }
                host == "deezer.page.link" || host == "link.deezer.com" -> DeezerShortLink(url.toString())
                isOn("deezer.com") -> after("playlist")?.let(::Deezer)
                host == "music.apple.com" || host == "itunes.apple.com" ->
                    AppleMusic(url.toString()).takeIf { "playlist" in path || "album" in path }
                isOn("soundcloud.com") -> SoundCloud(url.toString()).takeIf { path.size >= 3 && path[1] == "sets" }
                else -> null
            }
        }

        private val spotifyKinds = listOf("playlist", "album")
    }
}

/** Parsers of every source. Pure functions, ported from the iOS `PlaylistImportParser`. */
object PlaylistImportParser {
    data class Parsed(val name: String, val tracks: List<ImportedTrack>)

    private val JsonElement?.number get() = string?.toDoubleOrNull()
    private val JsonElement?.text get() = string?.takeIf { it.isNotEmpty() }

    private fun embeddedJson(html: String, openingTag: String): JsonElement {
        val json = html.substringAfter(openingTag, "").substringBefore("</script>", "")
        return parseJson(json)
    }

    // Spotify

    const val SPOTIFY_EMBED_LIMIT = 100
    private const val SPOTIFY_TAG = """<script id="__NEXT_DATA__" type="application/json">"""

    private fun spotifyState(html: String) = embeddedJson(html, SPOTIFY_TAG)["props"]["pageProps"]["state"]

    fun spotifyEmbed(html: String): Parsed {
        val entity = spotifyState(html)["data"]["entity"] ?: throw DecodingException("No Spotify entity")
        val tracks = entity["trackList"].items.mapNotNull { item ->
            val title = item["title"].text ?: return@mapNotNull null
            ImportedTrack(title, item["subtitle"].string.orEmpty(), item["duration"].number?.div(1000))
        }
        return Parsed(entity["name"].text ?: entity["title"].text ?: "Spotify", tracks)
    }

    /** Anonymous token carried by the embed page. */
    fun spotifyToken(html: String): String? = spotifyState(html)["settings"]["session"]["accessToken"].string

    fun spotifyBundleUrl(html: String): String? =
        Regex("""https://[^"']+/web-player/web-player\.[0-9a-f]+\.js""").find(html)?.value

    fun spotifyPlaylistHash(bundle: String): String? =
        Regex(""""fetchPlaylist","query","([0-9a-f]{64})"""").find(bundle)?.groupValues?.get(1)

    /** [itemCount] includes unavailable rows, to advance the offset. */
    data class SpotifyPage(val tracks: List<ImportedTrack>, val itemCount: Int, val totalCount: Int)

    fun spotifyPage(json: String): SpotifyPage {
        val content = parseJson(json)["data"]["playlistV2"]["content"] ?: throw DecodingException("No Spotify content")
        val items = content["items"].items
        val tracks = items.mapNotNull { item ->
            val track = item["itemV2"]["data"]
            val title = track["name"].text ?: return@mapNotNull null
            val artists = track["artists"]["items"].items.mapNotNull { it["profile"]["name"].string }
            ImportedTrack(title, artists.joinToString(), track["trackDuration"]["totalMilliseconds"].number?.div(1000))
        }
        return SpotifyPage(tracks, items.size, content["totalCount"].string?.toIntOrNull() ?: items.size)
    }

    // Deezer

    private fun deezerRoot(json: String): JsonElement {
        val root = parseJson(json)
        if (root["error"] != null) throw PlaylistNotFoundException()
        return root
    }

    fun deezerName(json: String): String = deezerRoot(json)["title"].text ?: "Deezer"

    /** Tracks of a page and the URL of the next one. */
    fun deezerPage(json: String): Pair<List<ImportedTrack>, String?> {
        val root = deezerRoot(json)
        val tracks = root["data"].items.mapNotNull { item ->
            val title = item["title"].text ?: return@mapNotNull null
            ImportedTrack(title, item["artist"]["name"].string.orEmpty(), item["duration"].number, item["isrc"].text)
        }
        return tracks to root["next"].text
    }

    // Apple Music

    fun appleMusic(html: String): Parsed {
        val root = embeddedJson(html, """<script type="application/json" id="serialized-server-data">""")
        val sections = root.findAll("sections").firstOrNull().items
        val tracks = sections.filter { it["itemKind"].string == "trackLockup" }
            .flatMap { it["items"].items }
            .mapNotNull { item ->
                val title = item["title"].text ?: return@mapNotNull null
                ImportedTrack(title, item["artistName"].string.orEmpty(), item["duration"].number?.div(1000))
            }
        val header = sections.firstOrNull { it["itemKind"].string == "containerDetailHeaderLockup" }
        return Parsed(header["items"].items.firstOrNull()["title"].text ?: "Apple Music", tracks)
    }

    // SoundCloud

    fun soundCloudScripts(html: String): List<String> =
        Regex("""src="(https://a-v2\.sndcdn\.com/assets/[^"]+\.js)"""").findAll(html).map { it.groupValues[1] }.toList()

    fun soundCloudClientId(script: String): String? =
        Regex("""client_id:"([A-Za-z0-9]{32})"""").find(script)?.groupValues?.get(1)

    /** [track] is null when the answer only gives the [id] of the row. */
    data class SoundCloudEntry(val id: String, val track: ImportedTrack?)

    fun soundCloudPlaylist(json: String): Pair<String, List<SoundCloudEntry>> {
        val root = parseJson(json)
        if (root["kind"].string != "playlist") throw PlaylistNotFoundException()
        return (root["title"].text ?: "SoundCloud") to soundCloudEntries(root["tracks"])
    }

    fun soundCloudEntries(tracks: JsonElement?): List<SoundCloudEntry> = tracks.items.mapNotNull { node ->
        val id = node["id"].string ?: return@mapNotNull null
        val metadata = node["publisher_metadata"]
        val track = node["title"].text?.let { title ->
            ImportedTrack(
                title = title,
                artist = metadata["artist"].text ?: node["user"]["username"].string.orEmpty(),
                durationSeconds = node["duration"].number?.div(1000),
                isrc = metadata["isrc"].text,
            )
        }
        SoundCloudEntry(id, track)
    }

    // Text and CSV

    private val listMarker = Regex("""^(\d+[.)]|[-•*])\s+""")

    /** One "Artist - Title" per line, or a CSV with a header line (Exportify, spreadsheets). */
    fun textList(text: String): List<ImportedTrack> = csvList(text) ?: text.lines().mapNotNull { raw ->
        val line = raw.trim().replace(listMarker, "")
        if (line.isEmpty()) return@mapNotNull null
        for (separator in listOf(" – ", " — ", " - ", " | ")) {
            val artist = line.substringBefore(separator, "").trim()
            val title = line.substringAfter(separator, "").trim()
            if (artist.isNotEmpty() && title.isNotEmpty()) return@mapNotNull ImportedTrack(title, artist)
        }
        ImportedTrack(line, "")
    }

    /** Null when the text is not a CSV with a known title column. */
    fun csvList(text: String): List<ImportedTrack>? {
        val rows = csvRows(text)
        val header = rows.firstOrNull()?.map { it.trim().lowercase() } ?: return null
        if (rows.size < 2 || header.size < 2) return null
        fun column(vararg names: String) = header.indexOfFirst { it in names }
        val title = column("track name", "title", "titre", "name", "nom", "song", "chanson")
        if (title < 0) return null
        val artist = column("artist name(s)", "artist name", "artist", "artists", "artiste", "artistes")
        val duration = column("duration (ms)", "duration", "durée", "duree", "length")
        val isrc = column("isrc")
        val inMilliseconds = "ms" in header.getOrElse(duration) { "" }
        return rows.drop(1).mapNotNull { row ->
            fun value(index: Int) = row.getOrNull(index)?.trim()?.takeIf { it.isNotEmpty() }
            ImportedTrack(
                title = value(title) ?: return@mapNotNull null,
                artist = value(artist).orEmpty().replace(";", ", "),
                durationSeconds = value(duration)?.let { csvDuration(it, inMilliseconds) },
                isrc = value(isrc),
            )
        }
    }

    private fun csvRows(text: String): List<List<String>> {
        val firstLine = text.lineSequence().first()
        val separator = if (firstLine.count { it == ';' } > firstLine.count { it == ',' }) ';' else ','
        val rows = mutableListOf<List<String>>()
        var row = mutableListOf<String>()
        val cell = StringBuilder()
        var quoted = false
        fun endCell() {
            row += cell.toString()
            cell.clear()
        }
        fun endRow() {
            endCell()
            if (row.any { it.isNotEmpty() }) rows += row
            row = mutableListOf()
        }
        var index = 0
        while (index < text.length) {
            val char = text[index++]
            when {
                quoted && char == '"' && text.getOrNull(index) == '"' -> {
                    cell.append('"')
                    index++
                }
                quoted && char == '"' -> quoted = false
                quoted -> cell.append(char)
                char == '"' && cell.isEmpty() -> quoted = true
                char == separator -> endCell()
                char == '\n' || char == '\r' -> endRow()
                else -> cell.append(char)
            }
        }
        endRow()
        return rows
    }

    private fun csvDuration(text: String, inMilliseconds: Boolean): Double? {
        if (":" in text) return InnerTubeParser.parseDuration(text)?.toDouble()
        val value = text.replace(',', '.').toDoubleOrNull() ?: return null
        return if (inMilliseconds || value > 10_000) value / 1000 else value
    }
}

/** Picks the best YouTube Music result for an imported track. Same weights as on iOS. */
object TrackMatcher {
    const val GOOD_SCORE = 0.7

    private val marks = Regex("""\p{Mn}+""")
    private val featuring = Regex("""\s*[(\[](feat|ft|with|avec)[^)\]]*[)\]]""")
    private val edition = Regex("""\s+-\s+.*(remaster|version|live|edit|mix).*$""")

    fun best(candidates: List<Track>, wanted: ImportedTrack): Pair<Track, Double>? =
        candidates.map { it to score(it, wanted) }.maxByOrNull { it.second }

    fun score(candidate: Track, wanted: ImportedTrack): Double {
        val title = similarity(normalize(candidate.title), normalize(wanted.title))
        val artist = if (wanted.artist.isEmpty()) {
            0.5
        } else {
            similarity(normalize(candidate.artistName), normalize(wanted.artist))
        }
        val duration = if (candidate.durationSeconds == null || wanted.durationSeconds == null) {
            0.5
        } else {
            val delta = abs(candidate.durationSeconds - wanted.durationSeconds)
            if (delta <= 3) 1.0 else if (delta <= 10) 0.7 else if (delta <= 30) 0.3 else 0.0
        }
        return title * 0.55 + artist * 0.3 + duration * 0.15
    }

    fun normalize(text: String): String = Normalizer.normalize(text, Normalizer.Form.NFD)
        .replace(marks, "")
        .lowercase()
        .replace(featuring, "")
        .replace(edition, "")
        .filter { it.isLetterOrDigit() || it == ' ' }
        .split(" ").filter { it.isNotEmpty() }.joinToString(" ")

    /** Word overlap, robust to word order and extra words. */
    private fun similarity(a: String, b: String): Double {
        if (a.isEmpty() || b.isEmpty()) return 0.0
        if (a == b) return 1.0
        val wordsA = a.split(" ").toSet()
        val wordsB = b.split(" ").toSet()
        val overlap = 2.0 * wordsA.intersect(wordsB).size / (wordsA.size + wordsB.size)
        return if (a in b || b in a) maxOf(overlap, 0.85) else overlap
    }
}
