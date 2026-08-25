import 'package:get/get.dart';
import 'package:network_info_plus/network_info_plus.dart';

class NetworkService extends GetxService {
  final NetworkInfo _networkInfo = NetworkInfo();

  final ipAddress = '0.0.0.0'.obs;

  Future<NetworkService> init() async {
    await refreshIp();
    return this;
  }

  Future<void> refreshIp() async {
    try {
      final wifi = await _networkInfo.getWifiIP();
      if (wifi != null && wifi.isNotEmpty) {
        ipAddress.value = wifi;
        return;
      }
    } catch (_) {}
    ipAddress.value = '0.0.0.0';
  }

  String getRtspUrl(int port) {
    return 'rtsp://${ipAddress.value}:$port/live';
  }
}
