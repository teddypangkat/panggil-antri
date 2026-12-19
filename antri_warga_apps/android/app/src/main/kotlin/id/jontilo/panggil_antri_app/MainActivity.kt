package id.jontilo.panggil_antri_app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.Settings
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_SETTINGS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> result.success(
                        openTtsSettings(install = call.argument<Boolean>("install") == true),
                    )
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Opens the text-to-speech settings so the stall can install or pick an
     * Indonesian voice. Vendors differ, so fall back to broader screens.
     */
    private fun openTtsSettings(install: Boolean): Boolean {
        val actions = buildList {
            if (install) add(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA)
            add("com.android.settings.TTS_SETTINGS")
            add(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            add(Settings.ACTION_SETTINGS)
        }
        for (action in actions) {
            try {
                startActivity(Intent(action))
                return true
            } catch (e: ActivityNotFoundException) {
                // Try the next screen.
            } catch (e: SecurityException) {
                // Try the next screen.
            }
        }
        return false
    }

    private companion object {
        const val TTS_SETTINGS_CHANNEL = "id.jontilo.panggil_antri_app/tts_settings"
    }
}
