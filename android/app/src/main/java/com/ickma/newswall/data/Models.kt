package com.ickma.newswall.data

/** One news story on the wall. Only a headline, a short summary and links: never article text or images. */
data class Card(
    val id: String,
    val date: String,
    val topic: String,
    val kind: String, // "ai" or "chip"
    val headline: String,
    val summary: String,
    val sources: List<String>,
    val episode: String,
) {
    val isChip: Boolean get() = kind == "chip"

    /** "AI · Safety", or just "Chips" when the topic repeats the kind. */
    val tag: String
        get() {
            val k = if (isChip) "Chips" else "AI"
            return if (topic.isBlank() || topic.equals(k, ignoreCase = true)) k else "$k · $topic"
        }
}

data class Episode(
    val date: String,
    val title: String,
    val page: String,
    val audio: String?,
    val durationS: Int,
)

data class WallData(val cards: List<Card>, val episodeOfTheDay: Episode?, val note: String = "")

private val CHIP_WORDS = Regex(
    "\\b(chips?|gpus?|tpus?|npus?|silicon|semiconductor\\w*|foundry|fab|wafer|nvidia|amd|intel|tsmc|arm|" +
        "qualcomm|maia|trainium|inferentia|rubin|blackwell|panther lake|hbm|racks?|data ?cent(er|re)s?|vllm)\\b",
    RegexOption.IGNORE_CASE,
)

/** Same rule as tools/build_cards.py. */
fun kindOf(text: String): String = if (CHIP_WORDS.containsMatchIn(text)) "chip" else "ai"

fun domainOf(url: String): String =
    runCatching { java.net.URI(url).host?.removePrefix("www.") }.getOrNull() ?: url

fun formatDuration(s: Int): String = "%d:%02d".format(s / 60, s % 60)
