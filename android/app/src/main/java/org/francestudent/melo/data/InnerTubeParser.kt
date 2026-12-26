package org.francestudent.melo.data

import kotlinx.serialization.json.JsonElement
import org.francestudent.melo.model.Track

data class SearchPage(val tracks: List<Track>, val continuation: String?)

/** [title] is null on continuation pages. */
data class PlaylistPage(val title: String?, val tracks: List<Track>, val continuation: String?)

/**
 * Converts InnerTube JSON into models. Port of the iOS `InnerTubeParser` (tracks only for now).
 * Pure functions, tested with the same captured responses as the iOS app.
 */
object InnerTubeParser {
    private const val ARTIST = "MUSIC_PAGE_TYPE_ARTIST"
    private const val ALBUM = "MUSIC_PAGE_TYPE_ALBUM"
    private const val CHANNEL = "MUSIC_PAGE_TYPE_USER_CHANNEL"
    private const val PODCAST = "MUSIC_PAGE_TYPE_PODCAST_SHOW_DETAIL_PAGE"

    private val typeLabels = setOf(
        "titre", "song", "vidéo", "video", "album", "single", "ep", "artiste", "artist",
        "playlist", "épisode", "episode", "profil", "profile", "podcast", "station",
    )
    private val statisticKeywords = listOf(
        "vues", "views", "lectures", "plays", "auditeurs", "listeners", "abonnés", "subscribers",
    )
    private val thumbnailSize = Regex("""=w\d+-h\d+""")

    private data class Run(val text: String, val browseId: String?, val pageType: String?)

    /** Runs between two " • " separators. */
    private class RunGroup(val runs: List<Run>) {
        val text = runs.joinToString("") { it.text }.trim()
        val looksLikeStatistic get() = statisticKeywords.any { it in text.lowercase() }
        fun has(type: String) = runs.any { it.pageType == type }
        fun browseId(type: String) = runs.firstOrNull { it.pageType == type }?.browseId
    }

    fun searchPage(json: String): SearchPage {
        val root = parseJson(json)
        if (root["contents"] == null && root["continuationContents"] == null) {
            throw DecodingException("No search contents")
        }
        val tracks = root.findAll("musicResponsiveListItemRenderer")
            .mapNotNull(::track)
            .distinctBy { it.id }
            .toList()
        val continuation = root.findAll("nextContinuationData").firstOrNull()["continuation"].string
        return SearchPage(tracks, continuation)
    }

    /** First page of a playlist, or a continuation page. */
    fun playlistPage(json: String): PlaylistPage {
        val root = parseJson(json)
        val header = root.findAll("musicResponsiveHeaderRenderer").firstOrNull()
        val title = header?.let { runs(it["title"]).joinToString("") { run -> run.text } }
        val tracks = root.findAll("musicResponsiveListItemRenderer").mapNotNull(::track).toList()
        val continuation = root.findAll("continuationCommand").firstOrNull()["token"].string
            ?: root.findAll("nextContinuationData").firstOrNull()["continuation"].string
        return PlaylistPage(title, tracks, continuation)
    }

    private fun track(renderer: JsonElement): Track? {
        val columns = renderer["flexColumns"].items.map {
            runs(it["musicResponsiveListItemFlexColumnRenderer"]["text"])
        }
        val title = columns.firstOrNull()?.joinToString("") { it.text }.orEmpty()
        if (title.isEmpty()) return null
        // Rows opening a page are artists, albums or playlists.
        if (renderer["navigationEndpoint"]["browseEndpoint"]["browseId"].string != null) return null
        val id = renderer["playlistItemData"]["videoId"].string ?: return null

        val allGroups = groups(columns.getOrNull(1).orEmpty())
        if (allGroups.any { it.has(PODCAST) }) return null
        val subtitle = if (allGroups.firstOrNull()?.text?.lowercase() in typeLabels) allGroups.drop(1) else allGroups

        val album = columns.drop(1).flatMap(::groups).firstOrNull { it.has(ALBUM) }
        val artist = subtitle.firstOrNull { it.has(ARTIST) || it.has(CHANNEL) }
            ?: subtitle.firstOrNull { parseDuration(it.text) == null && !it.looksLikeStatistic }

        return Track(
            id = id,
            title = title,
            artistName = artist?.text.orEmpty(),
            artistId = artist?.browseId(ARTIST),
            albumTitle = album?.text,
            albumId = album?.browseId(ALBUM),
            durationSeconds = subtitle.lastOrNull()?.let { parseDuration(it.text) } ?: fixedDuration(renderer),
            artworkUrl = artworkUrl(renderer["thumbnail"]),
            isExplicit = renderer["badges"].findAll("iconType").any { it.string == "MUSIC_EXPLICIT_BADGE" },
        )
    }

    /** Playlist pages show the duration in its own column. */
    private fun fixedDuration(renderer: JsonElement): Int? = renderer["fixedColumns"].items.firstNotNullOfOrNull {
        val text = runs(it["musicResponsiveListItemFixedColumnRenderer"]["text"]).joinToString("") { run -> run.text }
        parseDuration(text)
    }

    private fun runs(text: JsonElement?): List<Run> = text["runs"].items.mapNotNull { run ->
        val value = run["text"].string ?: return@mapNotNull null
        val browse = run["navigationEndpoint"]["browseEndpoint"]
        val pageType = browse["browseEndpointContextSupportedConfigs"]["browseEndpointContextMusicConfig"]["pageType"]
        Run(value, browse["browseId"].string, pageType.string)
    }

    private fun groups(runs: List<Run>): List<RunGroup> {
        val groups = mutableListOf<List<Run>>()
        var current = mutableListOf<Run>()
        for (run in runs) {
            if (run.text.trim() == "•") {
                groups += current
                current = mutableListOf()
            } else {
                current += run
            }
        }
        groups += current
        return groups.map(::RunGroup).filter { it.text.isNotEmpty() }
    }

    /** "5:38" → 338, "1:02:05" → 3725. */
    fun parseDuration(text: String): Int? {
        val parts = text.trim().split(":")
        if (parts.size !in 2..3) return null
        val numbers = parts.map { it.toIntOrNull() ?: return null }
        return numbers.fold(0) { total, number -> total * 60 + number }
    }

    /** Biggest thumbnail, upscaled to 544 px for Google user-content URLs. */
    private fun artworkUrl(container: JsonElement?): String? =
        container.findAll("thumbnails").firstOrNull().items.lastOrNull()["url"].string
            ?.replace(thumbnailSize, "=w544-h544")
}
