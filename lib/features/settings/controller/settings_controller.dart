import 'package:get/get.dart';
import 'package:nexcam/app/core/constants.dart';
import 'package:nexcam/app/core/utils.dart';
import 'package:nexcam/services/native_bridge_service.dart';
import 'package:nexcam/services/network_service.dart';
import 'package:nexcam/services/storage_service.dart';
import 'package:nexcam/services/web_stream_service.dart';

class SettingsController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();
  final NetworkService _network = Get.find<NetworkService>();
  final NativeBridgeService _bridge = Get.find<NativeBridgeService>();
  final WebStreamService _webStreamService = Get.find<WebStreamService>();

  // Observable settings
  final selectedResolution = '1080p'.obs;
  final selectedFps = 30.obs;
  final selectedBitrate = 4000000.obs; // bits per second
  final selectedCodec = 'H.264'.obs;
  final batterySaver = false.obs;
  final webStreamEnabled = true.obs;
  final ipAddress = '0.0.0.0'.obs;
  final serverPort = 8080.obs;

  // Resolution options
  final resolutionOptions = AppConstants.resolutionPresets.keys.toList();
  final codecOptions = ['H.264', 'H.265'];

  @override
  void onInit() {
    super.onInit();
    _loadSettings();
  }

  void _loadSettings() {
    selectedResolution.value = _storage.resolution;
    selectedFps.value = _storage.fps;
    selectedBitrate.value = _storage.bitrate;
    selectedCodec.value = _storage.codec;
    batterySaver.value = _storage.batterySaver;
    webStreamEnabled.value = _storage.webStreamEnabled;
    ipAddress.value = _network.ipAddress.value;
    serverPort.value = _storage.port;
  }

  void setResolution(String resolution) {
    selectedResolution.value = resolution;
    _storage.saveVideoConfig(resolution: resolution);
    AppUtils.hapticLight();
  }

  void setFps(int fps) {
    selectedFps.value = fps;
    _storage.saveVideoConfig(fps: fps);
    AppUtils.hapticLight();
  }

  void setBitrate(double bitrateMbps) {
    final bps = (bitrateMbps * 1000000).toInt();
    selectedBitrate.value = bps;
    _storage.saveVideoConfig(bitrate: bps);

    // If currently streaming, update in real-time
    if (_bridge.telemetry.value.isStreaming) {
      _bridge.setBitrate(bps);
    }
  }

  void setCodec(String codec) {
    selectedCodec.value = codec;
    _storage.saveVideoConfig(codec: codec);
    AppUtils.hapticLight();
  }

  void toggleBatterySaver(bool value) {
    batterySaver.value = value;
    _storage.write(AppConstants.keyBatterySaver, value);
    AppUtils.hapticLight();
  }

  void toggleWebStream(bool value) {
    webStreamEnabled.value = value;
    _storage.setWebStreamEnabled(value);
    AppUtils.hapticLight();
  }

  String get bitrateDisplay => AppUtils.formatBitrate(selectedBitrate.value);

  String get rtspUrl => _network.getRtspUrl(serverPort.value);

  String get webStreamUrl {
    if (_webStreamService.isWebStreaming.value) {
      return _webStreamService.webStreamUrl.value;
    }
    final ip =
        _network.ipAddress.value == '0.0.0.0' ||
            _network.ipAddress.value.isEmpty
        ? '127.0.0.1'
        : _network.ipAddress.value;
    return 'http://$ip:${serverPort.value + 1}/';
  }

  bool get isWebStreaming => _webStreamService.isWebStreaming.value;
}
