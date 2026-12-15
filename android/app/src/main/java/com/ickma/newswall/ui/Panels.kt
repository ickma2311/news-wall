package com.ickma.newswall.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ickma.newswall.data.AskClient
import com.ickma.newswall.data.Card
import com.ickma.newswall.data.Filter
import com.ickma.newswall.data.WallStore
import com.ickma.newswall.data.domainOf
import com.ickma.newswall.data.formatDuration
import com.pico.spatial.ui.design.Button
import com.pico.spatial.ui.design.Text
import com.pico.spatial.ui.design.TextField
import com.pico.spatial.ui.foundation.hover.spatialHoverEffect

internal val Ink = Color(0xFFE8EDF5)
internal val Muted = Color(0xFF93A1B8)
internal val CardBg = Color(0xF2182233)
internal val PanelBg = Color(0xF0111824)
internal val Line = Color(0xFF2A3850)
internal val AiBlue = Color(0xFF6CB6FF)
internal val ChipOrange = Color(0xFFFFB86B)
internal val Accent = Color(0xFF7EE0B5)

// Panel sizes in dp. The stage turns dp into meters (about 1 mm for 1 dp at the default scale).
internal val CARD_W = 300.dp
internal val CARD_H = 190.dp
internal val STORY_W = 900.dp

private fun kindColor(card: Card) = if (card.isChip) ChipOrange else AiBlue

@Composable
private fun Panel(width: Dp, modifier: Modifier = Modifier, border: Color = Line, content: @Composable () -> Unit) {
    val shape = RoundedCornerShape(24.dp)
    Column(
        modifier.width(width).clip(shape).background(PanelBg).border(1.dp, border, shape).padding(22.dp)
    ) { content() }
}

@Composable
internal fun Pill(label: String, on: Boolean = false, color: Color = Ink, onClick: () -> Unit) {
    val shape = RoundedCornerShape(22.dp)
    Box(
        Modifier.clip(shape)
            .border(1.dp, if (on) Accent else Line, shape)
            .background(if (on) Color(0x337EE0B5) else CardBg)
            .spatialHoverEffect()
            .clickable(onClick = onClick)
            .padding(horizontal = 18.dp, vertical = 10.dp)
    ) { Text(label, fontSize = 17.sp, color = if (on) Accent else color) }
}

/** One story on the wall: kind, headline, date. Tap it to dive in. */
@Composable
fun CardFace(card: Card, store: WallStore) {
    val chosen = store.selected?.id == card.id
    val alpha = when {
        chosen -> 0f // The big story panel is in front of the user now.
        store.selected != null -> 0.35f
        !store.matches(card) -> 0.25f
        else -> 1f
    }
    val shape = RoundedCornerShape(20.dp)
    Column(
        Modifier.size(CARD_W, CARD_H)
            .alpha(alpha)
            .clip(shape)
            .background(CardBg)
            .border(2.dp, kindColor(card).copy(alpha = 0.55f), shape)
            .spatialHoverEffect()
            .clickable { store.dive(card) }
            .padding(18.dp)
    ) {
        Text(card.tag.uppercase(), fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = kindColor(card), maxLines = 1)
        Spacer(Modifier.height(8.dp))
        Text(
            card.headline, fontSize = 19.sp, fontWeight = FontWeight.SemiBold, color = Ink, maxLines = 4,
            overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f),
        )
        Text(card.date, fontSize = 13.sp, color = Muted)
    }
}

/** Above the wall: the name, the count and the filters. */
@Composable
fun TitlePanel(store: WallStore) {
    Panel(760.dp) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("News Wall", fontSize = 30.sp, fontWeight = FontWeight.Bold, color = Ink)
                Text(store.status, fontSize = 15.sp, color = Muted, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Filter.values().forEach { f ->
                Spacer(Modifier.width(8.dp))
                Pill(f.label, on = f == store.filter) { store.filter = f }
            }
        }
    }
}

/** Below the wall: the DailyChat episode of the day. */
@Composable
fun EpisodePanel(store: WallStore) {
    Panel(560.dp, border = if (store.playing) Accent else Line) {
        EpisodeRow(store)
    }
}

