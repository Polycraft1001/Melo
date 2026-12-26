package org.francestudent.melo.playback

import android.app.PendingIntent
import android.content.Intent
import androidx.annotation.OptIn
import androidx.core.net.toUri
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.ResolvingDataSource
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.hls.HlsMediaSource
import androidx.media3.exoplayer.upstream.DefaultLoadErrorHandlingPolicy
import androidx.media3.exoplayer.upstream.LoadErrorHandlingPolicy
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import org.francestudent.melo.MainActivity
import org.francestudent.melo.data.StreamUnavailableException
import org.francestudent.melo.graph

/** Owns the player: playback goes on when the app is in the background or the screen is off. */
@OptIn(UnstableApi::class)
class PlaybackService : MediaSessionService() {
    private val resolver by lazy { graph.streams }
    private val scope = MainScope()
    private var session: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
        val dataSource = ResolvingDataSource.Factory(DefaultDataSource.Factory(this)) { spec ->
            val trackId = spec.uri.takeIf { it.scheme == TRACK_SCHEME }?.lastPathSegment
            if (trackId == null) {
                spec
            } else {
                val offline = graph.offlineFiles.playlist(trackId)
                spec.withUri(offline?.toUri() ?: resolver.resolve(trackId).toUri())
            }
        }
        val mediaSources = HlsMediaSource.Factory(dataSource).setLoadErrorHandlingPolicy(NoUselessRetry())
        val player = ExoPlayer.Builder(this)
            .setMediaSourceFactory(mediaSources)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(C.USAGE_MEDIA)
                    .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
                    .build(),
                /* handleAudioFocus = */ true,
            )
            .setHandleAudioBecomingNoisy(true)
            .setWakeMode(C.WAKE_MODE_NETWORK)
            .build()
        player.setShuffleOrder(MeloShuffleOrder(emptyList()) { player.currentMediaItemIndex })
        player.addListener(PlayerEvents(player))

        val openApp = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        session = MediaSession.Builder(this, player)
            .setSessionActivity(openApp)
            .setCallback(SessionCallback())
            .build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? = session

    override fun onDestroy() {
        session?.run {
            player.release()
            release()
        }
        session = null
        scope.cancel()
        super.onDestroy()
    }

    private inner class PlayerEvents(private val player: ExoPlayer) : Player.Listener {
        private var retriedTrack: String? = null
        private var failuresInARow = 0
        private var isLogged = false

        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
            isLogged = false
            if (player.isPlaying) logPlay()
        }

/** Adds the track to the history once it is really heard, and only once per playback. */
        private fun logPlay() {
            val track = player.currentMediaItem?.toTrack() ?: return
            if (isLogged) return
            isLogged = true
            scope.launch { graph.library.recordPlay(track) }
        }

        override fun onShuffleModeEnabledChanged(shuffleModeEnabled: Boolean) {
            if (!shuffleModeEnabled) return
            player.setShuffleOrder(
                MeloShuffleOrder.startingAtCurrent(player.mediaItemCount) { player.currentMediaItemIndex },
            )
        }

        override fun onIsPlayingChanged(isPlaying: Boolean) {
            if (!isPlaying) return
            retriedTrack = null
            logPlay()
            failuresInARow = 0
        }

        override fun onPlayerError(error: PlaybackException) {
            val trackId = player.currentMediaItem?.mediaId ?: return
            resolver.invalidate(trackId)
            val unavailable = error.isStreamUnavailable()
            if (!unavailable && retriedTrack != trackId) {
                // Probably an expired URL: try once more with a new one.
                retriedTrack = trackId
                player.prepare()
            } else if (unavailable && player.hasNextMediaItem() && ++failuresInARow <= MAX_SKIPS) {
                player.seekToNextMediaItem()
                player.prepare()
            }
        }
    }

    private class SessionCallback : MediaSession.Callback {
        override fun onAddMediaItems(
            mediaSession: MediaSession,
            controller: MediaSession.ControllerInfo,
            mediaItems: List<MediaItem>,
        ): ListenableFuture<List<MediaItem>> = Futures.immediateFuture(mediaItems.map { it.withStreamUri() })
    }

    /** Asking again will not make a blocked track available. */
    private class NoUselessRetry : DefaultLoadErrorHandlingPolicy() {
        override fun getRetryDelayMsFor(loadErrorInfo: LoadErrorHandlingPolicy.LoadErrorInfo): Long =
            if (loadErrorInfo.exception.isStreamUnavailable()) C.TIME_UNSET else super.getRetryDelayMsFor(loadErrorInfo)
    }

    private companion object {
        const val MAX_SKIPS = 3

        fun Throwable.isStreamUnavailable() =
            generateSequence(this) { it.cause }.any { it is StreamUnavailableException }
    }
}
