package org.francestudent.melo.ui

import android.app.Application
import androidx.annotation.StringRes
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext
import org.francestudent.melo.R
import org.francestudent.melo.data.ImportMatch
import org.francestudent.melo.data.ImportReading
import org.francestudent.melo.data.ImportSource
import org.francestudent.melo.data.ImportedTrack
import org.francestudent.melo.data.PlaylistImporter
import org.francestudent.melo.data.PlaylistItem
import org.francestudent.melo.data.PlaylistNotFoundException
import org.francestudent.melo.graph
import org.francestudent.melo.model.Track
import java.io.IOException
import java.util.concurrent.atomic.AtomicInteger

sealed interface ImportState {
    data class Input(@StringRes val error: Int? = null) : ImportState
    data object Reading : ImportState
    data class Matching(val done: Int, val total: Int) : ImportState

    /** [name] is null when the source has none (text list). */
    data class Preview(val name: String?, val matches: List<ImportMatch>) : ImportState
}

/** Likes, playlists, history, downloads and playlist import. */
class LibraryViewModel(application: Application) : AndroidViewModel(application) {
    private val graph = application.graph
    private val library = graph.library
    private val importer = PlaylistImporter(graph.innerTube)
    private var importJob: Job? = null

    val favorites = library.favorites().asState()
    val playlists = library.playlists().asState()
    val history = library.history().asState()
    val downloads = library.downloads().asState()

    private val _importState = MutableStateFlow<ImportState>(ImportState.Input())
    val importState: StateFlow<ImportState> = _importState.asStateFlow()

    private fun <T> Flow<List<T>>.asState(): StateFlow<List<T>> =
        stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    fun playlistItems(id: Long): Flow<List<PlaylistItem>> = library.playlistItems(id)

    fun toggleFavorite(track: Track) = launch { library.toggleFavorite(track) }

    fun createPlaylist(name: String, tracks: List<Track> = emptyList()) = launch { library.createPlaylist(name, tracks) }

    fun addToPlaylist(id: Long, track: Track) = launch { library.addToPlaylist(id, listOf(track)) }

    fun renamePlaylist(id: Long, name: String) = launch { library.renamePlaylist(id, name) }

    fun deletePlaylist(id: Long) = launch { library.deletePlaylist(id) }

    fun removeEntry(entryId: Long) = launch { library.deleteEntry(entryId) }

    fun moveEntry(playlistId: Long, entryId: Long, step: Int) = launch { library.moveEntry(playlistId, entryId, step) }

    fun removeFromHistory(entryId: Long) = launch { library.deleteHistory(entryId) }

    fun clearHistory() = launch { library.clearHistory() }

    var wifiOnly: Boolean
        get() = graph.downloads.wifiOnly
        set(value) {
            graph.downloads.wifiOnly = value
        }

    fun download(tracks: List<Track>) = launch { graph.downloads.request(tracks) }

    fun removeDownload(trackId: String) = launch { graph.downloads.remove(trackId) }

    suspend fun offlineSize(): Long = withContext(Dispatchers.IO) { graph.offlineFiles.sizeInBytes() }

    // Import

    fun startImport(input: String) {
        val source = ImportSource.detect(input) ?: return
        importJob?.cancel()
        _importState.value = ImportState.Reading
        importJob = viewModelScope.launch {
            _importState.value = try {
                when (val reading = importer.read(source)) {
                    is ImportReading.Playable -> ImportState.Preview(
                        reading.name,
                        reading.tracks.map { ImportMatch(ImportedTrack(it.title, it.artistName), it, 1.0) },
                    )
                    is ImportReading.ToMatch -> ImportState.Preview(reading.name, matchAll(reading.tracks))
                }
            } catch (_: PlaylistNotFoundException) {
                ImportState.Input(R.string.import_not_found)
            } catch (_: IOException) {
                ImportState.Input(R.string.import_failed)
            }
        }
    }

    /** A few searches at a time; a failed one does not stop the others. */
    private suspend fun matchAll(tracks: List<ImportedTrack>): List<ImportMatch> = coroutineScope {
        val slots = Semaphore(PARALLEL_SEARCHES)
        val done = AtomicInteger()
        val failures = AtomicInteger()
        _importState.value = ImportState.Matching(0, tracks.size)
        val matches = tracks.map { wanted ->
            async {
                slots.withPermit {
                    val match = try {
                        importer.match(wanted)
                    } catch (_: IOException) {
                        failures.incrementAndGet()
                        ImportMatch(wanted, null, 0.0)
                    }
                    _importState.value = ImportState.Matching(done.incrementAndGet(), tracks.size)
                    match
                }
            }
        }.awaitAll()
        if (failures.get() == tracks.size) throw IOException("Every search failed")
        matches
    }

    fun resetImport() {
        importJob?.cancel(CancellationException("Import closed"))
        _importState.value = ImportState.Input()
    }

    private fun launch(action: suspend () -> Unit) {
        viewModelScope.launch { action() }
    }

    private companion object {
        const val PARALLEL_SEARCHES = 4
    }
}
