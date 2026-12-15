package com.ickma.newswall.ui

import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.sin

/**
 * Pure 3D layout math for the News Wall stage. No SDK types here, so unit tests can run on the JVM.
 *
 * Space: meters, the origin is the floor under the user, +y is up, -z is straight ahead.
 * Yaw and pitch are degrees. A panel with yaw 0 faces the user from straight ahead.
 */
data class Pose(
    val x: Float,
    val y: Float,
    val z: Float,
    val yaw: Float = 0f,
    val pitch: Float = 0f,
    val scale: Float = 1f,
) {
    /** Move a fraction t of the way to [to] (0 = this, 1 = to). */
    fun lerp(to: Pose, t: Float): Pose = Pose(
        x + (to.x - x) * t,
        y + (to.y - y) * t,
        z + (to.z - z) * t,
        yaw + (to.yaw - yaw) * t,
        pitch + (to.pitch - pitch) * t,
        scale + (to.scale - scale) * t,
    )

    fun near(o: Pose, eps: Float = 0.0005f): Boolean =
        kotlin.math.abs(x - o.x) < eps && kotlin.math.abs(y - o.y) < eps && kotlin.math.abs(z - o.z) < eps &&
            kotlin.math.abs(yaw - o.yaw) < eps * 100 && kotlin.math.abs(pitch - o.pitch) < eps * 100 &&
            kotlin.math.abs(scale - o.scale) < eps
}

object Layout3D {
    /** Card rows of the wall, top to bottom (meters above the floor). */
    val ROW_Y = floatArrayOf(1.78f, 1.40f, 1.02f)
    const val RADIUS = 2.2f
    const val BACK_RADIUS = 3.4f
    const val EYE_Y = 1.42f

    /** Same rule as layout() in app.js: column 0 in front, then right, left, right, ... */
    data class Slot(val col: Int, val row: Int, val side: Int)

    fun slots(n: Int, rows: Int = ROW_Y.size): List<Slot> = List(n) { i ->
        val col = i / rows
        val side = if (col == 0) 0 else (if (col % 2 == 1) 1 else -1) * ceil(col / 2.0).toInt()
        Slot(col, i % rows, side)
    }

    /** A point on the ring at angle a (radians, 0 = straight ahead, + = to the right), facing the user. */
    fun ring(a: Float, r: Float, y: Float, scale: Float = 1f): Pose =
        Pose(sin(a) * r, y, -cos(a) * r, yaw = -(a * 180f / PI.toFloat()), scale = scale)

    /** The angle between two card columns for a card of width [cardM] meters. */
    fun step(cardM: Float, r: Float = RADIUS): Float = (cardM + 0.07f) / r

    /** Wall view: every card on the ring around the user. Cards that the filter hides go far back and shrink. */
    fun wall(n: Int, cardM: Float, visible: (Int) -> Boolean = { true }): List<Pose> {
        val st = step(cardM)
        return slots(n).mapIndexed { i, s ->
            val a = s.side * st
            if (visible(i)) ring(a, RADIUS, ROW_Y[s.row]) else ring(a, BACK_RADIUS, ROW_Y[s.row], scale = 0.7f)
        }
    }

    /** Dive view: the wall moves far back, so the chosen story has the space in front of the user. */
    fun pushedBack(n: Int, cardM: Float): List<Pose> {
        val st = step(cardM)
        return slots(n).map { s -> ring(s.side * st, BACK_RADIUS + 0.6f, ROW_Y[s.row] + 0.15f, scale = 0.8f) }
    }

    // Panels of the wall view.
    val TITLE = ring(0f, RADIUS, 2.16f)
    val EPISODE = Pose(0f, 0.70f, -1.75f, pitch = -28f)

    // Panels of the dive view, around the story in front of the user.
    val STORY = Pose(0f, EYE_Y + 0.08f, -1.25f)
    val LISTEN = ring(-0.62f, 1.35f, EYE_Y + 0.05f)
    val SOURCES = ring(0.62f, 1.35f, EYE_Y + 0.05f)
    val ASK = Pose(0f, 0.98f, -1.15f, pitch = -24f)

    /** Panels that are not in use wait here: small and under the floor, so nobody sees them. */
    val HIDDEN = Pose(0f, -3f, -2f, scale = 0.001f)

    /** One smoothing step: frame time [dtS] seconds, [speed] = how fast the pose follows its target. */
    fun follow(cur: Pose, target: Pose, dtS: Float, speed: Float = 9f): Pose {
        val t = (1f - kotlin.math.exp(-speed * dtS)).coerceIn(0f, 1f)
        val next = cur.lerp(target, t)
        return if (next.near(target)) target else next
    }
}
