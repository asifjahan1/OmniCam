import Foundation
import VideoToolbox
import CoreMedia

/// Callback type for receiving encoded H.264 NAL units
typealias EncodedFrameCallback = (_ nalData: Data, _ isKeyframe: Bool, _ pts: CMTime) -> Void

/// Hardware-accelerated H.264 encoder using VideoToolbox (VTCompressionSession).
/// Encodes raw CMSampleBuffers from AVFoundation into H.264 NAL units.
class H264Encoder {

    private var session: VTCompressionSession?
    private var width: Int32
    private var height: Int32
    private var fps: Int32
    private var bitrate: Int32
    private var keyframeInterval: Int32

    var onEncodedFrame: EncodedFrameCallback?

    // SPS/PPS data for SDP generation
    var sps: Data?
    var pps: Data?

    init(width: Int32, height: Int32, fps: Int32, bitrate: Int32, keyframeInterval: Int32 = 2) {
        self.width = width
        self.height = height
        self.fps = fps
        self.bitrate = bitrate
        self.keyframeInterval = keyframeInterval
    }

    func start() -> Bool {
        var status: OSStatus

        // Create compression session
        status = VTCompressionSessionCreate(
            allocator: kCFAllocatorDefault,
            width: width,
            height: height,
            codecType: kCMVideoCodecType_H264,
            encoderSpecification: nil,
            imageBufferAttributes: nil,
            compressedDataAllocator: nil,
            outputCallback: encoderOutputCallback,
            refcon: Unmanaged.passUnretained(self).toOpaque(),
            compressionSessionOut: &session
        )

        guard status == noErr, let session = session else {
            NSLog("NexCam: Failed to create VTCompressionSession: \(status)")
            return false
        }

        // Configure session properties
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_RealTime, value: kCFBooleanTrue)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_ProfileLevel, value: kVTProfileLevel_H264_High_AutoLevel)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AverageBitRate, value: NSNumber(value: bitrate))

        // Bitrate limits: [bytes per second, duration in seconds]
        let limits = [NSNumber(value: bitrate / 8), NSNumber(value: 1)] as CFArray
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_DataRateLimits, value: limits)

        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_ExpectedFrameRate, value: NSNumber(value: fps))
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_MaxKeyFrameInterval, value: NSNumber(value: fps * keyframeInterval))
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AllowFrameReordering, value: kCFBooleanFalse)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_H264EntropyMode, value: kVTH264EntropyMode_CABAC)

        VTCompressionSessionPrepareToEncodeFrames(session)

        NSLog("NexCam: H264Encoder started (\(width)x\(height) @ \(fps)fps, \(bitrate/1000)kbps)")
        return true
    }

    func encode(sampleBuffer: CMSampleBuffer) {
        guard let session = session,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        let duration = CMSampleBufferGetDuration(sampleBuffer)

        VTCompressionSessionEncodeFrame(
            session,
            imageBuffer: pixelBuffer,
            presentationTimeStamp: pts,
            duration: duration,
            frameProperties: nil,
            sourceFrameRefcon: nil,
            infoFlagsOut: nil
        )
    }

    func stop() {
        guard let session = session else { return }
        VTCompressionSessionCompleteFrames(session, untilPresentationTimeStamp: .invalid)
        VTCompressionSessionInvalidate(session)
        self.session = nil
        NSLog("NexCam: H264Encoder stopped")
    }

    func updateBitrate(_ newBitrate: Int32) {
        self.bitrate = newBitrate
        guard let session = session else { return }
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AverageBitRate, value: NSNumber(value: newBitrate))
    }

    deinit {
        stop()
    }
}

// MARK: - VTCompressionSession output callback (C function)
private func encoderOutputCallback(
    outputCallbackRefCon: UnsafeMutableRawPointer?,
    sourceFrameRefCon: UnsafeMutableRawPointer?,
    status: OSStatus,
    infoFlags: VTEncodeInfoFlags,
    sampleBuffer: CMSampleBuffer?
) {
    guard status == noErr, let sampleBuffer = sampleBuffer, let refCon = outputCallbackRefCon else { return }

    let encoder = Unmanaged<H264Encoder>.fromOpaque(refCon).takeUnretainedValue()

    // Check if keyframe
    let isKeyframe: Bool
    if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[CFString: Any]],
       let first = attachments.first {
        isKeyframe = !(first[kCMSampleAttachmentKey_NotSync] as? Bool ?? false)
    } else {
        isKeyframe = true
    }

    // Extract SPS/PPS on keyframes
    if isKeyframe {
        if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer) {
            // SPS
            var spsSize: Int = 0
            var spsCount: Int = 0
            var spsPointer: UnsafePointer<UInt8>?
            if CMVideoFormatDescriptionGetH264ParameterSetAtIndex(
                formatDesc, parameterSetIndex: 0,
                parameterSetPointerOut: &spsPointer,
                parameterSetSizeOut: &spsSize,
                parameterSetCountOut: &spsCount,
                nalUnitHeaderLengthOut: nil
            ) == noErr, let spsPointer = spsPointer {
                encoder.sps = Data(bytes: spsPointer, count: spsSize)
            }

            // PPS
            var ppsSize: Int = 0
            var ppsCount: Int = 0
            var ppsPointer: UnsafePointer<UInt8>?
            if CMVideoFormatDescriptionGetH264ParameterSetAtIndex(
                formatDesc, parameterSetIndex: 1,
                parameterSetPointerOut: &ppsPointer,
                parameterSetSizeOut: &ppsSize,
                parameterSetCountOut: &ppsCount,
                nalUnitHeaderLengthOut: nil
            ) == noErr, let ppsPointer = ppsPointer {
                encoder.pps = Data(bytes: ppsPointer, count: ppsSize)
            }
        }
    }

    // Extract NAL units from CMBlockBuffer
    guard let dataBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else { return }
    var totalLength: Int = 0
    var dataPointer: UnsafeMutablePointer<Int8>?
    CMBlockBufferGetDataPointer(dataBuffer, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: &totalLength, dataPointerOut: &dataPointer)

    guard let dataPointer = dataPointer else { return }

    let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)

    // Convert AVCC format (length-prefixed) to Annex-B format (start code prefixed)
    var offset = 0
    let startCode: [UInt8] = [0x00, 0x00, 0x00, 0x01]

    // If keyframe, prepend SPS and PPS
    var nalData = Data()
    if isKeyframe {
        if let sps = encoder.sps {
            nalData.append(contentsOf: startCode)
            nalData.append(sps)
        }
        if let pps = encoder.pps {
            nalData.append(contentsOf: startCode)
            nalData.append(pps)
        }
    }

    while offset < totalLength {
        // Read 4-byte NAL unit length
        var nalLength: UInt32 = 0
        memcpy(&nalLength, dataPointer.advanced(by: offset), 4)
        nalLength = nalLength.bigEndian
        offset += 4

        // Append start code + NAL data
        nalData.append(contentsOf: startCode)
        nalData.append(Data(bytes: dataPointer.advanced(by: offset), count: Int(nalLength)))
        offset += Int(nalLength)
    }

    encoder.onEncodedFrame?(nalData, isKeyframe, pts)
}
