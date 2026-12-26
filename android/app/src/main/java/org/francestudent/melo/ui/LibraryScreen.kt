package org.francestudent.melo.ui

import android.text.format.DateUtils
import android.text.format.Formatter
import androidx.activity.compose.BackHandler
import androidx.annotation.DrawableRes
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.francestudent.melo.R
import org.francestudent.melo.data.DownloadStatus
import org.francestudent.melo.data.PlaylistSummary
import org.francestudent.melo.model.Track
import org.francestudent.melo.playback.PlayerViewModel
import java.time.Instant
import java.time.ZoneId

private const val FAVORITES = "favorites"
private const val HISTORY = "history"
private const val DOWNLOADS = "downloads"
private const val IMPORT = "import"
private const val PLAYLIST = "playlist:"

@Composable
fun LibraryScreen(
    library: LibraryViewModel,
    player: PlayerViewModel,
    playingId: String?,
    modifier: Modifier = Modifier,
) {
    // Null is the library itself; every page goes back to it.
    var page by rememberSaveable { mutableStateOf<String?>(null) }
    val back = { page = null }

    Column(modifier.fillMaxSize()) {
        when (val current = page) {
            null -> LibraryHome(library, onOpen = { page = it })
            FAVORITES -> Favorites(library, player, playingId, back)
            HISTORY -> History(library, player, playingId, back)
            DOWNLOADS -> DownloadList(library, player, playingId, back)
            IMPORT -> ImportScreen(library, back)
            else -> PlaylistPage(current.removePrefix(PLAYLIST).toLong(), library, player, playingId, back)
        }
    }
    BackHandler(enabled = page != null) {
        if (page == IMPORT) library.resetImport()
        page = null
    }
}

@Composable
private fun LibraryHome(library: LibraryViewModel, onOpen: (String) -> Unit) {
    val playlists by library.playlists.collectAsStateWithLifecycle()
    var createsPlaylist by remember { mutableStateOf(false) }
    LazyColumn(Modifier.fillMaxSize()) {
        item {
            Text(
                stringResource(R.string.library),
                style = MaterialTheme.typography.headlineMedium,
                modifier = Modifier.padding(16.dp),
            )
            Shortcut(R.drawable.ic_heart, stringResource(R.string.favorites)) { onOpen(FAVORITES) }
            Shortcut(R.drawable.ic_history, stringResource(R.string.history)) { onOpen(HISTORY) }
            Shortcut(R.drawable.ic_download, stringResource(R.string.downloads)) { onOpen(DOWNLOADS) }
            Text(
                stringResource(R.string.playlists),
                style = MaterialTheme.typography.titleLarge,
                modifier = Modifier.padding(start = 16.dp, top = 20.dp),
            )
            Row(Modifier.padding(horizontal = 16.dp, vertical = 8.dp), Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { createsPlaylist = true }, Modifier.weight(1f)) {
                    Text(stringResource(R.string.new_playlist), maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
                OutlinedButton(onClick = { onOpen(IMPORT) }, Modifier.weight(1f)) {
                    Text(stringResource(R.string.import_action))
                }
            }
        }
        items(playlists, key = { it.id }) { PlaylistRow(it) { onOpen(PLAYLIST + it.id) } }
    }
    if (createsPlaylist) {
        NameDialog(R.string.new_playlist, "", { createsPlaylist = false }) { library.createPlaylist(it) }
    }
}

@Composable
private fun Shortcut(@DrawableRes icon: Int, label: String, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(16.dp),
        Arrangement.spacedBy(16.dp),
        Alignment.CenterVertically,
    ) {
        Icon(painterResource(icon), null, tint = MaterialTheme.colorScheme.primary)
        Text(label)
    }
}

