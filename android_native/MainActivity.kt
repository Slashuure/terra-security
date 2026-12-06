package com.example.emergency

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Registers the native alarm channel used by `lib/services/alarm_native.dart`.
 *
 * Everything else in this file is the stock Flutter template; only
 * [configureFlutterEngine] and [onDestroy] are added.
 */
class MainActivity : FlutterActivity() {

    private var siren: AlarmSiren? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val alarm = AlarmSiren(applicationContext)
        siren = alarm

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAvailable" -> result.success(alarm.isAvailable())
                    "start" -> {
                        if (alarm.start()) {
                            result.success(null)
                        } else {
                            result.error(
                                "alarm_unavailable",
                                "This device has no alarm tone generator",
                                null
                            )
                        }
                    }
                    "stop" -> {
                        alarm.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        siren?.stop()
        siren = null
        super.onDestroy()
    }

    companion object {
        /** Must match the channel name in `lib/services/alarm_native.dart`. */
        private const val CHANNEL_NAME = "terra/alarm"
    }
}
