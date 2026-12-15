package com.ickma.newswall.data

import org.json.JSONArray
import org.json.JSONObject

/** Reads data/cards.json (the same file the web page uses). */
object CardsJson {
    fun parse(text: String): WallData {
        val root = JSONObject(text)
        val cards = root.getJSONArray("cards").objects().map { c ->
            Card(
                id = c.getString("id"),
                date = c.optString("date"),
                topic = c.optString("topic"),
                kind = c.optString("kind", "ai"),
                headline = c.getString("headline"),
                summary = c.optString("summary"),
                sources = c.optJSONArray("sources")?.strings() ?: emptyList(),
                episode = c.optString("episode"),
            )
        }
        val ep = root.optJSONObject("episode_of_the_day")?.let {
            Episode(
                date = it.optString("date"),
                title = it.optString("title"),
                page = it.optString("page"),
                audio = it.optString("audio").ifBlank { null },
                durationS = it.optInt("duration_s"),
            )
        }
        return WallData(cards, ep, root.optString("note"))
    }

    private fun JSONArray.objects(): List<JSONObject> = (0 until length()).map { getJSONObject(it) }

    private fun JSONArray.strings(): List<String> = (0 until length()).map { getString(it) }
}
