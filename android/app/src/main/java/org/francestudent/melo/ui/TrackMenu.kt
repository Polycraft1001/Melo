package org.francestudent.melo.ui

import androidx.annotation.StringRes
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.francestudent.melo.R
import org.francestudent.melo.model.Track
import org.francestudent.melo.playback.PlayerViewModel

class MenuAction(@StringRes val label: Int, val run: () -> Unit)

/** "…" menu of a track; [extras] are the actions of the current list. */
@Composable
fun TrackMenu(
    track: Track,
    player: PlayerViewModel,
    library: LibraryViewModel,
    extras: List<MenuAction> = emptyList(),
) {
    var isOpen by remember { mutableStateOf(false) }
    var picksPlaylist by remember { mutableStateOf(false) }
    Box {
        ActionIcon(R.drawable.ic_more, R.string.more) { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = { isOpen = false }) {
            val favorites by library.favorites.collectAsStateWithLifecycle()
            val downloads by library.downloads.collectAsStateWithLifecycle()
            val isFavorite = favorites.any { it.id == track.id }
            val isDownloaded = downloads.any { it.track.id == track.id }
            val actions = listOf(
                MenuAction(R.string.play_next) { player.playNext(track) },
                MenuAction(R.string.add_to_queue) { player.addToQueue(track) },
                MenuAction(if (isFavorite) R.string.unlike else R.string.like) { library.toggleFavorite(track) },
                MenuAction(R.string.add_to_playlist) { picksPlaylist = true },
                if (isDownloaded) {
                    MenuAction(R.string.remove_download) { library.removeDownload(track.id) }
                } else {
                    MenuAction(R.string.download) { library.download(listOf(track)) }
                },
            )
            for (action in actions + extras) {
                DropdownMenuItem(
                    text = { Text(stringResource(action.label)) },
                    onClick = {
                        isOpen = false
                        action.run()
                    },
                )
            }
        }
    }
    if (picksPlaylist) PlaylistPicker(track, library, onClose = { picksPlaylist = false })
}

@Composable
private fun PlaylistPicker(track: Track, library: LibraryViewModel, onClose: () -> Unit) {
    val playlists by library.playlists.collectAsStateWithLifecycle()
    var createsNew by remember { mutableStateOf(false) }
    if (createsNew) {
        NameDialog(R.string.new_playlist, "", onClose) { library.createPlaylist(it, listOf(track)) }
        return
    }
    AlertDialog(
        onDismissRequest = onClose,
        title = { Text(stringResource(R.string.add_to_playlist)) },
        text = {
            LazyColumn {
                items(playlists, key = { it.id }) { playlist ->
                    Text(
                        playlist.name,
                        style = MaterialTheme.typography.bodyLarge,
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable {
                                library.addToPlaylist(playlist.id, track)
                                onClose()
                            }
                            .padding(vertical = 14.dp),
                    )
                }
            }
        },
        confirmButton = {
            TextButton(onClick = { createsNew = true }) { Text(stringResource(R.string.new_playlist)) }
        },
        dismissButton = { TextButton(onClick = onClose) { Text(stringResource(R.string.cancel)) } },
    )
}

/** Asks for a playlist name. */
@Composable
fun NameDialog(@StringRes title: Int, initialName: String, onClose: () -> Unit, onSave: (String) -> Unit) {
    var name by rememberSaveable { mutableStateOf(initialName) }
    AlertDialog(
        onDismissRequest = onClose,
        title = { Text(stringResource(title)) },
        text = {
            OutlinedTextField(
                value = name,
                onValueChange = { name = it.take(100) },
                label = { Text(stringResource(R.string.playlist_name)) },
                singleLine = true,
            )
        },
        confirmButton = {
            TextButton(
                enabled = name.isNotBlank(),
                onClick = {
                    onSave(name.trim())
                    onClose()
                },
            ) { Text(stringResource(R.string.save)) }
        },
        dismissButton = { TextButton(onClick = onClose) { Text(stringResource(R.string.cancel)) } },
    )
}

@Composable
fun ConfirmDialog(@StringRes question: Int, @StringRes action: Int, onClose: () -> Unit, onConfirm: () -> Unit) {
    AlertDialog(
        onDismissRequest = onClose,
        text = { Text(stringResource(question)) },
        confirmButton = {
            TextButton(
                onClick = {
                    onClose()
                    onConfirm()
                },
            ) { Text(stringResource(action)) }
        },
        dismissButton = { TextButton(onClick = onClose) { Text(stringResource(R.string.cancel)) } },
    )
}

@Composable
fun FavoriteButton(track: Track, library: LibraryViewModel) {
    val favorites by library.favorites.collectAsStateWithLifecycle()
    val isFavorite = favorites.any { it.id == track.id }
    ActionIcon(
        if (isFavorite) R.drawable.ic_heart else R.drawable.ic_heart_outline,
        if (isFavorite) R.string.unlike else R.string.like,
    ) { library.toggleFavorite(track) }
}
