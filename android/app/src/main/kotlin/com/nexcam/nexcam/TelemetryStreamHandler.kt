package com.nexcam.nexcam

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Handles the EventChannel for streaming real-time telemetry data
 * (FPS, bitrate, connected clients, etc.) from native to Flutter.
 */
class TelemetryStreamHandler : EventChannel.StreamHandler {

    private var eventSink: EventChannel.EventSink? = null
    private val handler = Handler(Looper.getMainLooper())
    private var pollingRunnable: Runnable? = null
    private var dataProvider: (() -> Map<String, Any>)? = null

    /**
     * Set the data provider lambda that returns current telemetry data.
     */
    fun setDataProvider(provider: () -> Map<String, Any>) {
        this.dataProvider = provider
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        startPolling()
    }

    override fun onCancel(arguments: Any?) {
        stopPolling()
        eventSink = null
    }

    private fun startPolling() {
        stopPolling()
        pollingRunnable = object : Runnable {
            override fun run() {
                dataProvider?.let { provider ->
                    eventSink?.success(provider())
                }
                handler.postDelayed(this, 500) // 2Hz telemetry updates
            }
        }
        handler.post(pollingRunnable!!)
    }

    fun stopPolling() {
        pollingRunnable?.let { handler.removeCallbacks(it) }
        pollingRunnable = null
    }

    /**
     * Send a one-off event outside the polling cycle.
     */
    fun sendEvent(data: Map<String, Any>) {
        handler.post {
            eventSink?.success(data)
        }
    }

    fun dispose() {
        stopPolling()
        eventSink = null
        dataProvider = null
    }
}
