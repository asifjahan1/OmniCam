import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:nexcam/app/core/constants.dart';
import 'package:nexcam/app/core/utils.dart';
import 'package:nexcam/services/native_bridge_service.dart';
import 'package:nexcam/services/network_service.dart';
import 'package:nexcam/services/storage_service.dart';
import 'package:nexcam/services/web_stream_service.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';

class CameraStreamController extends GetxController
    with GetTickerProviderStateMixin {
  final NativeBridgeService _bridge = Get.find<NativeBridgeService>();
  final StorageService _storage = Get.find<StorageService>();
  final NetworkService _network = Get.find<NetworkService>();
  final WebStreamService _webStreamService = Get.find<WebStreamService>();

  // ─── Observables ──────────────────────────────────────────────────────

  final isStreaming = false.obs;
  final isInitializing = true.obs;
  final isFrontCamera = false.obs;
  final currentZoom = 1.0.obs;
  final currentResolution = '1920x1080'.obs;
  final ipAddress = '0.0.0.0'.obs;
  final textureId = Rxn<int>();
  final currentTimestamp = ''.obs;
  final uptimeStr = '00:00:00'.obs;
  final showStats = true.obs;

  // Telemetry passthrough
  final fps = 0.0.obs;
  final bitrate = 0.obs;
  final connectedClients = 0.obs;

  // Animation controllers
  late AnimationController recordPulseController;
  late Animation<double> recordPulseAnimation;
  late AnimationController flipController;

  Timer? _uptimeTimer;
  Timer? _timestampTimer;
  DateTime? _streamStartTime;

  // ─── Lifecycle ────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();

    // Record button pulse animation
    recordPulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    recordPulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: recordPulseController, curve: Curves.easeInOut),
    );

    // Flip camera animation
    flipController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    // Bind telemetry updates
    ever(_bridge.telemetry, (telemetry) {
      fps.value = telemetry.fps;
      bitrate.value = telemetry.bitrate;
      connectedClients.value = telemetry.connectedClients;
      currentResolution.value = telemetry.resolution;
      isFrontCamera.value = telemetry.cameraFacing == 'front';
    });

    // Bind IP address
    ipAddress.value = _network.ipAddress.value;
    ever(_network.ipAddress, (ip) => ipAddress.value = ip);

    // Start timestamp clock
    _startTimestampClock();
  }

  @override
  void onReady() {
    super.onReady();
    _initializeCamera();
  }

  @override
  void onClose() {
    _uptimeTimer?.cancel();
    _timestampTimer?.cancel();
    recordPulseController.dispose();
    flipController.dispose();
    WakelockPlus.disable();

    // Stop server if still running when navigating away
    if (isStreaming.value) {
      _bridge.stopServer();
    }
    super.onClose();
  }

  // ─── Initialization ───────────────────────────────────────────────────

  Future<void> _initializeCamera() async {
    isInitializing.value = true;

    try {
      // Request permissions
      final cameraStatus = await Permission.camera.request();
      final micStatus = await Permission.microphone.request();

      if (!cameraStatus.isGranted) {
        Get.snackbar(
          'Permission Required',
          'Camera permission is needed to stream',
          backgroundColor: Colors.red.withValues(alpha: 0.15),
          colorText: Colors.red,
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(16),
        );
        Get.back();
        return;
      }

      if (!micStatus.isGranted) {
        Get.log('Microphone permission denied — streaming video only');
      }

      await _network.refreshIp();

      // Get texture ID for camera preview
      final id = await _bridge.getTextureId();
      if (id != null) {
        textureId.value = id;
      }

      // Set resolution from settings
      final res = _storage.resolution;
      final dims = AppConstants.resolutionPresets[res];
      if (dims != null) {
        final w = dims[0] < dims[1] ? dims[0] : dims[1];
        final h = dims[0] > dims[1] ? dims[0] : dims[1];
        currentResolution.value = '$w x $h';
      }
    } catch (e) {
      Get.log('Camera initialization error: $e');
      Get.snackbar(
        'Initialization Error',
        'Could not initialize camera: $e',
        backgroundColor: Colors.red.withValues(alpha: 0.15),
        colorText: Colors.red,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      isInitializing.value = false;
    }
  }

  // ─── Stream Controls ──────────────────────────────────────────────────

  Future<void> toggleStream() async {
    AppUtils.hapticHeavy();

    if (isStreaming.value) {
      await _stopStream();
    } else {
      await _startStream();
    }
  }

  Future<void> _startStream() async {
    isInitializing.value = true;

    final res = _storage.resolution;
    final dims =
        AppConstants.resolutionPresets[res] ??
        [AppConstants.defaultWidth, AppConstants.defaultHeight];
    final password = await _storage.password;

    final success = await _bridge.startServer(
      port: _storage.port,
      width: dims[0],
      height: dims[1],
      bitrate: _storage.bitrate,
      fps: _storage.fps,
      username: _storage.username,
      password: password,
    );

    if (success) {
      isStreaming.value = true;
      _streamStartTime = DateTime.now();
      _startUptimeTimer();
      recordPulseController.repeat(reverse: true);
      WakelockPlus.enable();

      Get.snackbar(
        'Streaming Started',
        'RTSP server running on ${_network.getRtspUrl(_storage.port)}',
        backgroundColor: const Color(0xFF00E676).withValues(alpha: 0.15),
        colorText: const Color(0xFF00E676),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
        duration: const Duration(seconds: 3),
      );

      // Start Web Stream if enabled
      if (_storage.webStreamEnabled) {
        _webStreamService.startWebStream(_storage.port);
      }
    } else {
      Get.snackbar(
        'Failed to Start',
        'Could not initialize the RTSP server',
        backgroundColor: Colors.red.withValues(alpha: 0.15),
        colorText: Colors.red,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
      );
    }

    isInitializing.value = false;
  }

  Future<void> _stopStream() async {
    final recordedPath = await _bridge.stopServer();
    
    if (recordedPath != null && _streamStartTime != null) {
      final durationStr = uptimeStr.value;
      final dateStr = DateFormat('dd MMM, hh:mm a').format(_streamStartTime!);
      
      await _storage.addRecentLive({
        'title': 'Live Stream',
        'date': dateStr,
        'duration': durationStr,
        'path': recordedPath,
      });

      // Update DashboardController if registered
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().loadRecentLives();
      }
    }

    isStreaming.value = false;
    _streamStartTime = null;
    _uptimeTimer?.cancel();
    uptimeStr.value = '00:00:00';
    recordPulseController.stop();
    recordPulseController.reset();
    WakelockPlus.disable();

    _webStreamService.stopWebStream();
  }

  // ─── Camera Controls ──────────────────────────────────────────────────

  Future<void> switchCamera() async {
    AppUtils.hapticMedium();
    flipController.forward(from: 0);
    final success = await _bridge.switchCamera();
    if (success) {
      isFrontCamera.toggle();
    }
  }

  void setZoom(double zoom) {
    currentZoom.value = zoom.clamp(AppConstants.minZoom, AppConstants.maxZoom);
    _bridge.setZoom(currentZoom.value);
  }

  void toggleStats() {
    showStats.toggle();
    AppUtils.hapticLight();
  }

  // ─── Timers ───────────────────────────────────────────────────────────

  void _startTimestampClock() {
    _updateTimestamp();
    _timestampTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateTimestamp();
    });
  }

  void _updateTimestamp() {
    currentTimestamp.value = DateFormat('HH:mm:ss').format(DateTime.now());
  }

  void _startUptimeTimer() {
    _uptimeTimer?.cancel();
    _uptimeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_streamStartTime != null) {
        final elapsed = DateTime.now().difference(_streamStartTime!);
        uptimeStr.value = AppUtils.formatDuration(elapsed);
      }
    });
  }
}
