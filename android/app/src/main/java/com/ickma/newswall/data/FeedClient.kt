package com.ickma.newswall.data

import android.util.Xml
import java.net.HttpURLConnection
import java.net.URL
import org.xmlpull.v1.XmlPullParser

/**
 * Reads the public DailyChat feed on the headset. It adds headline cards for episodes that are newer than the
 * bundled data, and picks the episode of the day. Headlines and links only.
 */
object FeedClient {
    const val FEED_URL = "https://dailychat.net/feeds/en.xml"
    private val DATE = Regex("(\\d{4}-\\d{2}-\\d{2})")
    private val CHAPTER = Regex("^\\d{1,2}:\\d{2}(:\\d{2})?\\s")
    private val LI = Regex("<li>(.*?)</li>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))
    private val TAG = Regex("<[^>]+>")

    data class FeedEpisode(val episode: Episode, val headlines: List<String>)

    fun fetch(): String {
        val conn = URL(FEED_URL).openConnection() as HttpURLConnection
        conn.connectTimeout = 10_000
        conn.readTimeout = 15_000
        conn.setRequestProperty("User-Agent", "NewsWall/0.1 (PICO)")
        return conn.inputStream.bufferedReader().use { it.readText() }.also { conn.disconnect() }
    }

    fun parse(xml: String): List<FeedEpisode> {
        val p = Xml.newPullParser()
        p.setFeature(XmlPullParser.FEATURE_PROCESS_NAMESPACES, false)
        p.setInput(xml.reader())
        val out = mutableListOf<FeedEpisode>()
        var inItem = false
        var tag = ""
        val f = HashMap<String, String>()
        while (p.next() != XmlPullParser.END_DOCUMENT) {
            when (p.eventType) {
                XmlPullParser.START_TAG -> {
                    tag = p.name
                    if (tag == "item") { inItem = true; f.clear() }
                    if (inItem && tag == "enclosure") f["audio"] = p.getAttributeValue(null, "url") ?: ""
                }
                XmlPullParser.TEXT -> if (inItem && tag.isNotEmpty()) f[tag] = (f[tag] ?: "") + p.text
                XmlPullParser.END_TAG -> {
                    if (p.name == "item") { inItem = false; toEpisode(f)?.let(out::add) }
                    tag = ""
                }
            }
        }
        return out.sortedByDescending { it.episode.date }
    }

    private fun toEpisode(f: Map<String, String>): FeedEpisode? {
        val link = f["link"].orEmpty().trim()
        val date = DATE.find(link)?.value ?: DATE.find(f["guid"].orEmpty())?.value ?: return null
        val title = f["title"].orEmpty().trim().removePrefix(date).trim().removePrefix("·").trim()
        // The XML parser already turns &lt;li&gt; into <li>. A feed that escapes twice needs one more pass.
        val raw = f["description"].orEmpty()
        val desc = if (raw.contains("&lt;li", ignoreCase = true)) android.text.Html.fromHtml(raw, 0).toString() else raw
        val headlines = LI.findAll(desc).map { TAG.replace(it.groupValues[1], "").trim() }
            .filter { it.isNotEmpty() && !CHAPTER.containsMatchIn(it) }.toList()
        val dur = f["itunes:duration"].orEmpty().trim().split(":").mapNotNull { it.toIntOrNull() }
            .fold(0) { acc, x -> acc * 60 + x }
        return FeedEpisode(
            Episode(date, title, link.ifEmpty { "https://dailychat.net/$date" }, f["audio"]?.ifBlank { null }, dur),
            headlines,
        )
    }

    /** Add headline cards for newer episodes and choose the episode of the day (today's, or the newest). */
    fun merge(base: WallData, feed: List<FeedEpisode>, today: String): WallData {
        if (feed.isEmpty()) return base
        val newest = base.cards.maxOfOrNull { it.date } ?: ""
        val extra = feed.filter { it.episode.date > newest }.flatMap { fe ->
            fe.headlines.mapIndexed { i, h ->
                Card("${fe.episode.date}-f${i + 1}", fe.episode.date, "News", kindOf(h), h, "", emptyList(), fe.episode.page)
            }
        }
        val ep = (feed.firstOrNull { it.episode.date == today } ?: feed.first()).episode
        return base.copy(cards = extra + base.cards, episodeOfTheDay = ep)
    }
}
