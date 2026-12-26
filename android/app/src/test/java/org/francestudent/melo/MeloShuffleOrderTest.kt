package org.francestudent.melo

import androidx.media3.common.C
import androidx.media3.exoplayer.source.ShuffleOrder
import org.francestudent.melo.playback.MeloShuffleOrder
import org.junit.Assert.assertEquals
import org.junit.Test

class MeloShuffleOrderTest {
    private fun ShuffleOrder.toList() =
        generateSequence(firstIndex.takeIf { it != C.INDEX_UNSET }) { index ->
            getNextIndex(index).takeIf { it != C.INDEX_UNSET }
        }.toList()

    @Test fun currentTrackComesFirst() {
        val order = MeloShuffleOrder.startingAtCurrent(10) { 4 }.toList()
        assertEquals(4, order.first())
        assertEquals((0 until 10).toList(), order.sorted())
    }

    @Test fun playNextFollowsTheCurrentTrack() {
        // Playing 1; the new track takes index 2 and pushes the old 2 to 3.
        val order = MeloShuffleOrder(listOf(1, 0, 2)) { 1 }.cloneAndInsert(2, 1)
        assertEquals(listOf(1, 2, 0, 3), order.toList())
    }

    @Test fun addedTracksGoLast() {
        assertEquals(listOf(1, 0, 2, 3), MeloShuffleOrder(listOf(1, 0, 2)) { 1 }.cloneAndInsert(3, 1).toList())
    }

    @Test fun removalKeepsTheOrder() {
        assertEquals(listOf(2, 0, 1), MeloShuffleOrder(listOf(3, 0, 1, 2)) { 3 }.cloneAndRemove(1, 2).toList())
    }

    @Test fun walksBackwards() {
        val order = MeloShuffleOrder(listOf(2, 0, 1)) { 2 }
        assertEquals(2, order.getPreviousIndex(0))
        assertEquals(C.INDEX_UNSET, order.getPreviousIndex(2))
        assertEquals(C.INDEX_UNSET, order.getNextIndex(1))
    }
}
