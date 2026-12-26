package org.francestudent.melo.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material3.Button
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.francestudent.melo.R
import org.francestudent.melo.data.ImportMatch

/** Paste, search, check, then save: nothing is added to the library before the last step. */
@Composable
fun ImportScreen(library: LibraryViewModel, onBack: () -> Unit) {
    val state by library.importState.collectAsStateWithLifecycle()
    var input by rememberSaveable { mutableStateOf("") }
    val close = {
        library.resetImport()
        onBack()
    }

    PageHeader(stringResource(R.string.import_playlist), close)
    when (val current = state) {
        is ImportState.Input -> Column(Modifier.padding(16.dp), Arrangement.spacedBy(12.dp)) {
            Text(stringResource(R.string.import_help), color = MaterialTheme.colorScheme.onSurfaceVariant)
            OutlinedTextField(
                value = input,
                onValueChange = { input = it },
                label = { Text(stringResource(R.string.import_hint)) },
                minLines = 3,
                maxLines = 8,
                modifier = Modifier.fillMaxWidth(),
            )
            current.error?.let { Text(stringResource(it), color = MaterialTheme.colorScheme.error) }
            Button(onClick = { library.startImport(input) }, enabled = input.isNotBlank()) {
                Text(stringResource(R.string.import_action))
            }
        }
        ImportState.Reading -> Message {
            CircularProgressIndicator()
            MessageText(R.string.import_reading)
        }
        is ImportState.Matching -> Message {
            Text(stringResource(R.string.import_matching, current.done, current.total))
            LinearProgressIndicator(
                progress = { current.done.toFloat() / current.total },
                modifier = Modifier.fillMaxWidth().padding(top = 12.dp),
            )
        }
        is ImportState.Preview -> Preview(current, library, close)
    }
}

@Composable
private fun Preview(state: ImportState.Preview, library: LibraryViewModel, onDone: () -> Unit) {
    val defaultName = state.name ?: stringResource(R.string.imported_playlist)
    var name by rememberSaveable { mutableStateOf(defaultName) }
    var excluded by remember { mutableStateOf(emptySet<Int>()) }
    val selected = state.matches.filterIndexed { index, _ -> index !in excluded }.mapNotNull { it.track }

    Column(Modifier.padding(horizontal = 16.dp), Arrangement.spacedBy(8.dp)) {
        OutlinedTextField(
            value = name,
            onValueChange = { name = it.take(100) },
            label = { Text(stringResource(R.string.playlist_name)) },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
        )
        Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween, Alignment.CenterVertically) {
            Text(
                stringResource(R.string.import_found, state.matches.count { it.track != null }, state.matches.size),
                Modifier.weight(1f),
            )
            Button(
                enabled = selected.isNotEmpty() && name.isNotBlank(),
                onClick = {
                    library.createPlaylist(name.trim(), selected)
                    onDone()
                },
            ) { Text(stringResource(R.string.save)) }
        }
    }
    LazyColumn {
        itemsIndexed(state.matches) { index, match ->
            MatchRow(match, isSelected = index !in excluded) {
                excluded = if (index in excluded) excluded - index else excluded + index
            }
        }
    }
}

@Composable
private fun MatchRow(match: ImportMatch, isSelected: Boolean, onToggle: () -> Unit) {
    val track = match.track
    if (track != null) {
        TrackRow(track, isCurrent = false, onClick = onToggle) {
            if (match.isUnsure) {
                Text(
                    stringResource(R.string.import_unsure),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.error,
                )
            }
            Checkbox(checked = isSelected, onCheckedChange = { onToggle() })
        }
    } else {
        Row(Modifier.fillMaxWidth().padding(16.dp), Arrangement.spacedBy(12.dp)) {
            Text(match.wanted.searchQuery, Modifier.weight(1f), maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(stringResource(R.string.import_missing), color = MaterialTheme.colorScheme.error)
        }
    }
}
