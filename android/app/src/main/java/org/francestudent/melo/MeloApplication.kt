package org.francestudent.melo

import android.app.Application
import android.content.Context
import androidx.room.Room
import org.francestudent.melo.data.InnerTubeClient
import org.francestudent.melo.data.LibraryDatabase
import org.francestudent.melo.data.StreamResolver
import org.francestudent.melo.offline.Downloads
import org.francestudent.melo.offline.OfflineFiles
import java.io.File

class MeloApplication : Application() {
    val graph by lazy { AppGraph(this) }
}

/** Objects shared by the screens, the playback service and the downloads. */
class AppGraph(context: Context) {
    val innerTube = InnerTubeClient()
    val streams = StreamResolver()
    val library = Room.databaseBuilder(context, LibraryDatabase::class.java, "library.db").build().library()

    // Not backed up: the audio can be downloaded again.
    val offlineFiles = OfflineFiles(File(context.noBackupFilesDir, "offline"), streams)
    val downloads = Downloads(context, library, offlineFiles)
}

val Context.graph: AppGraph get() = (applicationContext as MeloApplication).graph
