package com.example.nutrilens

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Flutter's haptic feedback follows the phone's touch-feedback setting, which
    // many phones keep off, so the wheel tick uses the vibrator directly.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nutrilens/haptic").setMethodCallHandler { _, result ->
            val vibrator = if (Build.VERSION.SDK_INT >= 31)
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
            else @Suppress("DEPRECATION") (getSystemService(Context.VIBRATOR_SERVICE) as Vibrator)
            if (Build.VERSION.SDK_INT >= 29) vibrator.vibrate(VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK))
            else @Suppress("DEPRECATION") vibrator.vibrate(12)
            result.success(null)
        }
        // The app's private folder, where the login session is saved.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nutrilens/storage").setMethodCallHandler { _, result ->
            result.success(filesDir.absolutePath)
        }
    }
}
