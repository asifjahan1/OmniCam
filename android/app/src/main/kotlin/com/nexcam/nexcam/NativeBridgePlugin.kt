package com.nexcam.nexcam

import android.app.Activity
import android.graphics.SurfaceTexture
import android.util.Log
import android.view.Surface
import com.pedro.encoder.input.video.CameraHelper
import com.pedro.rtspserver.RtspServerCamera2
import com.pedro.common.ConnectChecker
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

/**
 * Native bridge between Flutter and the Camera2 + RTSP pipeline.
 *
 * ┌─────────────────────────────────────────────────────┐
 * │  Mode A – Preview only (before stream starts)       │
 * │    Camera2Preview → Flutter SurfaceTexture          │
 * │                                                     │
 * │  Mode B – Streaming                                 │
 * │    Camera2Preview is CLOSED                         │
 * │    RtspServerCamera2 opens camera                   │
 * │      → glInterface adds Flutter SurfaceTexture      │
 * │        (so the same texture keeps showing frames)   │
 * │      → RTSP server encodes + serves                 │
 * └─────────────────────────────────────────────────────┘
 */
class NativeBridgePlugin(
    private val activity: Activity,
    private val flutterEngine: FlutterEngine
) : MethodChannel.MethodCallHandler, ConnectChecker {

    companion object {
        private const val TAG = "NexCamBridge"
        private const val METHOD_CHANNEL = "com.nexcam/camera"
        private const val EVENT_CHANNEL  = "com.nexcam/telemetry"
    }

    private val methodChannel    = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
    private val eventChannel     = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
    private val telemetryHandler = TelemetryStreamHandler()

    // ── Camera2 preview (used before / instead of streaming) ──────────────
    private var camera2Preview: Camera2Preview? = null

    // ── Flutter texture (kept alive across mode switches) ─────────────────
    private var textureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var flutterSurface: Surface? = null

    // ── RootEncoder RTSP server ───────────────────────────────────────────
    private var rtspServerCamera: RtspServerCamera2? = null
    private var currentRecordPath: String? = null
    private var isStreaming      = false
    private var connectedClients = 0
    private var streamStartTime  = 0L

    // ── Config ────────────────────────────────────────────────────────────
    private var currentPort    = 8080
    private var currentWidth   = 1920
    private var currentHeight  = 1080
    private var currentFps     = 30
    private var currentBitrate = 4_000_000
    private var currentZoom    = 1f
    private var isFrontCamera  = false

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(telemetryHandler)
        telemetryHandler.setDataProvider { getTelemetryData() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startServer" -> {
                val port     = call.argument<Int>("port")    ?: 8080
                val width    = call.argument<Int>("width")   ?: 1920
                val height   = call.argument<Int>("height")  ?: 1080
                val bitrate  = call.argument<Int>("bitrate") ?: 4_000_000
                val fps      = call.argument<Int>("fps")     ?: 30
                val username = call.argument<String>("username") ?: ""
                val password = call.argument<String>("password") ?: ""
                startServer(port, width, height, bitrate, fps, username, password, result)
            }
            "stopServer"   -> stopServer(result)
            "switchCamera" -> switchCamera(result)
            "setZoom"      -> {
                val level = call.argument<Double>("level") ?: 1.0
                setZoom(level, result)
            }
            "getTextureId" -> getTextureId(result)
            "setBitrate"   -> {
                val bitrate = call.argument<Int>("bitrate") ?: currentBitrate
                setBitrate(bitrate, result)
            }
            else -> result.notImplemented()
        }
    }

    // ─── Step 1 : Flutter calls getTextureId on view open ────────────────
    // We allocate one persistent Flutter texture here and start Camera2Preview.

    private fun getTextureId(result: MethodChannel.Result) {
        activity.runOnUiThread {
            try {
                // Reuse existing texture if available
                if (textureEntry == null) {
                    textureEntry = flutterEngine.renderer.createSurfaceTexture()
                }
                val entry = textureEntry!!
                val st    = entry.surfaceTexture()
                st.setDefaultBufferSize(currentWidth, currentHeight)

                // Start Camera2Preview into this texture (preview-only mode)
                startCamera2Preview(st)

                Log.i(TAG, "getTextureId → ${entry.id()}")
                result.success(entry.id())
            } catch (e: Exception) {
                Log.e(TAG, "getTextureId: ${e.message}", e)
                result.success(null)
            }
        }
    }

    // ─── Step 2 : User taps STREAM ───────────────────────────────────────

    private fun startServer(
        port: Int, width: Int, height: Int, bitrate: Int, fps: Int,
        username: String, password: String,
        result: MethodChannel.Result
    ) {
        activity.runOnUiThread {
            try {
                currentPort    = port
                currentWidth   = width
                currentHeight  = height
                currentBitrate = bitrate
                currentFps     = fps

                // Ensure we have a Flutter texture
                if (textureEntry == null) {
                    textureEntry = flutterEngine.renderer.createSurfaceTexture()
                }
                val entry = textureEntry!!
                val st    = entry.surfaceTexture()
                st.setDefaultBufferSize(width, height)

                // Stop Camera2Preview — RtspServerCamera2 will own the camera now
                stopCamera2Preview()

                // Build the Surface that RootEncoder will render into
                flutterSurface?.release()
                flutterSurface = Surface(st)

                // Initialize off-screen GL pipeline (GlStreamInterface)
                val glStream = com.pedro.library.view.GlStreamInterface(activity)
                val rtsp = RtspServerCamera2(activity, this, port)
                
                try {
                    // Set useOpengl to true so Camera2Base routes frames to glInterface
                    val useOpenglField = com.pedro.library.base.Camera2Base::class.java.getDeclaredField("useOpengl")
                    useOpenglField.isAccessible = true
                    useOpenglField.setBoolean(rtsp, true)

                    val replaceMethod = com.pedro.library.base.Camera2Base::class.java.getDeclaredMethod(
                        "replaceGlInterface", 
                        com.pedro.library.view.GlInterface::class.java
                    )
                    replaceMethod.isAccessible = true
                    replaceMethod.invoke(rtsp, glStream)
                    
                    // We must manually start the GL thread for off-screen rendering
                    glStream.start()
                } catch (e: Exception) {
                    Log.w(TAG, "Reflection failed to set GlStreamInterface: ${e.message}")
                }
                
                rtspServerCamera = rtsp

                val audioBitrate = 128 * 1024
                val sampleRate   = 44100
                val isStereo     = true

                var prepared = rtsp.prepareVideo(width, height, fps, bitrate, 2, 0)
                if (prepared) {
                    val audioPrepared = rtsp.prepareAudio(audioBitrate, sampleRate, isStereo) || 
                                        rtsp.prepareAudio(audioBitrate, sampleRate, false) // Fallback to mono
                    prepared = audioPrepared
                }

                if (!prepared) {
                    Log.e(TAG, "prepareVideo/Audio failed")
                    result.error("PREPARE_FAILED", "Failed to prepare RTSP server streams", null)
                    return@runOnUiThread
                }

                // Set RTSP auth credentials if provided
                if (username.isNotEmpty() && password.isNotEmpty()) {
                    try {
                        rtsp.getStreamClient().setAuthorization(username, password)
                    } catch (e: Exception) {
                        Log.w(TAG, "setAuthorization: ${e.message}")
                    }
                }

                // Start camera preview — this initializes the GL pipeline
                val facing = if (isFrontCamera) CameraHelper.Facing.FRONT else CameraHelper.Facing.BACK
                rtsp.startPreview(facing, width, height)
                
                try {
                    // GL pipeline is now active, safe to attach Flutter surface as preview
                    glStream.attachPreview(flutterSurface!!)
                } catch (e: Exception) {
                    Log.e(TAG, "attachPreview error: ${e.message}")
                }
                
                // Start RTSP encode + serve
                val dir = activity.getExternalFilesDir(null)
                if (dir != null && !dir.exists()) dir.mkdirs()
                val fileName = "live_history_${System.currentTimeMillis()}.mp4"
                currentRecordPath = java.io.File(dir, fileName).absolutePath
                
                try {
                    currentRecordPath?.let {
                        rtsp.startRecord(it)
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "startRecord error: ${e.message}")
                }

                rtsp.startStream("")
                isStreaming     = true
                streamStartTime = System.currentTimeMillis()

                RtspCameraService.start(activity, port)

                Log.i(TAG, "RTSP server started on port $port (${width}x${height}@${fps}fps)")
                result.success(true)

            } catch (e: Exception) {
                Log.e(TAG, "startServer: ${e.message}", e)
                result.success(false)
            }
        }
    }

    // ─── stopServer ──────────────────────────────────────────────────────

    private fun stopServer(result: MethodChannel.Result) {
        activity.runOnUiThread {
            try {
                val savedPath = currentRecordPath
                currentRecordPath = null

                rtspServerCamera?.let { cam ->
                    rtsp_stop(cam)
                }
                rtspServerCamera = null
                isStreaming      = false
                connectedClients = 0
                streamStartTime  = 0L

                // Release the surface created for RtspServerCamera2
                flutterSurface?.release()
                flutterSurface = null

                // Resume Camera2Preview so viewfinder still works
                textureEntry?.surfaceTexture()?.let { st ->
                    st.setDefaultBufferSize(currentWidth, currentHeight)
                    startCamera2Preview(st)
                }

                RtspCameraService.stop(activity)
                Log.i(TAG, "RTSP server stopped. Recorded to: $savedPath")
                result.success(savedPath)
            } catch (e: Exception) {
                Log.e(TAG, "stopServer: ${e.message}", e)
                result.success(null)
            }
        }
    }

    // ─── switchCamera ────────────────────────────────────────────────────

    private fun switchCamera(result: MethodChannel.Result) {
        activity.runOnUiThread {
            try {
                isFrontCamera = !isFrontCamera
                if (isStreaming) {
                    rtspServerCamera?.switchCamera()
                } else {
                    // Reopen Camera2Preview with the new camera facing
                    textureEntry?.surfaceTexture()?.let { st ->
                        st.setDefaultBufferSize(currentWidth, currentHeight)
                        camera2Preview?.openWithExistingSurface(
                            st, currentWidth, currentHeight, currentFps, isFrontCamera
                        )
                    }
                }
                Log.i(TAG, "Camera switched → ${if (isFrontCamera) "front" else "back"}")
                result.success(true)
            } catch (e: Exception) {
                Log.e(TAG, "switchCamera: ${e.message}", e)
                result.success(false)
            }
        }
    }

    // ─── setZoom ─────────────────────────────────────────────────────────

    private fun setZoom(level: Double, result: MethodChannel.Result) {
        try {
            currentZoom = level.toFloat()
            camera2Preview?.setZoom(currentZoom)
            rtspServerCamera?.setZoom(currentZoom)
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "setZoom: ${e.message}", e)
            result.success(false)
        }
    }

    // ─── setBitrate ──────────────────────────────────────────────────────

    private fun setBitrate(bitrate: Int, result: MethodChannel.Result) {
        try {
            rtspServerCamera?.setVideoBitrateOnFly(bitrate)
            currentBitrate = bitrate
            result.success(true)
        } catch (e: Exception) { result.success(false) }
    }

    // ─── ConnectChecker ──────────────────────────────────────────────────

    override fun onConnectionStarted(url: String)   { Log.i(TAG, "Connection starting: $url") }
    override fun onConnectionSuccess()              { connectedClients++; Log.i(TAG, "Client connected ($connectedClients)") }
    override fun onConnectionFailed(reason: String) { Log.w(TAG, "Connection failed: $reason") }
    override fun onNewBitrate(bitrate: Long)        {}
    override fun onDisconnect()                     { connectedClients = maxOf(0, connectedClients - 1) }
    override fun onAuthError()                      { Log.w(TAG, "Auth error") }
    override fun onAuthSuccess()                    { Log.i(TAG, "Auth success") }

    // ─── Telemetry ───────────────────────────────────────────────────────

    private fun getTelemetryData(): Map<String, Any> {
        val facing = if (isFrontCamera) "front" else "back"
        return mapOf(
            "fps"              to currentFps.toDouble(),
            "bitrate"          to currentBitrate,
            "connectedClients" to connectedClients,
            "isStreaming"      to isStreaming,
            "resolution"       to "${currentWidth}x${currentHeight}",
            "cameraFacing"     to facing,
            "currentZoom"      to currentZoom.toDouble()
        )
    }

    // ─── Helpers ─────────────────────────────────────────────────────────

    private fun startCamera2Preview(st: SurfaceTexture) {
        if (camera2Preview == null) {
            camera2Preview = Camera2Preview(activity, flutterEngine.renderer)
        }
        val preview = camera2Preview!!
        if (preview.textureId == -1L || preview.textureId != (textureEntry?.id() ?: -2L)) {
            // Open preview using existing surfaceTexture via a wrapper
            preview.openWithExistingSurface(st, currentWidth, currentHeight, currentFps, isFrontCamera)
        }
    }

    private fun stopCamera2Preview() {
        camera2Preview?.closeSession()
    }

    private fun rtsp_stop(cam: RtspServerCamera2) {
        try { if (cam.isRecording) cam.stopRecord() } catch (_: Exception) {}
        try { if (cam.isStreaming) cam.stopStream() } catch (_: Exception) {}
        try { if (cam.isOnPreview) cam.stopPreview() } catch (_: Exception) {}
        try { cam.glInterface.removeMediaCodecSurface() } catch (_: Exception) {}
    }

    // ─── Cleanup ─────────────────────────────────────────────────────────

    fun dispose() {
        telemetryHandler.dispose()
        rtspServerCamera?.let { rtsp_stop(it) }
        rtspServerCamera = null
        camera2Preview?.close()
        camera2Preview = null
        flutterSurface?.release()
        flutterSurface = null
        textureEntry?.release()
        textureEntry = null
        RtspCameraService.stop(activity)
    }
}
