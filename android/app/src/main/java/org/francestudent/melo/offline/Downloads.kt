package org.francestudent.melo.offline

import android.content.Context
import androidx.core.content.edit
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withContext
import org.francestudent.melo.data.Download
import org.francestudent.melo.data.DownloadStatus
import org.francestudent.melo.data.LibraryDao
import org.francestudent.melo.data.StreamUnavailableException
import org.francestudent.melo.graph
import org.francestudent.melo.model.Track
import java.io.IOException
import java.util.concurrent.TimeUnit

/** Requests and removes downloads. WorkManager runs them, even when the app is closed. */
class Downloads(context: Context, private val library: LibraryDao, private val files: OfflineFiles) {
    private val work by lazy { WorkManager.getInstance(context) }
    private val preferences = context.getSharedPreferences("downloads", Context.MODE_PRIVATE)

    /** Applies to the downloads requested afterwards. */
    var wifiOnly: Boolean
        get() = preferences.getBoolean("wifiOnly", false)
        set(value) = preferences.edit { putBoolean("wifiOnly", value) }

    suspend fun request(tracks: List<Track>) {
        val done = library.downloadedIds().toSet()
        val missing = tracks.distinctBy { it.id }.filter { it.id !in done }
        val now = System.currentTimeMillis()
        library.saveTracks(missing)
        library.saveDownloads(missing.map { Download(it.id, now) })
        val network = if (wifiOnly) NetworkType.UNMETERED else NetworkType.CONNECTED
        for (track in missing) {
            val request = OneTimeWorkRequestBuilder<DownloadWorker>()
                .setInputData(workDataOf(DownloadWorker.TRACK_ID to track.id))
                .setConstraints(Constraints.Builder().setRequiredNetworkType(network).build())
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 15, TimeUnit.SECONDS)
                .build()
            work.enqueueUniqueWork(workName(track.id), ExistingWorkPolicy.REPLACE, request)
        }
    }

    suspend fun remove(trackId: String) {
        work.cancelUniqueWork(workName(trackId))
        library.deleteDownload(trackId)
        withContext(Dispatchers.IO) { files.delete(trackId) }
    }

    private fun workName(trackId: String) = "download-$trackId"
}

class DownloadWorker(context: Context, parameters: WorkerParameters) : CoroutineWorker(context, parameters) {

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        val trackId = inputData.getString(TRACK_ID) ?: return@withContext Result.failure()
        val library = applicationContext.graph.library
        val files = applicationContext.graph.offlineFiles
        try {
            files.download(trackId) { progress ->
                ensureActive()
                runBlocking { library.updateDownload(trackId, DownloadStatus.Pending, progress) }
            }
            // Removed by the user while it was finishing.
            if (library.updateDownload(trackId, DownloadStatus.Done, 1f) == 0) files.delete(trackId)
            Result.success()
        } catch (error: IOException) {
            if (error !is StreamUnavailableException && runAttemptCount < MAX_RETRIES) {
                Result.retry()
            } else {
                library.updateDownload(trackId, DownloadStatus.Failed, 0f)
                Result.failure()
            }
        }
    }

    companion object {
        const val TRACK_ID = "trackId"
        private const val MAX_RETRIES = 4
    }
}
