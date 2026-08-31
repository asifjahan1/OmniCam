import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:nexcam/app/core/constants.dart';

class StorageService extends GetxService {
  late final GetStorage _box;
  late final FlutterSecureStorage _secure;

  Future<StorageService> init() async {
    await GetStorage.init();
    _box = GetStorage();
    _secure = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    );
    return this;
  }

  // ─── General Storage ──────────────────────────────────────────────────

  T? read<T>(String key) => _box.read<T>(key);

  Future<void> write(String key, dynamic value) => _box.write(key, value);

  bool hasData(String key) => _box.hasData(key);

  // ─── Secure Storage ───────────────────────────────────────────────────

  Future<String?> readSecure(String key) => _secure.read(key: key);

  Future<void> writeSecure(String key, String value) =>
      _secure.write(key: key, value: value);

  // ─── Convenience Getters ──────────────────────────────────────────────

  int get port => read<int>(AppConstants.keyPort) ?? AppConstants.defaultPort;
  String get username =>
      read<String>(AppConstants.keyUsername) ?? AppConstants.defaultUsername;
  Future<String> get password async =>
      await readSecure(AppConstants.keyPassword) ?? '';

  String get resolution => read<String>(AppConstants.keyResolution) ?? '1080p';
  int get fps => read<int>(AppConstants.keyFps) ?? AppConstants.defaultFps;
  int get bitrate =>
      read<int>(AppConstants.keyBitrate) ?? AppConstants.defaultBitrate;
  String get codec =>
      read<String>(AppConstants.keyCodec) ?? AppConstants.defaultCodec;
  bool get batterySaver => read<bool>(AppConstants.keyBatterySaver) ?? false;
  bool get isSetupComplete =>
      read<bool>(AppConstants.keySetupComplete) ?? false;
  bool get webStreamEnabled => read<bool>('web_stream_enabled') ?? true;

  // ─── Convenience Setters ──────────────────────────────────────────────

  Future<void> saveServerConfig({
    required int port,
    required String username,
    required String password,
  }) async {
    await write(AppConstants.keyPort, port);
    await write(AppConstants.keyUsername, username);
    await writeSecure(AppConstants.keyPassword, password);
    await write(AppConstants.keySetupComplete, true);
  }

  Future<void> setWebStreamEnabled(bool value) async {
    await write('web_stream_enabled', value);
  }

  Future<void> saveVideoConfig({
    String? resolution,
    int? fps,
    int? bitrate,
    String? codec,
  }) async {
    if (resolution != null) await write(AppConstants.keyResolution, resolution);
    if (fps != null) await write(AppConstants.keyFps, fps);
    if (bitrate != null) await write(AppConstants.keyBitrate, bitrate);
    if (codec != null) await write(AppConstants.keyCodec, codec);
  }

  // ─── History ──────────────────────────────────────────────────────────

  List<dynamic> get recentLives => read<List<dynamic>>('recent_lives') ?? [];

  Future<void> addRecentLive(Map<String, dynamic> live) async {
    final currentLives = recentLives;
    currentLives.insert(0, live); // add to top
    await write('recent_lives', currentLives);
  }
}
