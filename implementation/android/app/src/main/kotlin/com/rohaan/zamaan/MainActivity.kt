// Android Flutter activity entry point. Uses standard embedding; business workflows and
// database lifecycle are owned by Dart composition.
//
package com.rohaan.zamaan

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

/** Hosts Flutter and exposes Android's named timezone without offset fallback. */
class MainActivity : FlutterActivity() {
    /**
     * Binds discovery to [flutterEngine] after the normal plugin registration.
     * Each call samples Android's default timezone ID without caching it in
     * the activity. Dart validates the name against its offline rules.
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zamaan/device_timezone")
            .setMethodCallHandler { call, result ->
                if (call.method == "capture") {
                    // This is the OS ID, not DateTime's localized abbreviation.
                    // Dart rejects custom offsets and names absent in its offline rules.
                    result.success(TimeZone.getDefault().id)
                } else {
                    result.notImplemented()
                }
            }
    }
}
