package com.aker1305.alhiit

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Music player chosen in Settings, started with the workout.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "alhiit/music")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listPlayers" -> result.success(MusicPlayers.list(this))
                    "play" -> {
                        MusicPlayers.play(this, call.argument<String>("package"))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