@Composable
private fun EpisodeRow(store: WallStore) {
    val ep = store.data?.episodeOfTheDay
    Row(verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text("DailyChat episode", fontSize = 14.sp, color = Muted)
            Text(
                ep?.let { "${it.date} · ${formatDuration(it.durationS)}" } ?: "No episode",
                fontSize = 20.sp, fontWeight = FontWeight.SemiBold, color = Ink,
            )
            store.playerNote?.let { Text(it, fontSize = 13.sp, color = ChipOrange) }
        }
        Button(onClick = { store.toggleEpisode() }, enabled = ep?.audio != null) {
            Text(if (store.playing) "❚❚ Pause" else "▶ Play", fontSize = 18.sp)
        }
    }
}

/** The story you dived into: big headline and the short summary. */
@Composable
fun StoryPanel(store: WallStore) {
    val card = store.selected ?: store.cards.firstOrNull() ?: return
    Panel(STORY_W, border = kindColor(card)) {
        Text("${card.tag.uppercase()} · ${card.date}", fontSize = 16.sp, color = kindColor(card))
        Spacer(Modifier.height(10.dp))
        Text(card.headline, fontSize = 36.sp, lineHeight = 44.sp, fontWeight = FontWeight.Bold, color = Ink)
        Spacer(Modifier.height(16.dp))
        Text(
            card.summary.ifBlank { "The summary is on the DailyChat episode page." },
            fontSize = 22.sp, lineHeight = 31.sp, color = Color(0xFFCFD7E4),
        )
    }
}

/** Left of the story: go back, and play the episode. */
@Composable
fun ListenPanel(store: WallStore) {
    Panel(380.dp) {
        Pill("← Back to the wall") { store.back() }
        Spacer(Modifier.height(18.dp))
        EpisodeRow(store)
    }
}

/** Right of the story: the source links (they open in the browser). */
@Composable
fun SourcesPanel(store: WallStore, onOpen: (String) -> Unit) {
    val card = store.selected ?: store.cards.firstOrNull() ?: return
    Panel(400.dp) {
        Text("SOURCES", fontSize = 15.sp, fontWeight = FontWeight.SemiBold, color = Muted)
        Spacer(Modifier.height(6.dp))
        if (card.sources.isEmpty()) {
            Text("Source links are on the DailyChat episode page.", fontSize = 16.sp, color = Muted)
        }
        card.sources.take(5).forEach { url ->
            Spacer(Modifier.height(8.dp))
            Pill("${domainOf(url)} ↗", color = AiBlue) { onOpen(url) }
        }
        if (card.episode.isNotBlank()) {
            Spacer(Modifier.height(14.dp))
            Pill("Hear it on DailyChat ↗", color = Accent) { onOpen(card.episode) }
        }
    }
}

/** Below the story: ask the AI a follow-up question. The answer shows here. */
@Composable
fun AskPanel(store: WallStore, onAsk: (String) -> Unit) {
    Panel(STORY_W) {
        Text("Ask AI about this story", fontSize = 18.sp, fontWeight = FontWeight.SemiBold, color = Ink)
        Spacer(Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            AskClient.PRESETS.forEach { q -> Pill(q, on = store.question == q) { onAsk(q) } }
        }
        Spacer(Modifier.height(10.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            TextField(
                value = store.question,
                onValueChange = { store.question = it.take(300) },
                modifier = Modifier.weight(1f),
                placeholder = { Text("Type your own question", fontSize = 16.sp) },
            )
            Spacer(Modifier.width(10.dp))
            Button(onClick = { onAsk(store.question) }) { Text(if (store.asking) "…" else "Ask", fontSize = 18.sp) }
        }
        Spacer(Modifier.height(12.dp))
        val a = store.answer
        Box(Modifier.fillMaxWidth()) {
            when {
                store.asking -> Text("Thinking…", fontSize = 18.sp, color = Muted)
                a != null -> Text(a.text, fontSize = 19.sp, lineHeight = 27.sp, color = if (a.offline) ChipOrange else Ink)
                else -> Text("Pick a question, or type one.", fontSize = 16.sp, color = Muted)
            }
        }
    }
}
