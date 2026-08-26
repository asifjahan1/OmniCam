import 'dart:async';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/core/constants.dart';

/// Telemetry data streamed from native side
class StreamTelemetry {
  final double fps;
  final int bitrate;
  final int connectedClients;
  final bool isStreaming;
  final String resolution;
  final String cameraFacing;
  final double currentZoom;

  StreamTelemetry({
    this.fps = 0,
    this.bitrate = 0,
    this.connectedClients = 0,
    this.isStreaming = false,
    this.resolution = '1920x1080',
    this.cameraFacing = 'back',
    this.currentZoom = 1.0,
  });

  factory StreamTelemetry.fromMap(Map<dynamic, dynamic> map) {
    return StreamTelemetry(
      fps: (map['fps'] as num?)?.toDouble() ?? 0,
      bitrate: (map['bitrate'] as num?)?.toInt() ?? 0,
      connectedClients: (map['connectedClients'] as num?)?.toInt() ?? 0,
      isStreaming: map['isStreaming'] as bool? ?? false,
      resolution: map['resolution'] as String? ?? '1920x1080',
      cameraFacing: map['cameraFacing'] as String? ?? 'back',
      currentZoom: (map['currentZoom'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

class NativeBridgeService extends GetxService {
  static const MethodChannel _methodChannel = MethodChannel(
    AppConstants.methodChannel,
  );
  static const EventChannel _eventChannel = EventChannel(
    AppConstants.eventChannel,
  );

  StreamSubscription? _telemetrySubscription;
  final telemetry = StreamTelemetry().obs;
  final textureId = Rxn<int>();

  Future<NativeBridgeService> init() async {
    return this;
  }

  // ─── MethodChannel Commands ───────────────────────────────────────────

  /// Starts the RTSP server with camera capture
  Future<bool> startServer({
    required int port,
    required int width,
    required int height,
    required int bitrate,
    required int fps,
    String? username,
    String? password,
  }) async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('startServer', {
        'port': port,
        'width': width,
        'height': height,
        'bitrate': bitrate,
        'fps': fps,
        'username': username ?? '',
        'password': password ?? '',
      });
      if (result == true) {
        _startTelemetryStream();
      }
      return result ?? false;
    } on PlatformException catch (e) {
      Get.log('NativeBridge: startServer failed: ${e.message}');
      return false;
    }
  }

  /// Stops the RTSP server and releases camera
  Future<bool> stopServer() async {
    try {
      _stopTelemetryStream();
      final result = await _methodChannel.invokeMethod<bool>('stopServer');
      // Don't null textureId — native side resumes Camera2Preview on the same texture
      return result ?? false;
    } on PlatformException catch (e) {
      Get.log('NativeBridge: stopServer failed: ${e.message}');
      return false;
    }
  }

  /// Switches between front and back camera
  Future<bool> switchCamera() async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('switchCamera');
      return result ?? false;
    } on PlatformException catch (e) {
      Get.log('NativeBridge: switchCamera failed: ${e.message}');
      return false;
    }
  }

  /// Sets the camera zoom level (1.0 to maxZoom)
  Future<bool> setZoom(double level) async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('setZoom', {
        'level': level,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      Get.log('NativeBridge: setZoom failed: ${e.message}');
      return false;
    }
  }

  /// Gets the native texture ID for rendering camera preview
  Future<int?> getTextureId() async {
    try {
      final id = await _methodChannel.invokeMethod<int>('getTextureId');
      textureId.value = id;
      return id;
    } on PlatformException catch (e) {
      Get.log('NativeBridge: getTextureId failed: ${e.message}');
      return null;
    }
  }

  /// Updates encoding bitrate in real-time
  Future<bool> setBitrate(int bitrate) async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('setBitrate', {
        'bitrate': bitrate,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      Get.log('NativeBridge: setBitrate failed: ${e.message}');
      return false;
    }
  }

  // ─── EventChannel Telemetry ───────────────────────────────────────────

  void _startTelemetryStream() {
    _telemetrySubscription?.cancel();
    _telemetrySubscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          telemetry.value = StreamTelemetry.fromMap(event);
        }
      },
      onError: (error) {
        Get.log('NativeBridge: telemetry error: $error');
      },
    );
  }

  void _stopTelemetryStream() {
    _telemetrySubscription?.cancel();
    _telemetrySubscription = null;
    telemetry.value = StreamTelemetry();
  }

  @override
  void onClose() {
    _stopTelemetryStream();
    super.onClose();
  }
}
