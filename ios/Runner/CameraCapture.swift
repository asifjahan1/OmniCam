import Foundation
import AVFoundation
import CoreMedia
import Flutter

/// Delegate protocol for receiving camera frames
protocol CameraCaptureDelegate: AnyObject {
    func didCapture(sampleBuffer: CMSampleBuffer)
}

/// Manages AVFoundation camera capture with front/back switching and zoom control.
/// Feeds raw CMSampleBuffers to the H264Encoder.
class CameraCapture: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {

    weak var delegate: CameraCaptureDelegate?

    private var captureSession: AVCaptureSession?
    private var currentDevice: AVCaptureDevice?
    private var videoOutput: AVCaptureVideoDataOutput?
    private var videoInput: AVCaptureDeviceInput?
    private let captureQueue = DispatchQueue(label: "com.nexcam.capture", qos: .userInteractive)

    private var isFrontCamera = false
    private(set) var currentZoom: CGFloat = 1.0
    private var width: Int32
    private var height: Int32
    private var fps: Int32

    // Flutter texture
    private var textureRegistry: FlutterTextureRegistry?
    private var pixelBufferTexture: PixelBufferTexture?
    private(set) var textureId: Int64 = -1

    init(width: Int32, height: Int32, fps: Int32) {
        self.width = width
        self.height = height
        self.fps = fps
        super.init()
    }

    func start(textureRegistry: FlutterTextureRegistry?) -> Bool {
        self.textureRegistry = textureRegistry

        captureSession = AVCaptureSession()
        guard let session = captureSession else { return false }

        session.beginConfiguration()
        session.sessionPreset = bestPreset(width: width, height: height)

        // Setup camera device
        guard let device = getCamera(front: isFrontCamera) else {
            NSLog("NexCam: No camera device available")
            return false
        }
        currentDevice = device

        do {
            videoInput = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(videoInput!) {
                session.addInput(videoInput!)
            }
        } catch {
            NSLog("NexCam: Failed to create camera input: \(error)")
            return false
        }

        // Video output
        videoOutput = AVCaptureVideoDataOutput()
        videoOutput!.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        ]
        videoOutput!.alwaysDiscardsLateVideoFrames = true
        videoOutput!.setSampleBufferDelegate(self, queue: captureQueue)

        if session.canAddOutput(videoOutput!) {
            session.addOutput(videoOutput!)
        }

        // Set FPS
        configureFPS(device: device, fps: fps)

        session.commitConfiguration()

        // Apply orientation after configuration is committed
        if let connection = videoOutput?.connection(with: .video) {
            if #available(iOS 17.0, *) {
                if connection.isVideoRotationAngleSupported(90.0) {
                    connection.videoRotationAngle = 90.0
                }
            } else if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
        }

        // Register Flutter texture
        if let registry = textureRegistry {
            pixelBufferTexture = PixelBufferTexture()
            textureId = registry.register(pixelBufferTexture!)
        }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            session.startRunning()
            if let isFront = self?.isFrontCamera {
                NSLog("NexCam: Camera capture started (front=\(isFront))")
            }
        }
        
        return true
    }

    func stop() {
        let session = captureSession
        DispatchQueue.global(qos: .userInitiated).async {
            session?.stopRunning()
        }
        
        captureSession = nil
        currentDevice = nil

        if textureId != -1, let registry = textureRegistry {
            registry.unregisterTexture(textureId)
            textureId = -1
        }
        pixelBufferTexture = nil

        NSLog("NexCam: Camera capture stopped")
    }

    func switchCamera() -> Bool {
        guard let session = captureSession else { return false }

        isFrontCamera = !isFrontCamera

        session.beginConfiguration()

        // Remove current input
        if let input = videoInput {
            session.removeInput(input)
        }

        // Add new camera
        guard let device = getCamera(front: isFrontCamera) else {
            isFrontCamera = !isFrontCamera
            session.commitConfiguration()
            return false
        }
        currentDevice = device

        do {
            videoInput = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(videoInput!) {
                session.addInput(videoInput!)
            }
        } catch {
            isFrontCamera = !isFrontCamera
            session.commitConfiguration()
            return false
        }

        configureFPS(device: device, fps: fps)
        session.commitConfiguration()

        if let connection = videoOutput?.connection(with: .video) {
            if #available(iOS 17.0, *) {
                if connection.isVideoRotationAngleSupported(90.0) {
                    connection.videoRotationAngle = 90.0
                }
            } else if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
        }

        NSLog("NexCam: Switched to \(isFrontCamera ? "front" : "back") camera")
        return true
    }

    func setZoom(_ level: CGFloat) {
        guard let device = currentDevice else { return }
        let maxZoom = min(device.activeFormat.videoMaxZoomFactor, 10.0)
        let clampedZoom = max(1.0, min(level, maxZoom))

        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = clampedZoom
            device.unlockForConfiguration()
            currentZoom = clampedZoom
        } catch {
            NSLog("NexCam: Failed to set zoom: \(error)")
        }
    }

    var cameraFacing: String {
        return isFrontCamera ? "front" : "back"
    }

    // MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        // Send to encoder
        delegate?.didCapture(sampleBuffer: sampleBuffer)

        // Update Flutter texture
        if let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) {
            pixelBufferTexture?.latestPixelBuffer = pixelBuffer
            if textureId != -1 {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.textureRegistry?.textureFrameAvailable(self.textureId)
                }
            }
        }
    }

    // MARK: - Private helpers

    private func getCamera(front: Bool) -> AVCaptureDevice? {
        let position: AVCaptureDevice.Position = front ? .front : .back
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInDualCamera, .builtInTripleCamera],
            mediaType: .video,
            position: position
        )
        return discoverySession.devices.first
    }

    private func bestPreset(width: Int32, height: Int32) -> AVCaptureSession.Preset {
        let maxDim = max(width, height)
        if maxDim >= 3840 { return .hd4K3840x2160 }
        if maxDim >= 1920 { return .hd1920x1080 }
        if maxDim >= 1280 { return .hd1280x720 }
        return .medium
    }

    private func configureFPS(device: AVCaptureDevice, fps: Int32) {
        var targetFPS = Float64(fps)
        var maxSupported: Float64 = 0
        var minSupported: Float64 = .greatestFiniteMagnitude
        
        for range in device.activeFormat.videoSupportedFrameRateRanges {
            if targetFPS >= range.minFrameRate && targetFPS <= range.maxFrameRate {
                maxSupported = targetFPS
                minSupported = targetFPS
                break
            }
            maxSupported = max(maxSupported, range.maxFrameRate)
            minSupported = min(minSupported, range.minFrameRate)
        }
        
        if minSupported != .greatestFiniteMagnitude {
            targetFPS = min(max(targetFPS, minSupported), maxSupported)
        }

        do {
            try device.lockForConfiguration()
            let time = CMTime(value: 1, timescale: CMTimeScale(targetFPS))
            device.activeVideoMinFrameDuration = time
            device.activeVideoMaxFrameDuration = time
            device.unlockForConfiguration()
        } catch {
            NSLog("NexCam: Failed to configure FPS: \(error)")
        }
    }
}

/// Flutter texture wrapper that holds the latest CVPixelBuffer
class PixelBufferTexture: NSObject, FlutterTexture {
    var latestPixelBuffer: CVPixelBuffer?

    func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
        guard let buffer = latestPixelBuffer else { return nil }
        return Unmanaged.passRetained(buffer)
    }
}
