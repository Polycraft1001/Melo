package org.francestudent.melo

import org.francestudent.melo.offline.OfflineFiles
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import java.io.IOException

class OfflineFilesTest {
    private val base = "https://a.b/list/index.m3u8"

    @Test fun playlistPointsToLocalFiles() {
        val (local, segments) = OfflineFiles.localPlaylist(
            "#EXTM3U\n#EXTINF:5.0,\nhttps://c.d/one\n#EXTINF:4.0,\ntwo\n#EXT-X-ENDLIST\n", base,
        )
        assertEquals("#EXTM3U\n#EXTINF:5.0,\n0.aac\n#EXTINF:4.0,\n1.aac\n#EXT-X-ENDLIST\n", local)
        assertEquals(listOf("https://c.d/one", "https://a.b/list/two"), segments)
    }

    @Test fun incompleteOrEncryptedPlaylistsAreRefused() {
        for (text in listOf("#EXTM3U\n0.ts\n", "#EXTM3U\n#EXT-X-KEY:METHOD=AES-128\n0.ts\n#EXT-X-ENDLIST\n")) {
            assertThrows(IOException::class.java) { OfflineFiles.localPlaylist(text, base) }
        }
    }
}
