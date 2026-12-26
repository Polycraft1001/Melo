package org.francestudent.melo.playback

import android.app.Application
import android.content.ComponentName
import androidx.core.content.ContextCompat
import androidx.lifecycle.AndroidViewModel
import androidx.media3.common.C
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import org.francestudent.melo.model.Track

/** [index] is the position in the player's list, which differs from the play order when shuffled. */
data class QueueEntry(val index: Int, val track: Track)

data class PlayerState(
    val track: Track? = null,
    /** True as soon as playback is wanted, even while loading. */
    val isPlaying: Boolean = false,
    val isLoading: Boolean = false,
    val hasFailed: Boolean = false,
    val hasNext: Boolean = false,
    val isShuffled: Boolean = false,
    val repeatMode: Int = Player.REPEAT_MODE_OFF,
    val upcoming: List<QueueEntry> = emptyList(),
)

/** Remote control of [PlaybackService] for the UI. */
class PlayerViewModel(application: Application) : AndroidViewModel(application) {
    private val _state = MutableStateFlow(PlayerState())
    val state: StateFlow<PlayerState> = _state.asStateFlow()

    private val connection = MediaController.Builder(
        application, SessionToken(application, ComponentName(application, PlaybackService::class.java)),
    ).buildAsync()
    private var controller: MediaController? = null

    init {
        connection.addListener({
            // Fails only if the service could not start: the UI then stays idle.
            val ready = runCatching { connection.get() }.getOrNull() ?: return@addListener
            controller = ready
            ready.addListener(object : Player.Listener {
                override fun onEvents(player: Player, events: Player.Events) = refresh(player)
            })
            refresh(ready)
        }, ContextCompat.getMainExecutor(application))
    }

    val positionMs: Long get() = controller?.currentPosition ?: 0

    val durationMs: Long
        get() = controller?.duration?.takeIf { it != C.TIME_UNSET }
            ?: ((_state.value.track?.durationSeconds ?: 0) * 1000L)

    /** Replaces the queue with [tracks] and starts at [index]. */
    fun play(tracks: List<Track>, index: Int) = control {
        shuffleModeEnabled = false
        setMediaItems(tracks.map { it.toMediaItem() }, index, 0)
        prepare()
        play()
    }

    /** Plays [tracks] in random order. */
    fun shuffle(tracks: List<Track>) {
        if (tracks.isEmpty()) return
        play(tracks, tracks.indices.random())
        control { shuffleModeEnabled = true }
    }

    fun playNext(track: Track) = enqueue(track) { currentMediaItemIndex + 1 }

    fun addToQueue(track: Track) = enqueue(track) { mediaItemCount }

    private fun enqueue(track: Track, position: MediaController.() -> Int) {
        if (_state.value.track == null) return play(listOf(track), 0)
        control { addMediaItem(position(), track.toMediaItem()) }
    }

    fun togglePlay() = control {
        when {
            playbackState == Player.STATE_IDLE -> { prepare(); play() }
            playbackState == Player.STATE_ENDED -> { seekToDefaultPosition(); play() }
            playWhenReady -> pause()
            else -> play()
        }
    }

    fun next() = control { seekToNextMediaItem(); prepare() }

    /** Restarts the track, or goes back when it has just started. */
    fun previous() = control { seekToPrevious(); prepare() }

    fun seekTo(positionMs: Long) = control { seekTo(positionMs) }

    fun jumpTo(index: Int) = control { seekToDefaultPosition(index); prepare(); play() }

    fun remove(index: Int) = control { removeMediaItem(index) }

    fun toggleShuffle() = control { shuffleModeEnabled = !shuffleModeEnabled }

    fun cycleRepeat() = control {
        repeatMode = when (repeatMode) {
            Player.REPEAT_MODE_OFF -> Player.REPEAT_MODE_ALL
            Player.REPEAT_MODE_ALL -> Player.REPEAT_MODE_ONE
            else -> Player.REPEAT_MODE_OFF
        }
    }

    private inline fun control(action: MediaController.() -> Unit) {
        controller?.action()
    }

    private fun refresh(player: Player) {
        _state.value = PlayerState(
            track = player.currentMediaItem?.toTrack(),
            isPlaying = player.playWhenReady &&
                player.playbackState != Player.STATE_ENDED && player.playbackState != Player.STATE_IDLE,
            isLoading = player.playbackState == Player.STATE_BUFFERING,
            hasFailed = player.playerError != null,
            hasNext = player.hasNextMediaItem(),
            isShuffled = player.shuffleModeEnabled,
            repeatMode = player.repeatMode,
            upcoming = upcoming(player),
        )
    }

    private fun upcoming(player: Player): List<QueueEntry> {
        val timeline = player.currentTimeline
        if (timeline.isEmpty) return emptyList()
        return generateSequence(player.currentMediaItemIndex) { index ->
            timeline.getNextWindowIndex(index, Player.REPEAT_MODE_OFF, player.shuffleModeEnabled)
                .takeIf { it != C.INDEX_UNSET }
        }.drop(1).take(MAX_UPCOMING).map { QueueEntry(it, player.getMediaItemAt(it).toTrack()) }.toList()
    }

    override fun onCleared() {
        MediaController.releaseFuture(connection)
    }

    private companion object {
/** Rows shown in the queue: long playlists would slow every refresh down. */
        const val MAX_UPCOMING = 200
    }
}
