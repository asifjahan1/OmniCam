import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/return_code.dart';
import 'package:nexcam/services/network_service.dart';

class WebStreamService extends GetxService {
  HttpServer? _server;
  FFmpegSession? _ffmpegSession;

  // Keep track of all connected WebSockets to broadcast the FLV stream to them
  final List<WebSocketChannel> _clients = [];

  // The port our local HTTP/WS server will run on
  int _serverPort = 8081;

  final isWebStreaming = false.obs;
  final webStreamUrl = ''.obs;

  @override
  void onClose() {
    stopWebStream();
    super.onClose();
  }

  /// Starts the Web Stream server and FFmpeg transmuxer
  /// [rtspPort] is the port of the local RTSP server (usually 8080)
  Future<bool> startWebStream(int rtspPort) async {
    if (isWebStreaming.value) return true;

    try {
      // Determine dynamic port (e.g., rtspPort + 1) to avoid conflicts
      _serverPort = rtspPort + 1;

      // 1. Start the Dart HTTP & WebSocket Server
      final pipeline = const shelf.Pipeline().addHandler(_handleRequest);
      _server = await shelf_io.serve(
        pipeline,
        InternetAddress.anyIPv4,
        _serverPort,
      );
      _server?.serverHeader = 'NexCam Web Server';

      // Get device IP dynamically from NetworkService
      final networkService = Get.find<NetworkService>();
      String ipAddress = networkService.ipAddress.value;
      if (ipAddress == '0.0.0.0' || ipAddress.isEmpty) {
        ipAddress = '127.0.0.1'; // Fallback for local testing if no network
      }

      webStreamUrl.value = 'http://$ipAddress:$_serverPort/';
      Get.log('WebStreamService: Server started at ${webStreamUrl.value}');

      // 2. Start FFmpeg to copy RTSP stream to HTTP FLV stream
      // We read from local RTSP and write to our local /publish endpoint
      final inputUrl = 'rtsp://127.0.0.1:$rtspPort/';
      final outputUrl = 'http://127.0.0.1:$_serverPort/publish';

      // -rtsp_transport tcp: use TCP for reliability
      // -i inputUrl: read from RTSP
      // -c copy: don't re-encode, just copy video/audio packets (0 CPU, 0 latency)
      // -f flv: output format is FLV
      final ffmpegCommand =
          '-rtsp_transport tcp -i $inputUrl -c copy -f flv $outputUrl';

      Get.log('WebStreamService: Starting FFmpeg -> $ffmpegCommand');

      _ffmpegSession = await FFmpegKit.executeAsync(ffmpegCommand, (
        session,
      ) async {
        final returnCode = await session.getReturnCode();
        if (ReturnCode.isSuccess(returnCode)) {
          Get.log("WebStreamService: FFmpeg finished successfully.");
        } else if (ReturnCode.isCancel(returnCode)) {
          Get.log("WebStreamService: FFmpeg cancelled.");
        } else {
          Get.log("WebStreamService: FFmpeg failed with rc=$returnCode.");
          final logs = await session.getLogsAsString();
          Get.log("FFmpeg Logs: $logs");
        }
        stopWebStream();
      });

      isWebStreaming.value = true;
      return true;
    } catch (e) {
      Get.log('WebStreamService: Error starting stream: $e');
      stopWebStream();
      return false;
    }
  }

  /// Stops the Web Stream server and FFmpeg
  Future<void> stopWebStream() async {
    isWebStreaming.value = false;
    webStreamUrl.value = '';

    // Stop FFmpeg
    if (_ffmpegSession != null) {
      final sessionId = _ffmpegSession!.getSessionId();
      await FFmpegKit.cancel(sessionId);
      _ffmpegSession = null;
    }

    // Close all WS clients
    for (var client in _clients) {
      client.sink.close();
    }
    _clients.clear();

    // Stop server
    if (_server != null) {
      await _server!.close(force: true);
      _server = null;
    }

    Get.log('WebStreamService: Stopped');
  }

  /// Handle incoming HTTP requests
  Future<shelf.Response> _handleRequest(shelf.Request request) async {
    if (request.url.path == 'publish' && request.method == 'POST') {
      // FFmpeg is pushing the FLV stream here
      Get.log('WebStreamService: Receiving FLV stream from FFmpeg');

      // We read the incoming byte stream and broadcast it to all WebSocket clients
      request.read().listen(
        (chunk) {
          for (var client in _clients) {
            client.sink.add(chunk);
          }
        },
        onDone: () {
          Get.log('WebStreamService: FLV stream ended');
        },
        onError: (e) {
          Get.log('WebStreamService: FLV stream error: $e');
        },
      );
      return shelf.Response.ok('Stream received');
    }

    if (request.url.path == 'ws') {
      // Browser connecting to receive the video stream via WebSocket
      final handler = webSocketHandler((webSocket, subprotocol) {
        Get.log('WebStreamService: Browser client connected to WebSocket');
        _clients.add(webSocket);
        webSocket.stream.listen(
          (message) {},
          onDone: () {
            Get.log('WebStreamService: Browser client disconnected');
            _clients.remove(webSocket);
          },
        );
      });
      return await handler(request);
    }

    // Serve the index.html page
    if (request.url.path.isEmpty || request.url.path == '/') {
      try {
        final htmlContent = await rootBundle.loadString(
          'assets/web/index.html',
        );
        return shelf.Response.ok(
          htmlContent,
          headers: {'content-type': 'text/html'},
        );
      } catch (e) {
        Get.log('WebStreamService: Error loading index.html: $e');
        return shelf.Response.internalServerError(
          body: 'Could not load index.html',
        );
      }
    }

    return shelf.Response.notFound('Not found');
  }
}
