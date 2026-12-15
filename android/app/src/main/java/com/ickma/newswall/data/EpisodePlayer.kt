package com.ickma.newswall.data

import android.media.AudioAttributes
import android.media.MediaPlayer

/** Plays the DailyChat episode of the day from its public MP3 link. */
class EpisodePlayer(private val onState: (playing: Boolean, error: String?) -> Unit) {
    private var player: MediaPlayer? = null
    private var url: String? = null
    private var prepared = false

    val isPlaying: Boolean get() = player?.isPlaying == true

    fun toggle(audioUrl: String) {
        val p = player
        if (p != null && url == audioUrl) {
            if (!prepared) return
            if (p.isPlaying) p.pause() else p.start()
            onState(p.isPlaying, null)
            return
        }
        release()
        url = audioUrl
        prepared = false
        player = MediaPlayer().apply {
            setAudioAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
            )
            setOnPreparedListener { prepared = true; it.start(); onState(true, null) }
            setOnCompletionListener { onState(false, null) }
            setOnErrorListener { _, what, _ -> onState(false, "The episode did not play (error $what)."); true }
            try {
                setDataSource(audioUrl)
                prepareAsync()
                onState(false, "Loading the episode…")
            } catch (e: Exception) {
                onState(false, "The episode did not play: ${e.message}")
            }
        }
    }

    fun release() {
        player?.release()
        player = null
        prepared = false
    }
}
