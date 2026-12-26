package org.francestudent.melo.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import org.francestudent.melo.data.SearchCategory
import org.francestudent.melo.graph
import org.francestudent.melo.model.Track
import java.io.IOException

data class SearchState(
    val query: String = "",
    val category: SearchCategory = SearchCategory.Songs,
    val tracks: List<Track> = emptyList(),
    val continuation: String? = null,
    val isLoading: Boolean = false,
    val hasFailed: Boolean = false,
    /** True once results (even empty ones) match the current query. */
    val isComplete: Boolean = false,
)

class SearchViewModel(application: Application) : AndroidViewModel(application) {
    private val client = application.graph.innerTube
    private val _state = MutableStateFlow(SearchState())
    val state: StateFlow<SearchState> = _state.asStateFlow()
    private var job: Job? = null

    fun setQuery(query: String) {
        _state.update { it.copy(query = query) }
        search(delayMs = 400)
    }

    fun setCategory(category: SearchCategory) {
        _state.update { it.copy(category = category, tracks = emptyList()) }
        search()
    }

    fun search(delayMs: Long = 0) {
        job?.cancel()
        val query = _state.value.query.trim()
        if (query.isEmpty()) {
            _state.update { SearchState(query = it.query, category = it.category) }
            return
        }
        _state.update { it.copy(isLoading = true, hasFailed = false, isComplete = false, continuation = null) }
        job = viewModelScope.launch {
            delay(delayMs)
            try {
                val page = client.search(query, _state.value.category)
                _state.update {
                    it.copy(
                        tracks = page.tracks, continuation = page.continuation,
                        isLoading = false, isComplete = true,
                    )
                }
            } catch (_: IOException) {
                _state.update { it.copy(tracks = emptyList(), isLoading = false, hasFailed = true) }
            }
        }
    }

    fun loadMore() {
        val current = _state.value
        val token = current.continuation ?: return
        if (current.isLoading) return
        _state.update { it.copy(isLoading = true) }
        job = viewModelScope.launch {
            try {
                val page = client.more(token)
                _state.update {
                    it.copy(
                        tracks = (it.tracks + page.tracks).distinctBy(Track::id),
                        continuation = page.continuation, isLoading = false,
                    )
                }
            } catch (_: IOException) {
                // The results already shown stay usable.
                _state.update { it.copy(continuation = null, isLoading = false) }
            }
        }
    }
}
