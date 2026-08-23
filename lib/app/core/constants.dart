class AppConstants {
  AppConstants._();

  // Channel names
  static const String methodChannel = 'com.nexcam/camera';
  static const String eventChannel = 'com.nexcam/telemetry';

  // Storage keys
  static const String keyPort = 'server_port';
  static const String keyUsername = 'server_username';
  static const String keyPassword = 'server_password';
  static const String keyResolution = 'video_resolution';
  static const String keyFps = 'video_fps';
  static const String keyBitrate = 'video_bitrate';
  static const String keyCodec = 'video_codec';
  static const String keyBatterySaver = 'battery_saver';
  static const String keySetupComplete = 'setup_complete';

  // Defaults
  static const int defaultPort = 8080;
  static const String defaultUsername = 'admin';
  static const int defaultWidth = 1920;
  static const int defaultHeight = 1080;
  static const int defaultFps = 30;
  static const int defaultBitrate = 4000000; // 4 Mbps
  static const String defaultCodec = 'H.264';

  // Resolution presets
  static const Map<String, List<int>> resolutionPresets = {
    '720p': [1280, 720],
    '1080p': [1920, 1080],
    '1440p': [2560, 1440],
    '4K': [3840, 2160],
  };

  // FPS presets
  static const List<int> fpsPresets = [15, 24, 30, 60];

  // Zoom
  static const double minZoom = 1.0;
  static const double maxZoom = 10.0;
}
