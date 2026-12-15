package com.ickma.newswall.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.platform.LocalContext
import com.ickma.newswall.data.Card
import com.ickma.newswall.data.WallStore
import com.pico.spatial.core.ecs.Entity
import com.pico.spatial.core.ecs.TransformComponent
import com.pico.spatial.core.math.EulerAngles
import com.pico.spatial.core.math.Vector3
import com.pico.spatial.ui.foundation.content.SpatialView
import com.pico.spatial.ui.platform.LengthUnit
import com.pico.spatial.ui.platform.LocalPhysicalLengthConverter

private const val TITLE = "title"
private const val EPISODE = "episode"
private const val STORY = "story"
private const val LISTEN = "listen"
private const val SOURCES = "sources"
private const val ASK = "ask"
private fun cardId(c: Card) = "card-${c.id}"

/** Holds what the SpatialView gives us, so the frame loop can add new panels after the first frame. */
private class StageLink {
    var lookup: ((String) -> Entity?)? = null
    var add: ((Entity) -> Unit)? = null
    val entities = HashMap<String, Entity>()
    val poses = HashMap<String, Pose>()
    var lastSelected: String? = null
}

/**
 * The whole app, in 3D, around the user.
 * Wall view (default): every story is a card on a ring around you, with the title and filters above
 * and the episode of the day below. Dive view: tap a card; the wall moves back, the story comes to you,
 * and the panels for sources, the podcast and the AI questions open around it.
 */
@Composable
fun WallStage(store: WallStore) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val converter = LocalPhysicalLengthConverter.current
    val cardM = remember(converter) { converter.dpToLength(CARD_W, LengthUnit.Meters) }
    val storyM = remember(converter) { converter.dpToLength(STORY_W, LengthUnit.Meters) }
    val link = remember { StageLink() }

    LaunchedEffect(Unit) { store.load(context) }
    DisposableEffect(Unit) { onDispose { store.release() } }

    // Where each panel must go now. Reads Compose state, so it always matches the current view.
    fun targets(): Map<String, Pose> {
        val cards = store.cards
        val sel = store.selected
        val out = HashMap<String, Pose>()
        val folded = Layout3D.STORY.copy(scale = 0.001f)
        if (sel == null) {
            Layout3D.wall(cards.size, cardM) { store.matches(cards[it]) }
                .forEachIndexed { i, p -> out[cardId(cards[i])] = p }
            out[TITLE] = Layout3D.TITLE
            out[EPISODE] = Layout3D.EPISODE
            listOf(STORY, LISTEN, SOURCES, ASK).forEach { out[it] = folded }
        } else {
            Layout3D.pushedBack(cards.size, cardM).forEachIndexed { i, p -> out[cardId(cards[i])] = p }
            out[cardId(sel)] = Layout3D.STORY.copy(scale = cardM / storyM)
            out[TITLE] = Layout3D.ring(0f, Layout3D.BACK_RADIUS + 0.6f, 2.55f, scale = 0.8f)
            out[EPISODE] = Layout3D.HIDDEN
            out[STORY] = Layout3D.STORY
            out[LISTEN] = Layout3D.LISTEN
            out[SOURCES] = Layout3D.SOURCES
            out[ASK] = Layout3D.ASK
        }
        return out
    }

    fun place(e: Entity, p: Pose) {
        e.components[TransformComponent::class.java]?.apply {
            setPosition(Vector3(p.x, p.y, p.z))
            setEulerAngles(EulerAngles(p.pitch, p.yaw, 0f))
            setScaleVector(Vector3(p.scale))
        }
        e.enabled = p.scale > 0.005f
    }

    // The frame loop: each panel follows its target pose, so every change of view is a smooth 3D move.
    LaunchedEffect(Unit) {
        var last = 0L
        while (true) {
            withFrameNanos { now ->
                val dt = if (last == 0L) 0f else ((now - last) / 1e9f).coerceAtMost(0.1f)
                last = now
                val t = targets()

                // Panels that exist now but are not on the stage yet (first frame, or new live cards).
                for (id in t.keys) {
                    if (id in link.entities) continue
                    val e = link.lookup?.invoke(id) ?: continue
                    link.add?.invoke(e)
                    link.entities[id] = e
                    // Intro: cards start small near the user and fly out to the ring.
                    val target = t.getValue(id)
                    link.poses[id] = if (id.startsWith("card-")) target.copy(
                        x = target.x * 0.25f, z = target.z * 0.25f, y = Layout3D.EYE_Y, scale = 0.05f,
                    ) else target
                    place(e, link.poses.getValue(id))
                }

                // A new dive: the story grows out of the card that was tapped; side panels open from the story.
                val selId = store.selected?.let(::cardId)
                if (selId != null && selId != link.lastSelected) {
                    link.poses[selId]?.let { from -> link.poses[STORY] = from.copy(scale = cardM / storyM) }
                    listOf(LISTEN, SOURCES, ASK).forEach { link.poses[it] = Layout3D.STORY.copy(scale = 0.05f) }
                }
                link.lastSelected = selId

                for ((id, e) in link.entities) {
                    val target = t[id] ?: Layout3D.HIDDEN
                    val cur = link.poses[id] ?: target
                    val next = Layout3D.follow(cur, target, dt)
                    if (next != cur) place(e, next)
                    link.poses[id] = next
                }
            }
        }
    }

    val cards = store.cards
    SpatialView(
        attachments = {
            cards.forEach { c -> AttachmentPanel(id = cardId(c)) { CardFace(c, store) } }
            AttachmentPanel(id = TITLE) { TitlePanel(store) }
            AttachmentPanel(id = EPISODE) { EpisodePanel(store) }
            AttachmentPanel(id = STORY) { StoryPanel(store) }
            AttachmentPanel(id = LISTEN) { ListenPanel(store) }
            AttachmentPanel(id = SOURCES) { SourcesPanel(store) { url -> store.open(context, url) } }
            AttachmentPanel(id = ASK) { AskPanel(store) { q -> store.ask(scope, q) } }
        },
        initial = { content, attachments ->
            link.lookup = { id -> attachments.entity(id) }
            link.add = { e -> content.addEntity(e) }
        },
        update = { content, attachments ->
            link.lookup = { id -> attachments.entity(id) }
            link.add = { e -> content.addEntity(e) }
        },
    )
}
