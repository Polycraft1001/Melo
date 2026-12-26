package org.francestudent.melo.ui

import androidx.compose.animation.core.withInfiniteAnimationFrameMillis
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.media3.common.Player
import coil3.compose.AsyncImage
import kotlinx.coroutines.delay
import org.francestudent.melo.R
import org.francestudent.melo.model.formatDuration
import org.francestudent.melo.playback.PlayerState
import org.francestudent.melo.playback.PlayerViewModel

private data class Progress(val positionMs: Long = 0, val durationMs: Long = 0) {
    val fraction get() = if (durationMs > 0) (positionMs.toFloat() / durationMs).coerceIn(0f, 1f) else 0f
}

@Composable
private fun rememberProgress(player: PlayerViewModel, trackId: String?): State<Progress> =
    produceState(Progress(), trackId) {
        while (true) {
            value = Progress(player.positionMs, player.durationMs)
            delay(500)
        }
    }

@Composable
fun MiniPlayer(state: PlayerState, player: PlayerViewModel, onOpen: () -> Unit, modifier: Modifier = Modifier) {
    val track = state.track ?: return
    val progress by rememberProgress(player, track.id)
    Surface(
        color = MaterialTheme.colorScheme.surfaceContainer,
        shape = MaterialTheme.shapes.medium,
        shadowElevation = 6.dp,
        modifier = modifier.fillMaxWidth().padding(8.dp),
    ) {
        Column(Modifier.clickable(onClick = onOpen)) {
            Row(Modifier.padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                Artwork(track.artworkUrl, 44.dp)
                Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
                    Text(track.title, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(
                        if (state.hasFailed) stringResource(R.string.playback_failed) else track.artistName,
                        style = MaterialTheme.typography.bodyMedium,
                        color = if (state.hasFailed) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
                IconButton(onClick = player::togglePlay) { PlayIcon(state) }
                ActionIcon(R.drawable.ic_next, R.string.next, enabled = state.hasNext, onClick = player::next)
            }
            LinearProgressIndicator(progress = { progress.fraction }, modifier = Modifier.fillMaxWidth().height(2.dp))
        }
    }
}

@Composable
private fun PlayIcon(state: PlayerState, modifier: Modifier = Modifier) {
    if (state.isPlaying && state.isLoading) {
        CircularProgressIndicator(Modifier.size(24.dp), color = LocalContentColor.current, strokeWidth = 2.dp)
    } else {
        Icon(
            painterResource(if (state.isPlaying) R.drawable.ic_pause else R.drawable.ic_play),
            stringResource(if (state.isPlaying) R.string.pause else R.string.play),
            modifier,
        )
    }
}

@Composable
fun FullPlayer(state: PlayerState, player: PlayerViewModel, library: LibraryViewModel, onClose: () -> Unit) {
    val track = state.track ?: return
    var showsQueue by rememberSaveable { mutableStateOf(false) }

    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(
            Modifier.safeDrawingPadding().padding(horizontal = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween) {
                ActionIcon(R.drawable.ic_down, R.string.close, onClick = onClose)
                FavoriteButton(track, library)
                IconButton(onClick = { showsQueue = !showsQueue }) {
                    Icon(painterResource(R.drawable.ic_queue), stringResource(R.string.queue), tint = activeTint(showsQueue))
                }
            }
            Box(Modifier.weight(1f).fillMaxWidth(), Alignment.Center) {
                if (showsQueue) {
                    Queue(state, player)
                } else {
                    Record(track.artworkUrl, isSpinning = state.isPlaying && !state.isLoading)
                }
            }
            Text(
                track.title,
                style = MaterialTheme.typography.headlineSmall,
                textAlign = TextAlign.Center,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.padding(top = 12.dp),
            )
            Text(
                track.artistName,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            if (state.hasFailed) {
                Text(stringResource(R.string.playback_failed), color = MaterialTheme.colorScheme.error)
            }
            SeekBar(player, track.id)
            Controls(state, player)
            Spacer(Modifier.height(16.dp))
        }
    }
}

@Composable
private fun activeTint(isActive: Boolean) =
    if (isActive) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant

@Composable
private fun Queue(state: PlayerState, player: PlayerViewModel) {
    LazyColumn(Modifier.fillMaxSize()) {
        item {
            Text(
                stringResource(R.string.queue),
                style = MaterialTheme.typography.titleLarge,
                modifier = Modifier.padding(16.dp),
            )
        }
        items(state.upcoming) { entry ->
            TrackRow(entry.track, isCurrent = false, onClick = { player.jumpTo(entry.index) }) {
                ActionIcon(R.drawable.ic_close, R.string.remove) { player.remove(entry.index) }
            }
        }
    }
}

/** Spinning record with the artwork as its label. */
@Composable
private fun Record(artworkUrl: String?, isSpinning: Boolean) {
    var angle by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(isSpinning) {
        if (!isSpinning) return@LaunchedEffect
        var last = withInfiniteAnimationFrameMillis { it }
        while (true) {
            withInfiniteAnimationFrameMillis { now ->
                // 33⅓ rpm is 0.2° per millisecond; slowed down to stay easy on the eyes.
                angle = (angle + (now - last) * 0.05f) % 360f
                last = now
            }
        }
    }
    Box(
        Modifier.padding(16.dp).aspectRatio(1f).graphicsLayer { rotationZ = angle },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.fillMaxSize()) {
            val radius = size.minDimension / 2
            drawCircle(Color(0xFF14100E), radius)
            for (groove in 0..14) {
                drawCircle(
                    Color.White.copy(alpha = if (groove % 5 == 0) 0.14f else 0.06f),
                    radius * (0.52f + groove * 0.032f),
                    style = Stroke(1.dp.toPx()),
                )
            }
        }
        AsyncImage(
            model = artworkUrl,
            contentDescription = null,
            contentScale = ContentScale.Crop,
            modifier = Modifier
                .fillMaxSize(0.46f)
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.primaryContainer),
        )
        Box(Modifier.size(12.dp).background(MaterialTheme.colorScheme.background, CircleShape))
    }
}

