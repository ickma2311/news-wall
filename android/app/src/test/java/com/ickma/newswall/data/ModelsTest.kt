package com.ickma.newswall.data

import org.junit.Assert.assertEquals
import org.junit.Test

class ModelsTest {
    @Test fun chipWordsMakeChipCards() {
        assertEquals("chip", kindOf("Microsoft unveils Maia 300 inference chip"))
        assertEquals("chip", kindOf("Nvidia contributes Vera Rubin rack designs"))
        assertEquals("ai", kindOf("Google opens SynthID Detector to everyone"))
    }

    @Test fun tagDropsRepeatedKind() {
        val c = Card("1", "2026-10-12", "Chips", "chip", "h", "", emptyList(), "")
        assertEquals("Chips", c.tag)
        assertEquals("AI · Safety", c.copy(kind = "ai", topic = "Safety").tag)
    }

    @Test fun durationIsMinutesAndSeconds() {
        assertEquals("4:25", formatDuration(265))
    }

    @Test fun domainDropsWww() {
        assertEquals("anthropic.com", domainOf("https://www.anthropic.com/research/x"))
    }
}
