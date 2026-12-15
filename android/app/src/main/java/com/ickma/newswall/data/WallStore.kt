package com.ickma.newswall.data

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import java.time.LocalDate
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

enum class Filter(val label: String) { All("All"), Ai("AI"), Chips("Chips") }

/**
 * The app state, shared by every 3D panel. Compose state, so each panel redraws when it changes.
 * The view is "wall" when [selected] is null, and "dive" when a story is selected.
 */
class WallStore {
    var data by mutableStateOf<WallData?>(null)
        private set
    var status by mutableStateOf("Loading the day's news…")
        private set
    var filter by mutableStateOf(Filter.All)
    var selected by mutableStateOf<Card?>(null)
        private set
    var answer by mutableStateOf<AskClient.Answer?>(null)
        private set
    var asking by mutableStateOf(false)
        private set
    var question by mutableStateOf("")
    var playing by mutableStateOf(false)
        private set
    var playerNote by mutableStateOf<String?>(null)
        private set

    private val player = EpisodePlayer { p, err -> playing = p; playerNote = err }

    val cards: List<Card> get() = data?.cards.orEmpty()

    fun matches(card: Card): Boolean = when (filter) {
        Filter.All -> true
        Filter.Ai -> !card.isChip
        Filter.Chips -> card.isChip
    }

    /** 1. The bundled cards (work offline). 2. The live feed adds newer headlines and the episode of the day. */
    suspend fun load(context: Context) {
        val base = withContext(Dispatchers.IO) {
            runCatching { CardsJson.parse(context.assets.open("cards.json").bufferedReader().use { it.readText() }) }
        }.getOrElse { status = "Could not read the bundled cards: ${it.message}"; return }
        data = base
        status = summaryLine(base, live = false)
        val merged = withContext(Dispatchers.IO) {
            runCatching { FeedClient.merge(base, FeedClient.parse(FeedClient.fetch()), LocalDate.now().toString()) }
        }
        merged.onSuccess { data = it; status = summaryLine(it, live = true) }
            .onFailure { status = summaryLine(base, live = false) + " · feed offline" }
    }

    fun dive(card: Card) {
        if (selected?.id == card.id) return
        selected = card
        answer = null
        question = ""
    }

    fun back() {
        selected = null
        answer = null
        question = ""
    }

    fun ask(scope: CoroutineScope, q: String) {
        val card = selected ?: return
        if (q.isBlank() || asking) return
        question = q
        asking = true
        answer = null
        scope.launch {
            val a = withContext(Dispatchers.IO) { AskClient.ask(card, q.trim()) }
            if (selected?.id == card.id) answer = a
            asking = false
        }
    }

    fun toggleEpisode() {
        data?.episodeOfTheDay?.audio?.let(player::toggle)
    }

    fun open(context: Context, url: String) {
        runCatching {
            context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    fun release() = player.release()

    companion object {
        fun summaryLine(d: WallData, live: Boolean): String {
            val chips = d.cards.count { it.isChip }
            val ep = d.episodeOfTheDay?.date?.let {
                if (it == LocalDate.now().toString()) "today's episode $it" else "newest episode $it"
            } ?: "no episode"
            return "${d.cards.size} stories (${d.cards.size - chips} AI, $chips chips) · $ep" + if (live) " · live feed" else ""
        }
    }
}
