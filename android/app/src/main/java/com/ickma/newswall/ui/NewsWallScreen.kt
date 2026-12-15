package com.ickma.newswall.ui

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyHorizontalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ickma.newswall.data.AskClient
import com.ickma.newswall.data.Card
import com.ickma.newswall.data.CardsJson
import com.ickma.newswall.data.EpisodePlayer
import com.ickma.newswall.data.FeedClient
import com.ickma.newswall.data.WallData
import com.ickma.newswall.data.domainOf
import com.ickma.newswall.data.formatDuration
import com.pico.spatial.ui.design.Button
import com.pico.spatial.ui.design.ButtonDefaults
import com.pico.spatial.ui.design.Text
import com.pico.spatial.ui.design.TextField
import com.pico.spatial.ui.foundation.hover.spatialHoverEffect
import java.time.LocalDate
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

private val Ink = Color(0xFFE8EDF5)
private val Muted = Color(0xFF93A1B8)
private val CardBg = Color(0xFF182233)
private val PanelBg = Color(0xF0141B27)
private val Line = Color(0xFF2A3850)
private val AiBlue = Color(0xFF6CB6FF)
private val ChipOrange = Color(0xFFFFB86B)
private val Accent = Color(0xFF7EE0B5)

private enum class Filter(val label: String) { All("All"), Ai("AI"), Chips("Chips") }