@Composable
private fun PlaylistRow(playlist: PlaylistSummary, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 6.dp),
        Arrangement.spacedBy(12.dp),
        Alignment.CenterVertically,
    ) {
        Artwork(playlist.artworkUrl, 52.dp)
        Column {
            Text(playlist.name, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(
                pluralStringResource(R.plurals.track_count, playlist.trackCount, playlist.trackCount),
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
fun PageHeader(title: String, onBack: () -> Unit, actions: @Composable RowScope.() -> Unit = {}) {
    Row(Modifier.fillMaxWidth().padding(4.dp), verticalAlignment = Alignment.CenterVertically) {
        ActionIcon(R.drawable.ic_back, R.string.back, onClick = onBack)
        Text(
            title,
            style = MaterialTheme.typography.titleLarge,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f).padding(horizontal = 8.dp),
        )
        actions()
    }
}

/** Play, shuffle and download buttons above a list. */
@Composable
private fun ListActions(tracks: List<Track>, library: LibraryViewModel, player: PlayerViewModel) {
    Row(
        Modifier.padding(horizontal = 16.dp, vertical = 4.dp),
        Arrangement.spacedBy(8.dp),
        Alignment.CenterVertically,
    ) {
        Button(onClick = { player.play(tracks, 0) }) { Text(stringResource(R.string.play)) }
        OutlinedButton(onClick = { player.shuffle(tracks) }) { Text(stringResource(R.string.shuffle)) }
        ActionIcon(R.drawable.ic_download, R.string.download_all) { library.download(tracks) }
    }
}

@Composable
private fun EmptyList() = Message { MessageText(R.string.empty_list) }

@Composable
private fun Favorites(library: LibraryViewModel, player: PlayerViewModel, playingId: String?, onBack: () -> Unit) {
    val tracks by library.favorites.collectAsStateWithLifecycle()
    PageHeader(stringResource(R.string.favorites), onBack)
    if (tracks.isEmpty()) return EmptyList()
    ListActions(tracks, library, player)
    LazyColumn {
        itemsIndexed(tracks, key = { _, track -> track.id }) { index, track ->
            TrackRow(track, track.id == playingId, onClick = { player.play(tracks, index) }) {
                TrackMenu(track, player, library)
            }
        }
    }
}

@Composable
private fun PlaylistPage(
    id: Long,
    library: LibraryViewModel,
    player: PlayerViewModel,
    playingId: String?,
    onBack: () -> Unit,
) {
    val playlists by library.playlists.collectAsStateWithLifecycle()
    val items by remember(id) { library.playlistItems(id) }.collectAsStateWithLifecycle(emptyList())
    val name = playlists.firstOrNull { it.id == id }?.name.orEmpty()
    val tracks = items.map { it.track }
    var isRenaming by remember { mutableStateOf(false) }
    var isDeleting by remember { mutableStateOf(false) }

    PageHeader(name, onBack) {
        ActionIcon(R.drawable.ic_edit, R.string.rename) { isRenaming = true }
        ActionIcon(R.drawable.ic_delete, R.string.delete) { isDeleting = true }
    }
    if (isRenaming) NameDialog(R.string.rename, name, { isRenaming = false }) { library.renamePlaylist(id, it) }
    if (isDeleting) {
        ConfirmDialog(R.string.delete_playlist, R.string.delete, { isDeleting = false }) {
            library.deletePlaylist(id)
            onBack()
        }
    }
    if (items.isEmpty()) return EmptyList()
    ListActions(tracks, library, player)
    LazyColumn {
        itemsIndexed(items, key = { _, item -> item.entryId }) { index, item ->
            TrackRow(item.track, item.track.id == playingId, onClick = { player.play(tracks, index) }) {
                val extras = listOfNotNull(
                    MenuAction(R.string.move_up) { library.moveEntry(id, item.entryId, -1) }.takeIf { index > 0 },
                    MenuAction(R.string.move_down) { library.moveEntry(id, item.entryId, 1) }
                        .takeIf { index < items.lastIndex },
                    MenuAction(R.string.remove) { library.removeEntry(item.entryId) },
                )
                TrackMenu(item.track, player, library, extras)
            }
        }
    }
}

@Composable
private fun History(library: LibraryViewModel, player: PlayerViewModel, playingId: String?, onBack: () -> Unit) {
    val entries by library.history.collectAsStateWithLifecycle()
    var isClearing by remember { mutableStateOf(false) }
    PageHeader(stringResource(R.string.history), onBack) {
        if (entries.isNotEmpty()) ActionIcon(R.drawable.ic_delete, R.string.clear) { isClearing = true }
    }
    if (isClearing) {
        ConfirmDialog(R.string.clear_history, R.string.clear, { isClearing = false }) { library.clearHistory() }
    }
    if (entries.isEmpty()) return EmptyList()
    val days = remember(entries) {
        entries.groupBy { Instant.ofEpochMilli(it.playedAt).atZone(ZoneId.systemDefault()).toLocalDate() }
    }
    LazyColumn {
        for ((day, plays) in days) {
            item(key = day.toString()) {
                Text(
                    DateUtils.getRelativeTimeSpanString(
                        plays.first().playedAt, System.currentTimeMillis(), DateUtils.DAY_IN_MILLIS,
                    ).toString(),
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.padding(start = 16.dp, top = 16.dp, bottom = 4.dp),
                )
            }
            items(plays, key = { it.entryId }) { play ->
                TrackRow(play.track, play.track.id == playingId, onClick = { player.play(listOf(play.track), 0) }) {
                    val remove = MenuAction(R.string.remove) { library.removeFromHistory(play.entryId) }
                    TrackMenu(play.track, player, library, listOf(remove))
                }
            }
        }
    }
}

@Composable
private fun DownloadList(library: LibraryViewModel, player: PlayerViewModel, playingId: String?, onBack: () -> Unit) {
    val downloads by library.downloads.collectAsStateWithLifecycle()
    val ready = downloads.filter { it.status == DownloadStatus.Done }.map { it.track }
    val size by produceState(0L, ready.size, downloads.size) { value = library.offlineSize() }
    var wifiOnly by remember { mutableStateOf(library.wifiOnly) }

    PageHeader(stringResource(R.string.downloads), onBack)
    Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(stringResource(R.string.wifi_only), Modifier.weight(1f))
        Switch(
            checked = wifiOnly,
            onCheckedChange = {
                wifiOnly = it
                library.wifiOnly = it
            },
        )
    }
    if (downloads.isEmpty()) return EmptyList()
    Text(
        stringResource(R.string.space_used, Formatter.formatShortFileSize(LocalContext.current, size)),
        style = MaterialTheme.typography.bodyMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp),
    )
    LazyColumn {
        items(downloads, key = { it.track.id }) { download ->
            val track = download.track
            val play = {
                val index = ready.indexOf(track)
                if (index >= 0) player.play(ready, index) else player.play(listOf(track), 0)
            }
            TrackRow(track, track.id == playingId, onClick = play) {
                val retry = MenuAction(R.string.retry) { library.download(listOf(track)) }
                TrackMenu(track, player, library, listOf(retry).filter { download.status == DownloadStatus.Failed })
            }
            when (download.status) {
                DownloadStatus.Pending -> LinearProgressIndicator(
                    progress = { download.progress },
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp),
                )
                DownloadStatus.Failed -> Text(
                    stringResource(R.string.download_failed),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.error,
                    modifier = Modifier.padding(horizontal = 16.dp),
                )
                DownloadStatus.Done -> Unit
            }
        }
    }
}
