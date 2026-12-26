package org.francestudent.melo

import android.app.Application
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.francestudent.melo.data.Download
import org.francestudent.melo.data.DownloadStatus
import org.francestudent.melo.data.LibraryDatabase
import org.francestudent.melo.model.Track
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class LibraryDaoTest {
    private val database = Room.inMemoryDatabaseBuilder(
        ApplicationProvider.getApplicationContext(), LibraryDatabase::class.java,
    ).build()
    private val library = database.library()
    private val a = Track("a", "A", "Artist", durationSeconds = 60)
    private val b = Track("b", "B", "Artist")
    private val c = Track("c", "C", "Artist")

    @After fun close() = database.close()

    @Test fun favoritesToggleAndShowTheLatestFirst() = runBlocking {
        library.toggleFavorite(a, now = 1)
        library.toggleFavorite(b, now = 2)
        assertEquals(listOf(b, a), library.favorites().first())
        library.toggleFavorite(b)
        assertEquals(listOf(a), library.favorites().first())
    }

    @Test fun playlistsKeepOrderAndDuplicates() = runBlocking {
        val id = library.createPlaylist("Mix", listOf(a, b))
        library.addToPlaylist(id, listOf(a, c))
        suspend fun items() = library.playlistItems(id).first()
        assertEquals(listOf(a, b, a, c), items().map { it.track })
        assertEquals(4, library.playlists().first().single().trackCount)

        library.moveEntry(id, items()[3].entryId, -1)
        assertEquals(listOf(a, b, c, a), items().map { it.track })
        library.moveEntry(id, items()[0].entryId, -1)
        assertEquals(listOf(a, b, c, a), items().map { it.track })

        // Moving still works across the gap left by a removed track.
        library.deleteEntry(items()[1].entryId)
        library.moveEntry(id, items()[0].entryId, 1)
        assertEquals(listOf(c, a, a), items().map { it.track })

        library.deletePlaylist(id)
        assertTrue(library.entries(id).isEmpty())
    }

    @Test fun historySkipsImmediateReplays() = runBlocking {
        library.recordPlay(a, now = 0)
        library.recordPlay(a, now = 30_000)
        library.recordPlay(b, now = 40_000)
        library.recordPlay(a, now = 50_000)
        assertEquals(listOf(a, b, a), library.history().first().map { it.track })
        library.clearHistory()
        assertTrue(library.history().first().isEmpty())
    }

    @Test fun removedDownloadsAreNotUpdated() = runBlocking {
        library.saveTracks(listOf(a))
        library.saveDownloads(listOf(Download("a", 1)))
        assertEquals(1, library.updateDownload("a", DownloadStatus.Done, 1f))
        assertEquals(listOf("a"), library.downloadedIds())
        library.deleteDownload("a")
        assertEquals(0, library.updateDownload("a", DownloadStatus.Done, 1f))
    }
}
