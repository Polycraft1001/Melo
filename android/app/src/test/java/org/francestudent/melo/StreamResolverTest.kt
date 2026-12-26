package org.francestudent.melo

import org.francestudent.melo.data.DecodingException
import org.francestudent.melo.data.StreamResolver
import org.francestudent.melo.data.StreamUnavailableException
import org.francestudent.melo.data.StreamUnavailableException.Reason
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class StreamResolverTest {
    private val base = "https://manifest.googlevideo.com/x/index.m3u8"
    private val master = """
 #EXTM3U
        #EXT-X-MEDIA:URI="https://rr4.googlevideo.com/itag/233/index.m3u8",TYPE=AUDIO,GROUP-ID="233",NAME="Default"
 #EXT-X-MEDIA:URI="https://rr4.googlevideo.com/itag/234/index.m3u8",TYPE=AUDIO,GROUP-ID="234",NAME="Default"
        #EXT-X-STREAM-INF:BANDWIDTH=216001,CODECS="avc1.4D400D,mp4a.40.5",AUDIO="233",CLOSED-CAPTIONS=NONE
        https://rr4.googlevideo.com/itag/229/index.m3u8
        #EXT-X-STREAM-INF:BANDWIDTH=300468,CODECS="avc1.4D400D,mp4a.40.2",AUDIO="234",CLOSED-CAPTIONS=NONE
        https://rr4.googlevideo.com/itag/230/index.m3u8
    """.trimIndent()

    @Test fun parsesUrlAndExpiry() {
        val response = StreamResolver.parsePlayerResponse(
            """{"playabilityStatus":{"status":"OK"},"streamingData":{"expiresInSeconds":"21540","hlsManifestUrl":"$base"}}""",
        )
        assertEquals(base, response.hlsManifestUrl)
        assertEquals(21540L, response.expiresInSeconds)
    }

    @Test fun mapsPlayabilityErrors() {
        fun reason(status: String, reason: String) = assertThrows(StreamUnavailableException::class.java) {
            StreamResolver.parsePlayerResponse("""{"playabilityStatus":{"status":"$status","reason":"$reason"}}""")
        }.reason
        assertEquals(Reason.ExtractionFailed, reason("LOGIN_REQUIRED", "Sign in to confirm you're not a bot"))
        assertEquals(Reason.AgeRestricted, reason("LOGIN_REQUIRED", "Sign in to confirm your age"))
        assertEquals(Reason.RegionBlocked, reason("UNPLAYABLE", ""))
        assertEquals(Reason.Unavailable, reason("ERROR", "Video unavailable"))
        assertEquals(Reason.NoCompatibleFormat, reason("OK", ""))
        assertThrows(DecodingException::class.java) { StreamResolver.parsePlayerResponse("<html>") }
    }

    @Test fun picksAudioPlaylist() {
        assertTrue(StreamResolver.bestAudioPlaylist(master, base)!!.contains("/itag/234/"))
        val withoutLc = master.replace("mp4a.40.2", "mp4a.40.5")
        assertTrue(StreamResolver.bestAudioPlaylist(withoutLc, base)!!.contains("/itag/233/"))
        assertNull(StreamResolver.bestAudioPlaylist("#EXTM3U\n", base))
    }

    @Test fun attributes() {
        val line = """#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="234",NAME="Default""""
        assertEquals("AUDIO", StreamResolver.attribute("TYPE", line))
        assertEquals("234", StreamResolver.attribute("GROUP-ID", line))
        assertNull(StreamResolver.attribute("ID", line))
    }

    @Test fun visitorData() {
        assertEquals("Cgt4", StreamResolver.parseVisitorData("""{"responseContext":{"visitorData":"Cgt4"}}"""))
        assertNull(StreamResolver.parseVisitorData("{}"))
    }
}
