package org.francestudent.melo

import org.francestudent.melo.data.DecodingException
import org.francestudent.melo.data.InnerTubeParser
import org.francestudent.melo.model.formatDuration
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** Same captured responses and expectations as the iOS `InnerTubeParserTests`. */
class InnerTubeParserTest {
    private fun fixture(name: String): String =
        checkNotNull(javaClass.getResource("/$name.json")) { "Missing fixture $name.json" }.readText()

    @Test fun songsSearch() {
        val page = InnerTubeParser.searchPage(fixture("search_songs"))
        assertTrue(page.tracks.size >= 15)
        assertNotNull(page.continuation)
        val first = page.tracks.first()
        assertEquals("khnokW3Mw24", first.id)
        assertTrue(first.title.startsWith("Instant Crush"))
        assertEquals("Daft Punk et Julian Casablancas", first.artistName)
        assertEquals(338, first.durationSeconds)
        assertNotNull(first.albumTitle)
        assertTrue(first.artworkUrl!!.contains("w544-h544"))
        assertTrue(page.tracks.all { it.artistName.isNotEmpty() && it.durationSeconds != null })
    }

    @Test fun videosSearch() {
        val first = InnerTubeParser.searchPage(fixture("search_videos")).tracks.first()
        assertEquals("Daft Punk", first.artistName)
        assertEquals(335, first.durationSeconds)
    }

    @Test fun mixedResultsKeepOnlyTracks() {
        val tracks = InnerTubeParser.searchPage(fixture("search_all")).tracks
        assertTrue(tracks.isNotEmpty())
        assertTrue(tracks.none { it.artistName.lowercase() == "titre" })
        assertTrue(InnerTubeParser.searchPage(fixture("search_albums")).tracks.isEmpty())
    }

    @Test fun continuationPage() {
        assertTrue(InnerTubeParser.searchPage(fixture("search_continuation")).tracks.isNotEmpty())
    }

    @Test fun unexpectedResponsesAreRejected() {
        assertThrows(DecodingException::class.java) { InnerTubeParser.searchPage("{}") }
        assertThrows(DecodingException::class.java) { InnerTubeParser.searchPage("<html>") }
    }

    @Test fun durations() {
        assertEquals(338, InnerTubeParser.parseDuration("5:38"))
        assertEquals(3725, InnerTubeParser.parseDuration("1:02:05"))
        for (text in listOf("2013", "Daft Punk", "5:3a", "12")) assertNull(InnerTubeParser.parseDuration(text))
        assertEquals("5:38", formatDuration(338))
        assertEquals("1:02:05", formatDuration(3725))
    }
}
