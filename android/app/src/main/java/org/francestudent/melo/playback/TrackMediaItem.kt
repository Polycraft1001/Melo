package org.francestudent.melo.playback

import android.os.Bundle
import androidx.core.net.toUri
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.MimeTypes
import org.francestudent.melo.model.Track

/** Placeholder scheme: the real URL is resolved when the track is about to load. */
const val TRACK_SCHEME = "melo"

private const val KEY_DURATION = "durationSeconds"
private const val KEY_ARTIST_ID = "artistId"
private const val KEY_ALBUM_ID = "albumId"
private const val KEY_EXPLICIT = "isExplicit"

fun Track.toMediaItem(): MediaItem = MediaItem.Builder()
    .setMediaId(id)
    .setMediaMetadata(
        MediaMetadata.Builder()
            .setTitle(title)
            .setArtist(artistName)
            .setAlbumTitle(albumTitle)
            .setArtworkUri(artworkUrl?.toUri())
            .setIsPlayable(true)
            .setIsBrowsable(false)
            .setExtras(
                Bundle().apply {
                    durationSeconds?.let { putInt(KEY_DURATION, it) }
                    putString(KEY_ARTIST_ID, artistId)
                    putString(KEY_ALBUM_ID, albumId)
                    putBoolean(KEY_EXPLICIT, isExplicit)
                },
            )
            .build(),
    )
    .build()

/** Adds what ExoPlayer needs to load the item (lost between the app and the service). */
fun MediaItem.withStreamUri(): MediaItem = buildUpon()
    .setUri("$TRACK_SCHEME://track/$mediaId")
    .setMimeType(MimeTypes.APPLICATION_M3U8)
    .build()

fun MediaItem.toTrack() = Track(
    id = mediaId,
    title = mediaMetadata.title?.toString().orEmpty(),
    artistName = mediaMetadata.artist?.toString().orEmpty(),
    artistId = mediaMetadata.extras?.getString(KEY_ARTIST_ID),
    albumId = mediaMetadata.extras?.getString(KEY_ALBUM_ID),
    isExplicit = mediaMetadata.extras?.getBoolean(KEY_EXPLICIT) ?: false,
    albumTitle = mediaMetadata.albumTitle?.toString(),
    durationSeconds = mediaMetadata.extras?.getInt(KEY_DURATION)?.takeIf { it > 0 },
    artworkUrl = mediaMetadata.artworkUri?.toString(),
)
