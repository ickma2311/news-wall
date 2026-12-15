package com.ickma.newswall.ui

import kotlin.math.abs
import kotlin.math.hypot
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class Layout3DTest {
    @Test
    fun slotsGoFrontThenRightThenLeft() {
        val s = Layout3D.slots(9)
        assertEquals(listOf(0, 0, 0, 1, 1, 1, -1, -1, -1), s.map { it.side })
        assertEquals(listOf(0, 1, 2, 0, 1, 2, 0, 1, 2), s.map { it.row })
    }

    @Test
    fun wallCardsAreOnTheRingAndFaceTheUser() {
        val poses = Layout3D.wall(21, cardM = 0.3f)
        assertEquals(21, poses.size)
        poses.forEach { p ->
            assertEquals(Layout3D.RADIUS, hypot(p.x, p.z), 1e-4f)
            assertTrue("in front of the user", p.z < 0f || abs(p.yaw) > 90f)
        }
        // Card 0 is straight ahead; a card on the right turns left to face the user.
        assertEquals(0f, poses[0].x, 1e-6f)
        assertTrue(poses[3].x > 0f && poses[3].yaw < 0f)
        assertTrue(poses[6].x < 0f && poses[6].yaw > 0f)
    }

    @Test
    fun filteredCardsGoBack() {
        val poses = Layout3D.wall(6, cardM = 0.3f) { it % 2 == 0 }
        assertEquals(Layout3D.RADIUS, hypot(poses[0].x, poses[0].z), 1e-4f)
        assertEquals(Layout3D.BACK_RADIUS, hypot(poses[1].x, poses[1].z), 1e-4f)
        assertTrue(poses[1].scale < 1f)
    }

    @Test
    fun followReachesTheTarget() {
        var p = Pose(0f, 0f, 0f, scale = 0.05f)
        val target = Layout3D.STORY
        repeat(240) { p = Layout3D.follow(p, target, 1f / 60f) }
        assertEquals(target, p)
    }
}