@Composable
private fun SeekBar(player: PlayerViewModel, trackId: String) {
    val progress by rememberProgress(player, trackId)
    var dragged by remember(trackId) { mutableStateOf<Float?>(null) }
    val label = stringResource(R.string.position)
    val fraction = dragged ?: progress.fraction

    Slider(
        value = fraction,
        onValueChange = { dragged = it },
        onValueChangeFinished = {
            dragged?.let { player.seekTo((it * progress.durationMs).toLong()) }
            dragged = null
        },
        enabled = progress.durationMs > 0,
        modifier = Modifier.fillMaxWidth().padding(top = 8.dp).semantics { contentDescription = label },
    )
    Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween) {
        val style = MaterialTheme.typography.bodySmall
        Text(formatDuration((fraction * progress.durationMs).toLong() / 1000), style = style)
        Text(formatDuration(progress.durationMs / 1000), style = style)
    }
}

@Composable
private fun Controls(state: PlayerState, player: PlayerViewModel) {
    Row(Modifier.fillMaxWidth(), Arrangement.SpaceEvenly, Alignment.CenterVertically) {
        IconButton(onClick = player::toggleShuffle) {
            Icon(painterResource(R.drawable.ic_shuffle), stringResource(R.string.shuffle), tint = activeTint(state.isShuffled))
        }
        IconButton(onClick = player::previous, modifier = Modifier.size(56.dp)) {
            Icon(painterResource(R.drawable.ic_previous), stringResource(R.string.previous), Modifier.size(36.dp))
        }
        FilledIconButton(onClick = player::togglePlay, modifier = Modifier.size(72.dp)) {
            PlayIcon(state, Modifier.size(40.dp))
        }
        IconButton(onClick = player::next, enabled = state.hasNext, modifier = Modifier.size(56.dp)) {
            Icon(painterResource(R.drawable.ic_next), stringResource(R.string.next), Modifier.size(36.dp))
        }
        IconButton(onClick = player::cycleRepeat) {
            val icon = if (state.repeatMode == Player.REPEAT_MODE_ONE) R.drawable.ic_repeat_one else R.drawable.ic_repeat
            Icon(
                painterResource(icon), stringResource(R.string.repeat),
                tint = activeTint(state.repeatMode != Player.REPEAT_MODE_OFF),
            )
        }
    }
}
