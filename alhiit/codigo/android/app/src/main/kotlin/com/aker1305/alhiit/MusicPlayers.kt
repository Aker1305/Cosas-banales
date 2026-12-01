package com.aker1305.alhiit

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.KeyEvent

/** Finds music apps and asks one of them to start playing. */
object MusicPlayers {
    private const val SPOTIFY = "com.spotify.music"

    /** Delay before checking whether the chosen app really started. */
    private const val CHECK_DELAY_MS = 1500L

    /**
     * Installed apps that can be started from the launcher and either accept
     * media buttons or declare themselves as music apps.
     * Each entry: {"package": ..., "label": ...}, sorted by label.
     */
    @Suppress("DEPRECATION")
    fun list(context: Context): List<Map<String, String>> {
        val pm = context.packageManager
        val packages = linkedSetOf<String>()

        pm.queryBroadcastReceivers(Intent(Intent.ACTION_MEDIA_BUTTON), 0)
            .forEach { packages.add(it.activityInfo.packageName) }
        pm.queryIntentActivities(
            Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_APP_MUSIC), 0
        ).forEach { packages.add(it.activityInfo.packageName) }
        if (isInstalled(pm, SPOTIFY)) packages.add(SPOTIFY)

        packages.remove(context.packageName)

        return packages
            .filter { pm.getLaunchIntentForPackage(it) != null }
            .map { pkg ->
                val label = try {
                    pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
                } catch (e: PackageManager.NameNotFoundException) {
                    pkg
                }
                mapOf("package" to pkg, "label" to label)
            }
            .sortedBy { it["label"]!!.lowercase() }
    }

    /**
     * Sends "play" to [pkg]. If no music is playing shortly after (the app
     * ignored it), sends a system "play" media key instead, which resumes the
     * last active player. With [pkg] null, only the system media key is sent.
     */
    fun play(context: Context, pkg: String?) {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (pkg == null) {
            dispatchSystemPlay(audio)
            return
        }

        sendPlayTo(context, pkg)
        Handler(Looper.getMainLooper()).postDelayed({
            if (!audio.isMusicActive) dispatchSystemPlay(audio)
        }, CHECK_DELAY_MS)
    }

    private fun sendPlayTo(context: Context, pkg: String) {
        val now = SystemClock.uptimeMillis()
        for (action in intArrayOf(KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP)) {
            val intent = Intent(Intent.ACTION_MEDIA_BUTTON)
                .setPackage(pkg)
                .putExtra(
                    Intent.EXTRA_KEY_EVENT,
                    KeyEvent(now, now, action, KeyEvent.KEYCODE_MEDIA_PLAY, 0)
                )
            context.sendBroadcast(intent)
        }
    }

    private fun dispatchSystemPlay(audio: AudioManager) {
        val now = SystemClock.uptimeMillis()
        audio.dispatchMediaKeyEvent(
            KeyEvent(now, now, KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_PLAY, 0)
        )
        audio.dispatchMediaKeyEvent(
            KeyEvent(now, now, KeyEvent.ACTION_UP, KeyEvent.KEYCODE_MEDIA_PLAY, 0)
        )
    }

    private fun isInstalled(pm: PackageManager, pkg: String): Boolean = try {
        pm.getApplicationInfo(pkg, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }
}
