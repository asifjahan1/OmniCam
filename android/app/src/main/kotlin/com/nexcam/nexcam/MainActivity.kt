package com.nexcam.nexcam

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private lateinit var nativeBridgePlugin: NativeBridgePlugin

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nativeBridgePlugin = NativeBridgePlugin(this, flutterEngine)
    }

    override fun onDestroy() {
        if (::nativeBridgePlugin.isInitialized) {
            nativeBridgePlugin.dispose()
        }
        super.onDestroy()
    }
}
