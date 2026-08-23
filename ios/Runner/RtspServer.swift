import Foundation
import Network

/// Lightweight RTSP server implementation using Network.framework.
/// Handles RTSP session negotiation (OPTIONS, DESCRIBE, SETUP, PLAY, TEARDOWN)
/// and RTP packetization of H.264 NAL units over UDP.
class RtspServer {

    private var listener: NWListener?
    private var clients: [RtspClient] = []
    private let queue = DispatchQueue(label: "com.nexcam.rtsp", qos: .userInteractive)
    private var port: UInt16
    private var width: Int32
    private var height: Int32
    private var fps: Int32

    // SPS/PPS for SDP
    var sps: Data?
    var pps: Data?

    // RTP state
    private var rtpSequenceNumber: UInt16 = 0
    private var rtpTimestamp: UInt32 = 0
    private let ssrc: UInt32 = UInt32.random(in: 1...UInt32.max)
    private let clockRate: UInt32 = 90000

    private(set) var isRunning = false
    private(set) var connectedClientCount = 0

    init(port: UInt16, width: Int32, height: Int32, fps: Int32) {
        self.port = port
        self.width = width
        self.height = height
        self.fps = fps
    }

    func start() -> Bool {
        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true
            listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)

            listener?.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    NSLog("NexCam: RTSP server listening on port \(self?.port ?? 0)")
                    self?.isRunning = true
                case .failed(let error):
                    NSLog("NexCam: RTSP server failed: \(error)")
                    self?.isRunning = false
                default:
                    break
                }
            }

            listener?.newConnectionHandler = { [weak self] connection in
                self?.handleNewConnection(connection)
            }

            listener?.start(queue: queue)
            return true
        } catch {
            NSLog("NexCam: Failed to start RTSP server: \(error)")
            return false
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false

        for client in clients {
            client.disconnect()
        }
        clients.removeAll()
        connectedClientCount = 0
        NSLog("NexCam: RTSP server stopped")
    }

    /// Called by the encoder when a new H.264 frame is available
    func sendFrame(nalData: Data, isKeyframe: Bool, pts: CMTime) {
        guard isRunning, !clients.isEmpty else { return }

        // Convert PTS to RTP timestamp (90kHz clock)
        let ptSeconds = CMTimeGetSeconds(pts)
        rtpTimestamp = UInt32(ptSeconds * Double(clockRate))

        // Parse NAL units from Annex-B stream and send via RTP
        let nalUnits = parseNALUnits(from: nalData)
        for nalUnit in nalUnits {
            sendNALUnitViaRTP(nalUnit)
        }
    }

    // MARK: - Private: Connection Handling

    private func handleNewConnection(_ connection: NWConnection) {
        let client = RtspClient(connection: connection, server: self)
        clients.append(client)
        connectedClientCount = clients.count

        connection.stateUpdateHandler = { [weak self, weak client] state in
            if case .cancelled = state {
                self?.removeClient(client)
            } else if case .failed = state {
                self?.removeClient(client)
            }
        }

        client.startReceiving()
        NSLog("NexCam: RTSP client connected (total: \(clients.count))")
    }

    private func removeClient(_ client: RtspClient?) {
        clients.removeAll { $0 === client }
        connectedClientCount = clients.count
        NSLog("NexCam: RTSP client disconnected (total: \(clients.count))")
    }

    // MARK: - SDP Generation

    func generateSDP() -> String {
        let spsBase64 = sps?.base64EncodedString() ?? ""
        let ppsBase64 = pps?.base64EncodedString() ?? ""

        // Profile-level-id from SPS (bytes 1-3)
        var profileLevelId = "640028"
        if let sps = sps, sps.count >= 4 {
            profileLevelId = String(format: "%02x%02x%02x", sps[1], sps[2], sps[3])
        }

        return """
        v=0\r
        o=- 0 0 IN IP4 0.0.0.0\r
        s=NexCam RTSP Stream\r
        c=IN IP4 0.0.0.0\r
        t=0 0\r
        m=video 0 RTP/AVP 96\r
        a=rtpmap:96 H264/\(clockRate)\r
        a=fmtp:96 packetization-mode=1;profile-level-id=\(profileLevelId);sprop-parameter-sets=\(spsBase64),\(ppsBase64)\r
        a=control:trackID=0\r
        """
    }

    // MARK: - RTP Packetization

    private func parseNALUnits(from data: Data) -> [Data] {
        var nalUnits: [Data] = []
        let startCode3: [UInt8] = [0x00, 0x00, 0x01]
        let startCode4: [UInt8] = [0x00, 0x00, 0x00, 0x01]
        let bytes = [UInt8](data)
        var i = 0
        var starts: [Int] = []

        while i < bytes.count - 3 {
            if i < bytes.count - 3 && bytes[i] == 0 && bytes[i+1] == 0 && bytes[i+2] == 0 && bytes[i+3] == 1 {
                starts.append(i + 4)
                i += 4
            } else if bytes[i] == 0 && bytes[i+1] == 0 && bytes[i+2] == 1 {
                starts.append(i + 3)
                i += 3
            } else {
                i += 1
            }
        }

        for j in 0..<starts.count {
            let start = starts[j]
            let end = j + 1 < starts.count ? starts[j + 1] - (bytes[starts[j+1]-4] == 0 ? 4 : 3) : bytes.count
            if end > start {
                nalUnits.append(Data(bytes[start..<end]))
            }
        }

        return nalUnits
    }

    private func sendNALUnitViaRTP(_ nalUnit: Data) {
        let maxPayload = 1400 // MTU safe

        if nalUnit.count <= maxPayload {
            // Single NAL unit packet
            sendRTPPacket(payload: nalUnit, marker: true)
        } else {
            // FU-A fragmentation (RFC 3984)
            let nalHeader = nalUnit[0]
            let fuIndicator = (nalHeader & 0xE0) | 28 // NRI + FU type 28
            let nalType = nalHeader & 0x1F

            var offset = 1
            var isFirst = true

            while offset < nalUnit.count {
                let remaining = nalUnit.count - offset
                let chunkSize = min(remaining, maxPayload - 2)
                let isLast = (offset + chunkSize) >= nalUnit.count

                var fuHeader: UInt8 = nalType
                if isFirst { fuHeader |= 0x80 } // Start bit
                if isLast { fuHeader |= 0x40 }  // End bit

                var payload = Data()
                payload.append(fuIndicator)
                payload.append(fuHeader)
                payload.append(nalUnit[offset..<offset+chunkSize])

                sendRTPPacket(payload: payload, marker: isLast)
                offset += chunkSize
                isFirst = false
            }
        }
    }

    private func sendRTPPacket(payload: Data, marker: Bool) {
        // RTP Header (12 bytes)
        var header = Data(count: 12)
        header[0] = 0x80 // V=2, P=0, X=0, CC=0
        header[1] = (marker ? 0x80 : 0x00) | 96 // M bit + PT=96
        header[2] = UInt8((rtpSequenceNumber >> 8) & 0xFF)
        header[3] = UInt8(rtpSequenceNumber & 0xFF)
        header[4] = UInt8((rtpTimestamp >> 24) & 0xFF)
        header[5] = UInt8((rtpTimestamp >> 16) & 0xFF)
        header[6] = UInt8((rtpTimestamp >> 8) & 0xFF)
        header[7] = UInt8(rtpTimestamp & 0xFF)
        header[8] = UInt8((ssrc >> 24) & 0xFF)
        header[9] = UInt8((ssrc >> 16) & 0xFF)
        header[10] = UInt8((ssrc >> 8) & 0xFF)
        header[11] = UInt8(ssrc & 0xFF)

        rtpSequenceNumber &+= 1

        var packet = header
        packet.append(payload)

        // Send to all playing clients
        for client in clients where client.isPlaying {
            client.sendRTP(packet)
        }
    }

    deinit {
        stop()
    }
}

