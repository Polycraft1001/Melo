package org.francestudent.melo.data

import androidx.room.Dao
import androidx.room.Database
import androidx.room.Embedded
import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.RoomDatabase
import androidx.room.Transaction
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow
import org.francestudent.melo.model.Track

@Entity(tableName = "favorites")
data class Favorite(@PrimaryKey val trackId: String, val addedAt: Long)

@Entity(tableName = "playlists")
data class Playlist(@PrimaryKey(autoGenerate = true) val id: Long = 0, val name: String, val updatedAt: Long)

@Entity(
    tableName = "playlist_entries",
    foreignKeys = [
        ForeignKey(Playlist::class, ["id"], ["playlistId"], onDelete = ForeignKey.CASCADE),
    ],
    indices = [Index("playlistId")],
)
data class PlaylistEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val playlistId: Long,
    val trackId: String,
    val position: Int,
)

@Entity(tableName = "history", indices = [Index("playedAt")])
data class HistoryEntry(@PrimaryKey(autoGenerate = true) val id: Long = 0, val trackId: String, val playedAt: Long)

enum class DownloadStatus { Pending, Done, Failed }

@Entity(tableName = "downloads")
data class Download(
    @PrimaryKey val trackId: String,
    val addedAt: Long,
    val status: DownloadStatus = DownloadStatus.Pending,
    /** From 0 to 1. */
    val progress: Float = 0f,
)

data class PlaylistSummary(val id: Long, val name: String, val trackCount: Int, val artworkUrl: String?)

data class PlaylistItem(val entryId: Long, @Embedded val track: Track)

data class HistoryItem(val entryId: Long, val playedAt: Long, @Embedded val track: Track)

data class DownloadItem(val status: DownloadStatus, val progress: Float, @Embedded val track: Track)

@Dao
interface LibraryDao {
    @Upsert
    suspend fun saveTracks(tracks: List<Track>)

    // Favorites

    @Query("SELECT tracks.* FROM favorites JOIN tracks ON tracks.id = trackId ORDER BY addedAt DESC")
    fun favorites(): Flow<List<Track>>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertFavorite(favorite: Favorite)

    @Query("DELETE FROM favorites WHERE trackId = :trackId")
    suspend fun deleteFavorite(trackId: String): Int

    @Transaction
    suspend fun toggleFavorite(track: Track, now: Long = System.currentTimeMillis()) {
        if (deleteFavorite(track.id) > 0) return
        saveTracks(listOf(track))
        insertFavorite(Favorite(track.id, now))
    }

    // Playlists

    @Query(
        """
        SELECT id, name,
     (SELECT COUNT(*) FROM playlist_entries WHERE playlistId = playlists.id) AS trackCount,
     (SELECT artworkUrl FROM playlist_entries JOIN tracks ON tracks.id = trackId
  WHERE playlistId = playlists.id ORDER BY position LIMIT 1) AS artworkUrl
 FROM playlists ORDER BY updatedAt DESC, id DESC
 """,
    )
    fun playlists(): Flow<List<PlaylistSummary>>

    @Query(
        """
 SELECT playlist_entries.id AS entryId, tracks.* FROM playlist_entries
        JOIN tracks ON tracks.id = trackId WHERE playlistId = :playlistId ORDER BY position
        """,
    )
    fun playlistItems(playlistId: Long): Flow<List<PlaylistItem>>

    @Insert
    suspend fun insertPlaylist(playlist: Playlist): Long

    @Insert
    suspend fun insertEntries(entries: List<PlaylistEntry>)

    @Query("SELECT COALESCE(MAX(position), -1) + 1 FROM playlist_entries WHERE playlistId = :playlistId")
    suspend fun nextPosition(playlistId: Long): Int

    @Query("UPDATE playlists SET updatedAt = :now WHERE id = :id")
    suspend fun touchPlaylist(id: Long, now: Long)

    @Query("UPDATE playlists SET name = :name, updatedAt = :now WHERE id = :id")
    suspend fun renamePlaylist(id: Long, name: String, now: Long = System.currentTimeMillis())

