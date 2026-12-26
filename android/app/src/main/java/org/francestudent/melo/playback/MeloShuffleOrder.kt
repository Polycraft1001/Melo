package org.francestudent.melo.playback

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.source.ShuffleOrder

/**
 * Shuffle that keeps the queue predictable, which ExoPlayer's default one does not:
 * the current track comes first, "play next" really plays next, and added tracks go last.
 */
@OptIn(UnstableApi::class)
class MeloShuffleOrder(
    private val order: List<Int>,
    private val currentIndex: () -> Int,
) : ShuffleOrder {
/** Rank of each index in [order]: keeps long queues fast. */
    private val ranks = IntArray(order.size).also { ranks -> order.forEachIndexed { rank, index -> ranks[index] = rank } }


    override fun getLength() = order.size
    override fun getFirstIndex() = order.firstOrNull() ?: C.INDEX_UNSET
    override fun getLastIndex() = order.lastOrNull() ?: C.INDEX_UNSET
    override fun getNextIndex(index: Int) = order.getOrNull(ranks[index] + 1) ?: C.INDEX_UNSET
    override fun getPreviousIndex(index: Int) = order.getOrNull(ranks[index] - 1) ?: C.INDEX_UNSET

    override fun cloneAndInsert(insertionIndex: Int, insertionCount: Int): ShuffleOrder {
        val current = currentIndex()
        val shifted = order.map { if (it >= insertionIndex) it + insertionCount else it }
        val added = List(insertionCount) { insertionIndex + it }
        val playsNext = insertionIndex == current + 1 && current in ranks.indices
        val position = if (playsNext) ranks[current] + 1 else shifted.size
        return MeloShuffleOrder(shifted.take(position) + added + shifted.drop(position), currentIndex)
    }

    override fun cloneAndRemove(indexFrom: Int, indexToExclusive: Int): ShuffleOrder {
        val count = indexToExclusive - indexFrom
        val kept = order
            .filter { it !in indexFrom until indexToExclusive }
            .map { if (it >= indexToExclusive) it - count else it }
        return MeloShuffleOrder(kept, currentIndex)
    }

    override fun cloneAndClear(): ShuffleOrder = MeloShuffleOrder(emptyList(), currentIndex)

    companion object {
        /** Random order of [length] tracks, starting with the current one. */
        fun startingAtCurrent(length: Int, currentIndex: () -> Int): MeloShuffleOrder {
            val current = currentIndex()
            val rest = (0 until length).filter { it != current }.shuffled()
            val first = if (current in 0 until length) listOf(current) else emptyList()
            return MeloShuffleOrder(first + rest, currentIndex)
        }
    }
}
