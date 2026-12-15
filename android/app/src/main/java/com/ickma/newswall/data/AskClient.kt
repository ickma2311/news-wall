package com.ickma.newswall.data

import com.ickma.newswall.BuildConfig
import java.net.HttpURLConnection
import java.net.URL
import org.json.JSONArray
import org.json.JSONObject

/**
 * Sends a follow-up question about one card to the News Wall AI service (server/ask_server.py).
 * The API key stays on that server. When the service is not reachable, the answer is the card's own text
 * with the label "[Offline mode, no AI]", so nobody takes it for an AI answer.
 */
object AskClient {
    val PRESETS = listOf("Why does this matter?", "Explain it in simple words", "What should I watch for next?")

    data class Answer(val text: String, val offline: Boolean)

    fun ask(card: Card, question: String, url: String = BuildConfig.ASK_URL): Answer {
        return try {
            val body = JSONObject()
                .put("question", question.take(300))
                .put("card", JSONObject()
                    .put("id", card.id).put("date", card.date).put("headline", card.headline)
                    .put("summary", card.summary).put("sources", JSONArray(card.sources)))
            val conn = URL(url).openConnection() as HttpURLConnection
            conn.requestMethod = "POST"
            conn.connectTimeout = 5_000
            conn.readTimeout = 60_000
            conn.doOutput = true
            conn.setRequestProperty("Content-Type", "application/json")
            conn.outputStream.use { it.write(body.toString().toByteArray()) }
            val ok = conn.responseCode in 200..299
            val text = (if (ok) conn.inputStream else conn.errorStream)?.bufferedReader()?.use { it.readText() }.orEmpty()
            conn.disconnect()
            val json = runCatching { JSONObject(text) }.getOrNull()
            val answer = json?.optString("answer").orEmpty()
            if (ok && answer.isNotBlank()) Answer(answer, json?.optString("model") == "offline")
            else Answer(json?.optString("error")?.ifBlank { null } ?: "The AI service answered HTTP ${conn.responseCode}.", true)
        } catch (e: Exception) {
            Answer(offline(card), true)
        }
    }

    fun offline(card: Card): String {
        val src = card.sources.joinToString(", ") { domainOf(it) }.ifEmpty { "the DailyChat episode page" }
        val summary = card.summary.ifBlank { card.headline }
        return "[Offline mode, no AI] The card says: $summary For more, read $src."
    }
}