@Composable
fun NewsWallScreen(modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var data by remember { mutableStateOf<WallData?>(null) }
    var status by remember { mutableStateOf("Loading the day's news…") }
    var filter by remember { mutableStateOf(Filter.All) }
    var selected by remember { mutableStateOf<Card?>(null) }
    var answer by remember { mutableStateOf<AskClient.Answer?>(null) }
    var asking by remember { mutableStateOf(false) }
    var question by remember { mutableStateOf("") }
    var playing by remember { mutableStateOf(false) }
    var playerNote by remember { mutableStateOf<String?>(null) }
    val player = remember { EpisodePlayer { p, err -> playing = p; playerNote = err } }
    DisposableEffect(Unit) { onDispose { player.release() } }

    // 1. Bundled cards (works offline). 2. The live feed adds newer headlines and today's episode.
    LaunchedEffect(Unit) {
        val base = withContext(Dispatchers.IO) {
            runCatching { CardsJson.parse(context.assets.open("cards.json").bufferedReader().use { it.readText() }) }
        }.getOrElse { status = "Could not read the bundled cards: ${it.message}"; return@LaunchedEffect }
        data = base
        status = summaryLine(base, live = false)
        val merged = withContext(Dispatchers.IO) {
            runCatching { FeedClient.merge(base, FeedClient.parse(FeedClient.fetch()), LocalDate.now().toString()) }
        }
        merged.onSuccess { data = it; status = summaryLine(it, live = true) }
            .onFailure { status = summaryLine(base, live = false) + " · feed offline" }
    }

    fun askNow(q: String) {
        val card = selected ?: return
        if (q.isBlank() || asking) return
        asking = true
        answer = null
        scope.launch {
            val a = withContext(Dispatchers.IO) { AskClient.ask(card, q.trim()) }
            if (selected?.id == card.id) answer = a
            asking = false
        }
    }

    fun open(url: String) {
        runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
    }

    val cards = data?.cards.orEmpty().filter {
        when (filter) { Filter.All -> true; Filter.Ai -> !it.isChip; Filter.Chips -> it.isChip }
    }

    Column(modifier.fillMaxSize().padding(28.dp)) {
        // Top bar: title, filters, episode of the day.
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("News Wall", fontSize = 30.sp, fontWeight = FontWeight.Bold, color = Ink)
                Text(status, fontSize = 15.sp, color = Muted, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Filter.values().forEach { f ->
                Pill(f.label, on = f == filter) { filter = f }
                Spacer(Modifier.width(8.dp))
            }
            Spacer(Modifier.width(16.dp))
            val ep = data?.episodeOfTheDay
            Button(
                onClick = { ep?.audio?.let(player::toggle) },
                colors = ButtonDefaults.buttonColors(containerColor = if (playing) Accent else CardBg, contentColor = if (playing) Color(0xFF062015) else Ink),
            ) {
                Text(
                    when {
                        ep?.audio == null -> "No episode"
                        playing -> "❚❚ Pause episode"
                        else -> "▶ Play episode ${ep.date} (${formatDuration(ep.durationS)})"
                    },
                    fontSize = 16.sp,
                )
            }
        }
        playerNote?.let { Text(it, fontSize = 13.sp, color = ChipOrange) }
        Spacer(Modifier.height(18.dp))

        Row(Modifier.fillMaxSize()) {
            // The wall: 3 rows of cards, newest first. Scroll sideways to see older days.
            LazyHorizontalGrid(
                rows = GridCells.Fixed(3),
                modifier = Modifier.weight(1f).fillMaxHeight(),
                horizontalArrangement = Arrangement.spacedBy(16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                items(cards, key = { it.id }) { card ->
                    NewsCard(card, isSelected = card.id == selected?.id) {
                        selected = card; answer = null; question = ""
                    }
                }
            }
            selected?.let { card ->
                Spacer(Modifier.width(20.dp))
                DetailPanel(
                    card = card,
                    answer = answer,
                    asking = asking,
                    question = question,
                    onQuestion = { question = it },
                    onAsk = ::askNow,
                    onOpen = ::open,
                    onClose = { selected = null; answer = null },
                )
            }
        }
    }
}

private fun summaryLine(d: WallData, live: Boolean): String {
    val chips = d.cards.count { it.isChip }
    val ep = d.episodeOfTheDay?.date?.let { if (it == LocalDate.now().toString()) "today's episode $it" else "newest episode $it" } ?: "no episode"
    return "${d.cards.size} cards (${d.cards.size - chips} AI, $chips chips) · $ep" + if (live) " · live feed" else ""
}

@Composable
private fun Pill(label: String, on: Boolean, onClick: () -> Unit) {
    Box(
        Modifier.clip(RoundedCornerShape(20.dp))
            .border(1.dp, if (on) Accent else Line, RoundedCornerShape(20.dp))
            .background(CardBg)
            .spatialHoverEffect()
            .clickable(onClick = onClick)
            .padding(horizontal = 18.dp, vertical = 9.dp)
    ) { Text(label, fontSize = 16.sp, color = if (on) Accent else Ink) }
}

@Composable
private fun NewsCard(card: Card, isSelected: Boolean, onClick: () -> Unit) {
    val shape = RoundedCornerShape(18.dp)
    Column(
        Modifier.width(300.dp).fillMaxHeight()
            .clip(shape)
            .background(CardBg)
            .border(if (isSelected) 3.dp else 1.dp, if (isSelected) Accent else Line, shape)
            .spatialHoverEffect()
            .clickable(onClick = onClick)
            .padding(18.dp)
    ) {
        Text(card.tag.uppercase(), fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = if (card.isChip) ChipOrange else AiBlue, maxLines = 1)
        Spacer(Modifier.height(8.dp))
        Text(card.headline, fontSize = 17.sp, fontWeight = FontWeight.SemiBold, color = Ink, maxLines = 4, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
        Text(card.date, fontSize = 12.sp, color = Muted)
    }
}

@Composable
private fun DetailPanel(
    card: Card,
    answer: AskClient.Answer?,
    asking: Boolean,
    question: String,
    onQuestion: (String) -> Unit,
    onAsk: (String) -> Unit,
    onOpen: (String) -> Unit,
    onClose: () -> Unit,
) {
    Column(
        Modifier.width(460.dp).fillMaxHeight()
            .clip(RoundedCornerShape(22.dp))
            .background(PanelBg)
            .border(1.dp, Line, RoundedCornerShape(22.dp))
            .verticalScroll(rememberScrollState())
            .padding(22.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text("${card.tag.uppercase()} · ${card.date}", fontSize = 13.sp, color = Muted, modifier = Modifier.weight(1f))
            Box(Modifier.size(40.dp).clip(RoundedCornerShape(20.dp)).spatialHoverEffect().clickable(onClick = onClose), contentAlignment = Alignment.Center) {
                Text("✕", fontSize = 20.sp, color = Muted)
            }
        }
        Spacer(Modifier.height(6.dp))
        Text(card.headline, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = Ink)
        Spacer(Modifier.height(12.dp))
        Text(card.summary.ifBlank { "The summary is on the DailyChat episode page." }, fontSize = 17.sp, color = Color(0xFFCFD7E4))
        Spacer(Modifier.height(14.dp))
        if (card.sources.isEmpty()) {
            Text("Source links are on the DailyChat episode page.", fontSize = 14.sp, color = Muted)
        } else {
            Text("Sources", fontSize = 14.sp, color = Muted)
            card.sources.forEach { url -> LinkPill("${domainOf(url)} ↗") { onOpen(url) } }
        }
        if (card.episode.isNotBlank()) LinkPill("Hear it on DailyChat ↗") { onOpen(card.episode) }

        Spacer(Modifier.height(18.dp))
        Text("Ask AI about this card", fontSize = 16.sp, fontWeight = FontWeight.SemiBold, color = Ink)
        Spacer(Modifier.height(8.dp))
        AskClient.PRESETS.forEach { q ->
            Pill(q, on = false) { onQuestion(q); onAsk(q) }
            Spacer(Modifier.height(6.dp))
        }
        Spacer(Modifier.height(6.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            TextField(
                value = question,
                onValueChange = { onQuestion(it.take(300)) },
                modifier = Modifier.weight(1f),
                placeholder = { Text("Type a follow-up question", fontSize = 15.sp) },
            )
            Spacer(Modifier.width(8.dp))
            Button(onClick = { onAsk(question) }) { Text(if (asking) "…" else "Ask", fontSize = 16.sp) }
        }
        Spacer(Modifier.height(12.dp))
        when {
            asking -> Text("Thinking…", fontSize = 15.sp, color = Muted)
            answer != null -> Text(answer.text, fontSize = 16.sp, color = if (answer.offline) ChipOrange else Ink)
        }
    }
}

@Composable
private fun LinkPill(label: String, onClick: () -> Unit) {
    Box(
        Modifier.padding(top = 6.dp).clip(RoundedCornerShape(16.dp))
            .border(1.dp, Line, RoundedCornerShape(16.dp))
            .spatialHoverEffect()
            .clickable(onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 7.dp)
    ) { Text(label, fontSize = 15.sp, color = AiBlue) }
}
