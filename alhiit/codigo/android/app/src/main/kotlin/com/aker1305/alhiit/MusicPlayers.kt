package com.aker1305.alhiit

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.KeyEvent

/** Finds music apps and starts one of them. */
object MusicPlayers {
    private const val TAG = "AlHiitMusic"
    private const val SPOTIFY = "com.spotify.music"

    /** After opening the music app: when to press play (it may still be starting). */
    private val PLAY_DELAYS_MS = longArrayOf(2500L, 4000L)

    /** When to come back to AlHiit after opening the music app. */
    private const val RETURN_DELAY_MS = 4600L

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
     * Starts music.
     *
     * With [pkg] null: presses the system "play" media key, which resumes the
     * last music player that was used.
     *
     * With a [pkg]: opens that app (a closed app has nothing to resume, and
     * many apps ignore "play" while closed), presses "play" for it twice
     * while it starts, and then brings AlHiit back to the front.
     *
     * The keys are PLAY (not PLAY/PAUSE), so pressing them on music that is
     * already playing does not pause it.
     */
    fun play(activity: Activity, pkg: String?) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val handler = Handler(Looper.getMainLooper())

        if (pkg == null) {
            dispatchSystemPlay(audio)
            handler.postDelayed({ dispatchSystemPlay(audio) }, 1000L)
            return
        }

        val launch = activity.packageManager.getLaunchIntentForPackage(pkg)
        if (launch == null) {
            Log.w(TAG, "$pkg cannot be opened; using the system play key")
            dispatchSystemPlay(audio)
            return
        }

        try {
            activity.startActivity(launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: Exception) {
            Log.w(TAG, "could not open $pkg", e)
        }

        for (delay in PLAY_DELAYS_MS) {
            handler.postDelayed({
                sendPlayTo(activity, pkg)
                dispatchSystemPlay(audio)
            }, delay)
        }

        handler.postDelayed({
            try {
                activity.startActivity(
                    Intent(activity, MainActivity::class.java).addFlags(
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_NEW_TASK
                    )
                )
            } catch (e: Exception) {
                Log.w(TAG, "could not return to AlHiit", e)
            }
        }, RETURN_DELAY_MS)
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
