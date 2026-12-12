from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
ACTIVITY = ROOT / "android" / "app" / "src" / "main" / "kotlin" / "com" / "farescodex" / "nova_cinema" / "MainActivity.kt"

if not MANIFEST.exists():
    raise SystemExit("Android scaffold is missing. Run flutter create for Android first.")

text = MANIFEST.read_text(encoding="utf-8")
permission = '    <uses-permission android:name="android.permission.INTERNET" />\n'
if "android.permission.INTERNET" not in text:
    text = text.replace("<application", permission + "    <application", 1)

activity_match = re.search(
    r"<activity\b(?=[^>]*android:name=\"[^\"]*MainActivity\")[^>]*>", text, re.DOTALL
)
if not activity_match:
    raise SystemExit("Could not find Flutter MainActivity in AndroidManifest.xml")
activity = activity_match.group(0)
for key, value in (
    ("android:supportsPictureInPicture", "true"),
    ("android:resizeableActivity", "true"),
):
    attr = f'{key}="{value}"'
    if re.search(rf"{re.escape(key)}=\"[^\"]*\"", activity):
        activity = re.sub(rf'{re.escape(key)}="[^"]*"', attr, activity)
    else:
        activity = activity[:-1] + f" {attr}>"
config = re.search(r'android:configChanges="([^"]*)"', activity)
if config:
    required = {"orientation", "screenSize", "smallestScreenSize", "screenLayout"}
    values = set(config.group(1).split("|")) | required
    activity = activity[:config.start(1)] + "|".join(sorted(values)) + activity[config.end(1):]
text = text[:activity_match.start()] + activity + text[activity_match.end():]
MANIFEST.write_text(text, encoding="utf-8")

ACTIVITY.parent.mkdir(parents=True, exist_ok=True)
ACTIVITY.write_text('''package com.farescodex.nova_cinema

import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import android.app.PictureInPictureParams
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "nova_cinema/pip"
    private var pipEnabled = false
    private lateinit var pipChannel: MethodChannel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pipChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        pipChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "setPipEnabled" -> {
                    pipEnabled = call.argument<Boolean>("enabled") ?: false
                    updatePipParams()
                    result.success(true)
                }
                "enterPip" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        pipEnabled = true
                        updatePipParams()
                        result.success(enterPictureInPictureMode(pipParams()))
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun pipParams(): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(pipEnabled)
        }
        return builder.build()
    }

    private fun updatePipParams() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            setPictureInPictureParams(pipParams())
        }
    }

    @Suppress("DEPRECATION")
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (pipEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            enterPictureInPictureMode(pipParams())
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        if (::pipChannel.isInitialized) {
            pipChannel.invokeMethod("pipChanged", isInPictureInPictureMode)
        }
    }
}
''', encoding="utf-8")
print("Configured Android manifest and native PiP channel.")
