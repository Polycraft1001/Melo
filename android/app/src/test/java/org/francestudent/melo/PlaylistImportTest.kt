package org.francestudent.melo

import org.francestudent.melo.data.DecodingException
import org.francestudent.melo.data.ImportSource
import org.francestudent.melo.data.ImportedTrack
import org.francestudent.melo.data.InnerTubeParser
import org.francestudent.melo.data.PlaylistImportParser
import org.francestudent.melo.data.PlaylistNotFoundException
import org.francestudent.melo.data.TrackMatcher
import org.francestudent.melo.model.Track
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** Same cases as the iOS `PlaylistImportTests`. */
class PlaylistImportTest {
    private fun fixture(name: String): String =
        checkNotNull(javaClass.getResource("/$name")) { "Missing fixture $name" }.readText()

    @Test fun detectsLinks() {
        val apple = "https://music.apple.com/fr/playlist/todays-hits/pl.f4d106fed2bd41149aaacabb233eb5eb"
        val soundCloud = "https://soundcloud.com/user-123/sets/ma-playlist"
        val expected = mapOf(
            "https://open.spotify.com/playlist/37i9?si=abc" to ImportSource.Spotify("playlist", "37i9"),
            "https://open.spotify.com/intl-fr/album/4m28" to ImportSource.Spotify("album", "4m28"),
            "spotify:playlist:37i9" to ImportSource.Spotify("playlist", "37i9"),
            "https://www.youtube.com/watch?v=abc&list=PLxyz" to ImportSource.YouTube("PLxyz"),
            "www.deezer.com/fr/playlist/908622995" to ImportSource.Deezer("908622995"),
            apple to ImportSource.AppleMusic(apple),
            soundCloud to ImportSource.SoundCloud(soundCloud),
            "Daft Punk - One More Time" to ImportSource.Text("Daft Punk - One More Time"),
        )
        for ((input, source) in expected) assertEquals(source, ImportSource.detect(input))
        assertNull(ImportSource.detect("  \n"))
    }

    @Test fun youTubePlaylistPage() {
        val page = InnerTubeParser.playlistPage(fixture("playlist.json"))
        assertTrue(page.tracks.size >= 20)
        assertEquals(330, page.tracks.first().durationSeconds)
        assertEquals("aftkt", page.tracks.first().artistName)
        assertTrue(!page.title.isNullOrEmpty())
    }

    @Test fun spotifyEmbed() {
        val parsed = PlaylistImportParser.spotifyEmbed(fixture("spotify_embed_playlist.html"))
        assertEquals("Today’s Top Hits", parsed.name)
        assertEquals(3, parsed.tracks.size)
        assertEquals(ImportedTrack("Stop The Wedding!", "Ashe", 198.84), parsed.tracks.first())
        assertThrows(DecodingException::class.java) { PlaylistImportParser.spotifyEmbed("<html></html>") }
    }

    @Test fun deezer() {
        val (tracks, next) = PlaylistImportParser.deezerPage(
            """{"data":[{"title":"Hey Jude","duration":429,"artist":{"name":"The Beatles"}}],"next":"https://a.b/?index=1"}""",
        )
        assertEquals(listOf(ImportedTrack("Hey Jude", "The Beatles", 429.0)), tracks)
        assertEquals("https://a.b/?index=1", next)
        assertThrows(PlaylistNotFoundException::class.java) {
            PlaylistImportParser.deezerName("""{"error":{"code":800}}""")
        }
    }

    @Test fun soundCloud() {
        val (name, entries) = PlaylistImportParser.soundCloudPlaylist(
            """{"kind":"playlist","title":"Set","tracks":[{"id":1,"title":"Intro","duration":60000,
            "user":{"username":"dj"},"publisher_metadata":{"artist":"","isrc":"FRZ001"}},{"id":2}]}""",
        )
        assertEquals("Set", name)
        assertEquals(ImportedTrack("Intro", "dj", 60.0, "FRZ001"), entries[0].track)
        assertEquals("2", entries[1].id)
        assertNull(entries[1].track)
    }

    @Test fun textList() {
        val tracks = PlaylistImportParser.textList(
            "1. Daft Punk - One More Time\n• Stromae – Alors on danse\n\nJustice | D.A.N.C.E.\nBohemian Rhapsody",
        )
        assertEquals(listOf("Daft Punk", "Stromae", "Justice", ""), tracks.map { it.artist })
        assertEquals(
            listOf("One More Time", "Alors on danse", "D.A.N.C.E.", "Bohemian Rhapsody"),
            tracks.map { it.title },
        )
    }

    @Test fun csv() {
        val tracks = PlaylistImportParser.textList(
            "Track Name,Artist Name(s),Duration (ms),ISRC\n" +
                "\"Harder, Better\",Daft Punk;Justice,224000,GBDUW0000059\nOne More Time,Daft Punk,320000,\n",
        )
        assertEquals(ImportedTrack("Harder, Better", "Daft Punk, Justice", 224.0, "GBDUW0000059"), tracks[0])
        assertEquals(ImportedTrack("One More Time", "Daft Punk", 320.0), tracks[1])
    }

    @Test fun matching() {
        assertEquals("hey jude", TrackMatcher.normalize("Hey Jude - Remastered 2015"))
        assertEquals("desole", TrackMatcher.normalize("Désolé (feat. Gims)"))
        val wanted = ImportedTrack("Hey Jude (Remastered 2015)", "The Beatles", 429.0)
        val candidates = listOf(
            Track("1", "Hey Jude (Cover)", "Random Band", durationSeconds = 300),
            Track("2", "Hey Jude", "The Beatles", durationSeconds = 431),
            Track("3", "Let It Be", "The Beatles", durationSeconds = 243),
        )
        val (track, score) = TrackMatcher.best(candidates, wanted)!!
        assertEquals("2", track.id)
        assertTrue(score >= TrackMatcher.GOOD_SCORE)
        val unrelated = Track("4", "Shape of You", "Ed Sheeran", durationSeconds = 233)
        assertTrue(TrackMatcher.score(unrelated, ImportedTrack("One More Time", "Daft Punk", 320.0)) < 0.4)
    }
}