// MARK: - RTSP Client Session

import CoreMedia

class RtspClient {
    let connection: NWConnection
    weak var server: RtspServer?

    private(set) var isPlaying = false
    private var sessionId: String
    private var rtpConnection: NWConnection?
    private var clientRtpPort: UInt16 = 0
    private var clientHost: String = ""
    private var serverRtpPort: UInt16 = 0

    init(connection: NWConnection, server: RtspServer) {
        self.connection = connection
        self.server = server
        self.sessionId = String(format: "%08X", UInt32.random(in: 0...UInt32.max))
    }

    func startReceiving() {
        connection.start(queue: DispatchQueue(label: "com.nexcam.rtsp.client"))
        receiveData()
    }

    func disconnect() {
        isPlaying = false
        connection.cancel()
        rtpConnection?.cancel()
    }

    func sendRTP(_ data: Data) {
        rtpConnection?.send(content: data, completion: .contentProcessed({ _ in }))
    }

    // MARK: - RTSP Protocol Handling

    private func receiveData() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] content, _, isComplete, error in
            if let data = content, let request = String(data: data, encoding: .utf8) {
                self?.handleRTSPRequest(request)
            }
            if !isComplete && error == nil {
                self?.receiveData()
            }
        }
    }

    private func handleRTSPRequest(_ request: String) {
        let lines = request.components(separatedBy: "\r\n")
        guard let firstLine = lines.first else { return }
        let parts = firstLine.components(separatedBy: " ")
        guard parts.count >= 2 else { return }

        let method = parts[0]
        let cseq = extractHeader(from: lines, key: "CSeq") ?? "1"

        switch method {
        case "OPTIONS":
            sendResponse(cseq: cseq, headers: ["Public": "OPTIONS, DESCRIBE, SETUP, PLAY, TEARDOWN"])
        case "DESCRIBE":
            let sdp = server?.generateSDP() ?? ""
            sendResponse(cseq: cseq, headers: [
                "Content-Type": "application/sdp",
                "Content-Length": "\(sdp.count)"
            ], body: sdp)
        case "SETUP":
            handleSetup(lines: lines, cseq: cseq)
        case "PLAY":
            isPlaying = true
            sendResponse(cseq: cseq, headers: ["Session": sessionId])
        case "TEARDOWN":
            isPlaying = false
            sendResponse(cseq: cseq, headers: ["Session": sessionId])
            disconnect()
        default:
            sendResponse(cseq: cseq, statusCode: 501, statusText: "Not Implemented")
        }
    }

    private func handleSetup(lines: [String], cseq: String) {
        // Parse Transport header to get client RTP port
        if let transport = extractHeader(from: lines, key: "Transport") {
            if let portRange = transport.components(separatedBy: "client_port=").last?.components(separatedBy: ";").first {
                let ports = portRange.components(separatedBy: "-")
                clientRtpPort = UInt16(ports[0]) ?? 0
            }
        }

        // Get client IP from connection
        if let endpoint = connection.currentPath?.remoteEndpoint,
           case .hostPort(let host, _) = endpoint {
            clientHost = "\(host)"
            // Remove IPv6 prefix if present
            if clientHost.hasPrefix("::ffff:") {
                clientHost = String(clientHost.dropFirst(7))
            }
        }

        // Create UDP connection for RTP
        serverRtpPort = UInt16.random(in: 50000...60000)
        if clientRtpPort > 0 && !clientHost.isEmpty {
            let udpParams = NWParameters.udp
            rtpConnection = NWConnection(
                host: NWEndpoint.Host(clientHost),
                port: NWEndpoint.Port(rawValue: clientRtpPort)!,
                using: udpParams
            )
            rtpConnection?.start(queue: DispatchQueue(label: "com.nexcam.rtp"))
        }

        sendResponse(cseq: cseq, headers: [
            "Transport": "RTP/AVP;unicast;client_port=\(clientRtpPort)-\(clientRtpPort+1);server_port=\(serverRtpPort)-\(serverRtpPort+1)",
            "Session": sessionId
        ])
    }

    private func extractHeader(from lines: [String], key: String) -> String? {
        for line in lines {
            if line.lowercased().hasPrefix(key.lowercased() + ":") {
                return line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }

    private func sendResponse(cseq: String, statusCode: Int = 200, statusText: String = "OK", headers: [String: String] = [:], body: String = "") {
        var response = "RTSP/1.0 \(statusCode) \(statusText)\r\n"
        response += "CSeq: \(cseq)\r\n"
        for (key, value) in headers {
            response += "\(key): \(value)\r\n"
        }
        response += "\r\n"
        if !body.isEmpty {
            response += body
        }

        connection.send(content: response.data(using: .utf8), completion: .contentProcessed({ _ in }))
    }
}
