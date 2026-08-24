import Flutter
import Foundation
import AVFoundation

/// iOS NativeBridgePlugin — bridges Flutter MethodChannel/EventChannel to
/// CameraCapture → H264Encoder → RtspServer pipeline.
class NativeBridgePlugin: NSObject, FlutterStreamHandler, CameraCaptureDelegate {

    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private var eventSink: FlutterEventSink?

    private var camera: CameraCapture?
    private var encoder: H264Encoder?
    private var rtspServer: RtspServer?
    private var telemetryTimer: Timer?

    private var isStreaming = false
    private var streamStartTime: Date?
    private var currentWidth: Int32 = 1080
    private var currentHeight: Int32 = 1920
    private var currentFps: Int32 = 30
    private var currentBitrate: Int32 = 4_000_000

    private var cameraWidth: Int32 = 1080
    private var cameraHeight: Int32 = 1920
    private var cameraFps: Int32 = 30

    private weak var engine: FlutterEngine?

    init(engine: FlutterEngine) {
        self.engine = engine
        methodChannel = FlutterMethodChannel(
            name: "com.nexcam/camera",
            binaryMessenger: engine.binaryMessenger
        )
        eventChannel = FlutterEventChannel(
            name: "com.nexcam/telemetry",
            binaryMessenger: engine.binaryMessenger
        )

        super.init()

        methodChannel.setMethodCallHandler(handleMethodCall)
        eventChannel.setStreamHandler(self)
    }

    // MARK: - MethodChannel Handler

    private func handleMethodCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "startServer":
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            startServer(args: args, result: result)
        case "stopServer":
            stopServer(result: result)
        case "switchCamera":
            switchCamera(result: result)
        case "setZoom":
            guard let args = call.arguments as? [String: Any],
                  let level = args["level"] as? Double else {
                result(false)
                return
            }
            setZoom(level: level, result: result)
        case "getTextureId":
            getTextureId(result: result)
        case "setBitrate":
            guard let args = call.arguments as? [String: Any],
                  let bitrate = args["bitrate"] as? Int else {
                result(false)
                return
            }
            setBitrate(bitrate: Int32(bitrate), result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Server Control

    private func startServer(args: [String: Any], result: @escaping FlutterResult) {
        let port = UInt16(args["port"] as? Int ?? 8080)
        let rawWidth = Int32(args["width"] as? Int ?? 1080)
        let rawHeight = Int32(args["height"] as? Int ?? 1920)
        
        // Force portrait dimensions
        currentWidth = min(rawWidth, rawHeight)
        currentHeight = max(rawWidth, rawHeight)
        
        currentBitrate = Int32(args["bitrate"] as? Int ?? 4_000_000)
        currentFps = Int32(args["fps"] as? Int ?? 30)

        // Initialize RTSP server
        rtspServer = RtspServer(
            port: port,
            width: currentWidth,
            height: currentHeight,
            fps: currentFps
        )

        // Reuse camera if dimensions haven't changed, otherwise recreate
        if camera == nil || cameraWidth != currentWidth || cameraHeight != currentHeight || cameraFps != currentFps {
            camera?.stop()
            camera = CameraCapture(
                width: currentWidth,
                height: currentHeight,
                fps: currentFps
            )
            cameraWidth = currentWidth
            cameraHeight = currentHeight
            cameraFps = currentFps
        }
        camera?.delegate = self

        // Start pipeline
        guard camera?.start(textureRegistry: engine?.textureRegistry) == true else {
            NSLog("NexCam: Failed to start camera")
            result(false)
            return
        }

        guard rtspServer?.start() == true else {
            NSLog("NexCam: Failed to start RTSP server")
            camera?.stop()
            result(false)
            return
        }

        isStreaming = true
        streamStartTime = Date()
        startTelemetryTimer()

        // Keep audio session active for background
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: [.defaultToSpeaker, .mixWithOthers])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                NSLog("NexCam: Audio session setup failed: \(error)")
            }
        }

        NSLog("NexCam: Full pipeline started (port=\(port), \(currentWidth)x\(currentHeight))")
        result(true)
    }

    private func stopServer(result: @escaping FlutterResult) {
        stopTelemetryTimer()
        rtspServer?.stop()
        encoder?.stop()
        // Do NOT stop camera so preview stays active

        rtspServer = nil
        encoder = nil
        isStreaming = false
        streamStartTime = nil

        NSLog("NexCam: Full pipeline stopped")
        result(true)
    }

    private func switchCamera(result: @escaping FlutterResult) {
        let success = camera?.switchCamera() ?? false
        result(success)
    }

    private func setZoom(level: Double, result: @escaping FlutterResult) {
        camera?.setZoom(CGFloat(level))
        result(true)
    }

    private func getTextureId(result: @escaping FlutterResult) {
        if camera == nil {
            camera = CameraCapture(
                width: currentWidth,
                height: currentHeight,
                fps: currentFps
            )
            cameraWidth = currentWidth
            cameraHeight = currentHeight
            cameraFps = currentFps
            
            camera?.delegate = self
            _ = camera?.start(textureRegistry: engine?.textureRegistry)
        }

        if let textureId = camera?.textureId, textureId != -1 {
            result(textureId)
        } else {
            result(nil)
        }
    }

    private func setBitrate(bitrate: Int32, result: @escaping FlutterResult) {
        currentBitrate = bitrate
        encoder?.updateBitrate(bitrate)
        result(true)
    }

    // MARK: - CameraCaptureDelegate

    func didCapture(sampleBuffer: CMSampleBuffer) {
        if isStreaming {
            if encoder == nil {
                guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
                let bufW = Int32(CVPixelBufferGetWidth(pixelBuffer))
                let bufH = Int32(CVPixelBufferGetHeight(pixelBuffer))
                
                encoder = H264Encoder(
                    width: bufW,
                    height: bufH,
                    fps: currentFps,
                    bitrate: currentBitrate
                )
                encoder?.onEncodedFrame = { [weak self] (nalData, isKeyframe, pts) in
                    guard let self = self else { return }
                    if isKeyframe {
                        self.rtspServer?.sps = self.encoder?.sps
                        self.rtspServer?.pps = self.encoder?.pps
                    }
                    self.rtspServer?.sendFrame(nalData: nalData, isKeyframe: isKeyframe, pts: pts)
                }
                _ = encoder?.start()
            }
            encoder?.encode(sampleBuffer: sampleBuffer)
        }
    }

    // MARK: - FlutterStreamHandler (EventChannel)

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }

    // MARK: - Telemetry Timer

    private func startTelemetryTimer() {
        stopTelemetryTimer()
        telemetryTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.sendTelemetry()
        }
    }

    private func stopTelemetryTimer() {
        telemetryTimer?.invalidate()
        telemetryTimer = nil
    }

    private func sendTelemetry() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let sink = self.eventSink else { return }

            let data: [String: Any] = [
                "fps": Double(self.currentFps),
                "bitrate": Int(self.currentBitrate),
                "connectedClients": self.rtspServer?.connectedClientCount ?? 0,
                "isStreaming": self.isStreaming,
                "resolution": "\(self.currentWidth)x\(self.currentHeight)",
                "cameraFacing": self.camera?.cameraFacing ?? "back",
                "currentZoom": Double(self.camera?.currentZoom ?? 1.0)
            ]

            sink(data)
        }
    }

    deinit {
        stopTelemetryTimer()
        rtspServer?.stop()
        encoder?.stop()
        camera?.stop()
    }
}
