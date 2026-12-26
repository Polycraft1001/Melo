package org.francestudent.melo.model

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.Locale

/** A playable song or music video. [id] is the YouTube video id. */
@Entity(tableName = "tracks")
data class Track(
    @PrimaryKey
    val id: String,
    val title: String,
    val artistName: String,
    val artistId: String? = null,
    val albumTitle: String? = null,
    val albumId: String? = null,
    val durationSeconds: Int? = null,
    val artworkUrl: String? = null,
    val isExplicit: Boolean = false,
)

/** Formats a duration as `m:ss` or `h:mm:ss`. */
fun formatDuration(totalSeconds: Long): String {
    val total = totalSeconds.coerceAtLeast(0)
    val hours = total / 3600
    val minutes = total % 3600 / 60
    val seconds = total % 60
    return if (hours > 0) {
        String.format(Locale.ROOT, "%d:%02d:%02d", hours, minutes, seconds)
    } else {
        String.format(Locale.ROOT, "%d:%02d", minutes, seconds)
    }
}
