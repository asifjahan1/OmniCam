package com.nexcam.nexcam

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.ImageFormat
import android.graphics.Rect
import android.graphics.SurfaceTexture
import android.hardware.camera2.*
import android.hardware.camera2.params.OutputConfiguration
import android.hardware.camera2.params.SessionConfiguration
import android.media.ImageReader
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import android.view.Surface
import io.flutter.view.TextureRegistry
import java.util.concurrent.Executor

/**
 * Camera2Preview — opens Camera2 and renders frames into:
 *   a) a Flutter SurfaceTexture (for the Texture widget), AND
 *   b) an ImageReader (optional, for encoding)
 *
 * Two opening modes:
 *   open()                    — allocates its own Flutter texture entry
 *   openWithExistingSurface() — uses a SurfaceTexture you already created
 */
class Camera2Preview(
    private val context: Context,
    private val textureRegistry: TextureRegistry
) {
    companion object {
        private const val TAG = "Camera2Preview"
    }

    private var textureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var previewSurface: Surface? = null
    private var ownsTexture = false   // true only when we created the texture entry

    private var cameraDevice:   CameraDevice?          = null
    private var captureSession: CameraCaptureSession?  = null
    private var imageReader:    ImageReader?           = null

    private var cameraThread:  HandlerThread? = null
    private var cameraHandler: Handler?       = null

    var textureId: Long = -1L
        private set

    private var currentCameraId = ""
    private var isFront         = false
    private var currentWidth    = 1920
    private var currentHeight   = 1080
    private var currentFps      = 30

    /** Optional frame callback for the RTSP encoder. */
    var onFrame: ((android.media.Image) -> Unit)? = null

    // ─────────────────────────────────────────────────────────────────────
    // Mode A: allocate a new Flutter texture
    // ─────────────────────────────────────────────────────────────────────

    @SuppressLint("MissingPermission")
    fun open(width: Int, height: Int, fps: Int, facingFront: Boolean = false): Long {
        closeSession()

        currentWidth  = width
        currentHeight = height
        currentFps    = fps
        isFront       = facingFront
        ownsTexture   = true

        val entry = textureRegistry.createSurfaceTexture()
        textureEntry = entry
        textureId    = entry.id()

        val st = entry.surfaceTexture()
        st.setDefaultBufferSize(width, height)
        val surface = Surface(st)
        previewSurface = surface

        startBackground()
        openCamera(facingFront, surface, width, height, fps)
        return textureId
    }

    // ─────────────────────────────────────────────────────────────────────
    // Mode B: use an existing SurfaceTexture (owned by NativeBridgePlugin)
    // ─────────────────────────────────────────────────────────────────────

    @SuppressLint("MissingPermission")
    fun openWithExistingSurface(
        st: SurfaceTexture,
        width: Int, height: Int, fps: Int,
        facingFront: Boolean = false
    ) {
        closeSession()

        currentWidth  = width
        currentHeight = height
        currentFps    = fps
        isFront       = facingFront
        ownsTexture   = false

        st.setDefaultBufferSize(width, height)
        val surface = Surface(st)
        previewSurface = surface

        startBackground()
        openCamera(facingFront, surface, width, height, fps)
        // textureId is managed by the caller; leave as -1
    }

    // ─────────────────────────────────────────────────────────────────────
    // Public controls
    // ─────────────────────────────────────────────────────────────────────

    @SuppressLint("MissingPermission")
    fun switchCamera() {
        if (ownsTexture) {
            open(currentWidth, currentHeight, currentFps, !isFront)
        } else {
            val st = previewSurface?.let { null } // we don't own it in mode B
            // In mode B the caller (NativeBridgePlugin) will restart the session
        }
    }

    fun setZoom(zoomLevel: Float) {
        val device  = cameraDevice  ?: return
        val session = captureSession ?: return
        try {
            val manager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val chars   = manager.getCameraCharacteristics(currentCameraId)
            val builder = device.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
            previewSurface?.let  { builder.addTarget(it) }
            imageReader?.surface?.let { builder.addTarget(it) }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                builder.set(CaptureRequest.CONTROL_ZOOM_RATIO, zoomLevel.coerceAtLeast(1f))
            } else {
                val maxZoom    = chars.get(CameraCharacteristics.SCALER_AVAILABLE_MAX_DIGITAL_ZOOM) ?: 1f
                val sensorRect = chars.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE) ?: return
                val clamped    = zoomLevel.coerceIn(1f, maxZoom)
                val cropW      = (sensorRect.width()  / clamped).toInt()
                val cropH      = (sensorRect.height() / clamped).toInt()
                val cropX      = (sensorRect.width()  - cropW) / 2
                val cropY      = (sensorRect.height() - cropH) / 2
                builder.set(CaptureRequest.SCALER_CROP_REGION, Rect(cropX, cropY, cropX + cropW, cropY + cropH))
            }
            session.setRepeatingRequest(builder.build(), null, cameraHandler)
        } catch (e: Exception) { Log.e(TAG, "setZoom: ${e.message}", e) }
    }

    fun cameraFacing(): String = if (isFront) "front" else "back"

    /** Stop the camera session but keep the texture alive. */
    fun closeSession() {
        try { captureSession?.close() } catch (_: Exception) {}
        captureSession = null
        try { cameraDevice?.close() } catch (_: Exception) {}
        cameraDevice = null
        try { imageReader?.close() } catch (_: Exception) {}
        imageReader = null
        // Don't release previewSurface here — caller may reuse the SurfaceTexture
        cameraThread?.quitSafely()
        cameraThread  = null
        cameraHandler = null
    }

    /** Full teardown including texture release. */
    fun close() {
        closeSession()
        previewSurface?.release()
        previewSurface = null
        if (ownsTexture) {
            textureEntry?.release()
        }
        textureEntry = null
        textureId    = -1L
    }

    // ─────────────────────────────────────────────────────────────────────
    // Private helpers
    // ─────────────────────────────────────────────────────────────────────

    private fun startBackground() {
        cameraThread?.quitSafely()
        val t = HandlerThread("Camera2Thread").also { it.start() }
        cameraThread  = t
        cameraHandler = Handler(t.looper)
    }

    @SuppressLint("MissingPermission")
    private fun openCamera(facingFront: Boolean, previewSurf: Surface, w: Int, h: Int, fps: Int) {
        // Only allocate ImageReader if a frame callback is registered (saves ~15 MB)
        val reader: ImageReader? = if (onFrame != null) {
            ImageReader.newInstance(w, h, ImageFormat.YUV_420_888, 3).also {
                it.setOnImageAvailableListener({ r ->
                    val img = r.acquireLatestImage() ?: return@setOnImageAvailableListener
                    try { onFrame?.invoke(img) } finally { img.close() }
                }, cameraHandler)
            }
        } else null
        imageReader = reader

        val manager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val camId   = findCameraId(manager, facingFront) ?: run {
            Log.e(TAG, "No camera for facing=$facingFront"); return
        }
        currentCameraId = camId

        try {
            manager.openCamera(camId, object : CameraDevice.StateCallback() {
                override fun onOpened(cam: CameraDevice) {
                    cameraDevice = cam
                    createSession(cam, previewSurf, reader)
                }
                override fun onDisconnected(cam: CameraDevice) { cam.close(); cameraDevice = null }
                override fun onError(cam: CameraDevice, error: Int) {
                    Log.e(TAG, "Camera error $error"); cam.close(); cameraDevice = null
                }
            }, cameraHandler)
        } catch (e: CameraAccessException) { Log.e(TAG, "openCamera: ${e.message}", e) }
    }

    private fun findCameraId(manager: CameraManager, front: Boolean): String? {
        val facing = if (front) CameraCharacteristics.LENS_FACING_FRONT
                     else       CameraCharacteristics.LENS_FACING_BACK
        return manager.cameraIdList.firstOrNull {
            manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == facing
        }
    }

    private fun createSession(cam: CameraDevice, preview: Surface, reader: ImageReader?) {
        try {
            val surfaces = if (reader != null) listOf(preview, reader.surface) else listOf(preview)
            val cb = sessionCb(cam, preview, reader)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val executor: Executor = Executor { cmd -> cameraHandler?.post(cmd) }
                cam.createCaptureSession(SessionConfiguration(
                    SessionConfiguration.SESSION_REGULAR,
                    surfaces.map { OutputConfiguration(it) },
                    executor, cb
                ))
            } else {
                @Suppress("DEPRECATION")
                cam.createCaptureSession(surfaces, cb, cameraHandler)
            }
        } catch (e: CameraAccessException) { Log.e(TAG, "createSession: ${e.message}", e) }
    }

    private fun sessionCb(
        cam: CameraDevice, preview: Surface, reader: ImageReader?
    ) = object : CameraCaptureSession.StateCallback() {
        override fun onConfigured(s: CameraCaptureSession) {
            captureSession = s; startRepeating(cam, s, preview, reader)
        }
        override fun onConfigureFailed(s: CameraCaptureSession) { Log.e(TAG, "Session config failed") }
    }

    private fun startRepeating(
        cam: CameraDevice, session: CameraCaptureSession,
        preview: Surface, reader: ImageReader?
    ) {
        try {
            val req = cam.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
                addTarget(preview)
                reader?.surface?.let { addTarget(it) }
                set(CaptureRequest.CONTROL_AF_MODE,  CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO)
                set(CaptureRequest.CONTROL_AE_MODE,  CaptureRequest.CONTROL_AE_MODE_ON)
                set(CaptureRequest.CONTROL_AWB_MODE, CaptureRequest.CONTROL_AWB_MODE_AUTO)
            }
            session.setRepeatingRequest(req.build(), null, cameraHandler)
            Log.i(TAG, "Camera2 preview running ${currentWidth}x${currentHeight} facing=${cameraFacing()}")
        } catch (e: CameraAccessException) { Log.e(TAG, "startRepeating: ${e.message}", e) }
    }
}
