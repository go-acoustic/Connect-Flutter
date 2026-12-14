package co.acoustic.connect.connect_sample

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The E2E suite starts the app with the string extra connectProfile; lib/connect_profile.dart reads it here.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LAUNCH_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "connectProfile" -> result.success(intent?.getStringExtra(CONNECT_PROFILE_EXTRA))
                else -> result.notImplemented()
            }
        }
    }

    private companion object {
        const val LAUNCH_CHANNEL = "co.acoustic.connect.connect_sample/launch"
        const val CONNECT_PROFILE_EXTRA = "connectProfile"
    }
}