    @Query("DELETE FROM playlists WHERE id = :id")
    suspend fun deletePlaylist(id: Long)

    @Query("DELETE FROM playlist_entries WHERE id = :entryId")
    suspend fun deleteEntry(entryId: Long)

    @Query("SELECT * FROM playlist_entries WHERE playlistId = :playlistId ORDER BY position")
    suspend fun entries(playlistId: Long): List<PlaylistEntry>

    @Query("UPDATE playlist_entries SET position = :position WHERE id = :entryId")
    suspend fun setPosition(entryId: Long, position: Int)

    @Transaction
    suspend fun createPlaylist(
        name: String,
        tracks: List<Track> = emptyList(),
        now: Long = System.currentTimeMillis(),
    ): Long {
        val id = insertPlaylist(Playlist(name = name, updatedAt = now))
        addToPlaylist(id, tracks, now)
        return id
    }

    @Transaction
    suspend fun addToPlaylist(playlistId: Long, tracks: List<Track>, now: Long = System.currentTimeMillis()) {
        saveTracks(tracks)
        val start = nextPosition(playlistId)
        insertEntries(
            tracks.mapIndexed { index, track ->
                PlaylistEntry(playlistId = playlistId, trackId = track.id, position = start + index)
            },
        )
        touchPlaylist(playlistId, now)
    }

    /** Swaps an entry with the one before (`step` = -1) or after it (`step` = 1). */
    @Transaction
    suspend fun moveEntry(playlistId: Long, entryId: Long, step: Int) {
        val entries = entries(playlistId)
        val index = entries.indexOfFirst { it.id == entryId }
        val moved = entries.getOrNull(index) ?: return
        val other = entries.getOrNull(index + step) ?: return
        setPosition(moved.id, other.position)
        setPosition(other.id, moved.position)
    }

    // History

    @Query(
        """
        SELECT history.id AS entryId, playedAt, tracks.* FROM history
 JOIN tracks ON tracks.id = trackId ORDER BY playedAt DESC, history.id DESC LIMIT 300
        """,
    )
    fun history(): Flow<List<HistoryItem>>

    @Query("SELECT * FROM history ORDER BY playedAt DESC, id DESC LIMIT 1")
    suspend fun lastPlayed(): HistoryEntry?

    @Insert
    suspend fun insertHistory(entry: HistoryEntry)

    @Query("DELETE FROM history WHERE id = :entryId")
    suspend fun deleteHistory(entryId: Long)

    @Query("DELETE FROM history")
    suspend fun clearHistory()

    /** The same track replayed within a minute is not logged twice, as on iOS. */
    @Transaction
    suspend fun recordPlay(track: Track, now: Long = System.currentTimeMillis()) {
        val last = lastPlayed()
        if (last?.trackId == track.id && now - last.playedAt < 60_000) return
        saveTracks(listOf(track))
        insertHistory(HistoryEntry(trackId = track.id, playedAt = now))
    }

    // Downloads

    @Query(
        """
        SELECT status, progress, tracks.* FROM downloads
        JOIN tracks ON tracks.id = trackId ORDER BY addedAt DESC
 """,
    )
    fun downloads(): Flow<List<DownloadItem>>

    @Upsert
    suspend fun saveDownloads(downloads: List<Download>)

    @Query("SELECT trackId FROM downloads WHERE status = 'Done'")
    suspend fun downloadedIds(): List<String>

    /** Returns 0 when the download was removed in the meantime. */
    @Query("UPDATE downloads SET status = :status, progress = :progress WHERE trackId = :trackId")
    suspend fun updateDownload(trackId: String, status: DownloadStatus, progress: Float): Int

    @Query("DELETE FROM downloads WHERE trackId = :trackId")
    suspend fun deleteDownload(trackId: String)
}

@Database(
    entities = [
        Track::class, Favorite::class, Playlist::class, PlaylistEntry::class, HistoryEntry::class, Download::class,
    ],
    version = 1,
)
abstract class LibraryDatabase : RoomDatabase() {
    abstract fun library(): LibraryDao
}
