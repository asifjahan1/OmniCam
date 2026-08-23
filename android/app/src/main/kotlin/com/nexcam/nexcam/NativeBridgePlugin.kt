package com.nexcam.nexcam

import android.app.Activity
import android.graphics.SurfaceTexture
import android.os.Build
import android.util.Log
import android.view.Surface
import com.pedro.encoder.input.video.CameraHelper
import com.pedro.library.rtsp.RtspServerCamera2
import com.pedro.library.view.OpenGlView
import com.pedro.rtsp.utils.ConnectChecker
import com.pedro.rtspserver.RtspServerStreamClient
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

/**
 * Native bridge between Flutter and RootEncoder RTSP Server.
 *
 * Uses Camera2 API + MediaCodec for hardware-accelerated H.264/H.265 encoding,
 * and pedroSG94/RTSP-Server to serve the stream locally on the device.
 */
class NativeBridgePlugin(
    private val activity: Activity,
    private val flutterEngine: FlutterEngine
) : MethodChannel.MethodCallHandler, ConnectChecker {

    companion object {
        private const val TAG = "NexCamBridge"
        private const val METHOD_CHANNEL = "com.nexcam/camera"
        private const val EVENT_CHANNEL = "com.nexcam/telemetry"
    }

    private val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
    private val telemetryHandler = TelemetryStreamHandler()

    // RootEncoder
    private var rtspServerCamera: RtspServerCamera2? = null
    private var isStreaming = false
    private var connectedClients = 0
    private var streamStartTime = 0L

    // Flutter texture for camera preview
    private var textureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null

    // Current config
    private var currentPort = 8080
    private var currentWidth = 1920
    private var currentHeight = 1080
    private var currentFps = 30
    private var currentBitrate = 4_000_000

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(telemetryHandler)
        telemetryHandler.setDataProvider { getTelemetryData() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startServer" -> {
                val port = call.argument<Int>("port") ?: 8080
                val width = call.argument<Int>("width") ?: 1920
                val height = call.argument<Int>("height") ?: 1080
                val bitrate = call.argument<Int>("bitrate") ?: 4_000_000
                val fps = call.argument<Int>("fps") ?: 30
                val username = call.argument<String>("username") ?: ""
                val password = call.argument<String>("password") ?: ""
                startServer(port, width, height, bitrate, fps, username, password, result)
            }
            "stopServer" -> {
                stopServer(result)
            }
            "switchCamera" -> {
                switchCamera(result)
            }
            "setZoom" -> {
                val level = call.argument<Double>("level") ?: 1.0
                setZoom(level, result)
            }
            "getTextureId" -> {
                getTextureId(result)
            }
            "setBitrate" -> {
                val bitrate = call.argument<Int>("bitrate") ?: currentBitrate
                setBitrate(bitrate, result)
            }
            else -> result.notImplemented()
        }
    }

    // ─── Server Control ──────────────────────────────────────────────────

    private fun startServer(
        port: Int, width: Int, height: Int, bitrate: Int, fps: Int,
        username: String, password: String,
        result: MethodChannel.Result
    ) {
        try {
            currentPort = port
            currentWidth = width
            currentHeight = height
            currentBitrate = bitrate
            currentFps = fps

            // Create Flutter texture for preview
            if (textureEntry == null) {
                textureEntry = flutterEngine.renderer.createSurfaceTexture()
            }
            val surfaceTexture = textureEntry!!.surfaceTexture()
            surfaceTexture.setDefaultBufferSize(width, height)
            surface?.release()
            surface = Surface(surfaceTexture)

            // Initialize RtspServerCamera2 with the Flutter surface
            rtspServerCamera = RtspServerCamera2(activity, true, this, port)

            val camera = rtspServerCamera!!

            // Prepare video (H.264 hardware encoding via MediaCodec)
            val prepared = camera.prepareVideo(width, height, fps, bitrate, 2, 0) &&
                    camera.prepareAudio(128 * 1024, 44100, true)

            if (!prepared) {
                Log.e(TAG, "Failed to prepare video/audio encoder")
                result.success(false)
                return
            }

            // Start the camera preview on Flutter's surface
            camera.startPreview(CameraHelper.Facing.BACK, width, height)

            // Start the RTSP server
            camera.startStream("")
            isStreaming = true
            streamStartTime = System.currentTimeMillis()

            // Start foreground service
            RtspCameraService.start(activity, port)

            Log.i(TAG, "RTSP server started on port $port (${width}x${height} @ ${fps}fps)")
            result.success(true)

        } catch (e: Exception) {
            Log.e(TAG, "Failed to start server: ${e.message}", e)
            result.success(false)
        }
    }

    private fun stopServer(result: MethodChannel.Result) {
        try {
            rtspServerCamera?.let { camera ->
                if (camera.isStreaming) {
                    camera.stopStream()
                }
                if (camera.isOnPreview) {
                    camera.stopPreview()
                }
            }
            rtspServerCamera = null
            isStreaming = false
            connectedClients = 0
            streamStartTime = 0L

            // Stop foreground service
            RtspCameraService.stop(activity)

            Log.i(TAG, "RTSP server stopped")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to stop server: ${e.message}", e)
            result.success(false)
        }
    }

    private fun switchCamera(result: MethodChannel.Result) {
        try {
            rtspServerCamera?.switchCamera()
            Log.i(TAG, "Camera switched")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to switch camera: ${e.message}", e)
            result.success(false)
        }
    }

    private fun setZoom(level: Double, result: MethodChannel.Result) {
        try {
            rtspServerCamera?.setZoom(level.toFloat())
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to set zoom: ${e.message}", e)
            result.success(false)
        }
    }

    private fun getTextureId(result: MethodChannel.Result) {
        try {
            if (textureEntry == null) {
                textureEntry = flutterEngine.renderer.createSurfaceTexture()
            }
            result.success(textureEntry!!.id())
        } catch (e: Exception) {
            Log.e(TAG, "Failed to get texture ID: ${e.message}", e)
            result.success(null)
        }
    }

    private fun setBitrate(bitrate: Int, result: MethodChannel.Result) {
        try {
            rtspServerCamera?.setVideoBitrateOnFly(bitrate)
            currentBitrate = bitrate
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    // ─── ConnectChecker Callbacks ────────────────────────────────────────

    override fun onConnectionStarted(url: String) {
        Log.i(TAG, "Connection starting: $url")
    }

    override fun onConnectionSuccess() {
        connectedClients++
        Log.i(TAG, "Client connected (total: $connectedClients)")
    }

    override fun onConnectionFailed(reason: String) {
        Log.w(TAG, "Connection failed: $reason")
    }

    override fun onNewBitrate(bitrate: Long) {
        // Dynamic bitrate update from encoder
    }

    override fun onDisconnect() {
        connectedClients = maxOf(0, connectedClients - 1)
        Log.i(TAG, "Client disconnected (total: $connectedClients)")
    }

    override fun onAuthError() {
        Log.w(TAG, "Authentication error")
    }

    override fun onAuthSuccess() {
        Log.i(TAG, "Authentication successful")
    }

    // ─── Telemetry ──────────────────────────────────────────────────────

    private fun getTelemetryData(): Map<String, Any> {
        val camera = rtspServerCamera
        val facing = if (camera != null) {
            try {
                if (camera.cameraFacing == CameraHelper.Facing.FRONT) "front" else "back"
            } catch (_: Exception) { "back" }
        } else "back"

        return mapOf(
            "fps" to currentFps.toDouble(),
            "bitrate" to currentBitrate,
            "connectedClients" to connectedClients,
            "isStreaming" to isStreaming,
            "resolution" to "${currentWidth}x${currentHeight}",
            "cameraFacing" to facing,
            "currentZoom" to 1.0
        )
    }

    // ─── Cleanup ────────────────────────────────────────────────────────

    fun dispose() {
        telemetryHandler.dispose()
        rtspServerCamera?.let { camera ->
            if (camera.isStreaming) camera.stopStream()
            if (camera.isOnPreview) camera.stopPreview()
        }
        rtspServerCamera = null
        surface?.release()
        textureEntry?.release()
        RtspCameraService.stop(activity)
    }
}
