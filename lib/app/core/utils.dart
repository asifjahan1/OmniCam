import 'package:flutter/services.dart';

class AppUtils {
  AppUtils._();

  /// Formats duration as HH:MM:SS
  static String formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  /// Formats bitrate to human-readable (e.g., 4.0 Mbps)
  static String formatBitrate(int bitsPerSecond) {
    if (bitsPerSecond >= 1000000) {
      return '${(bitsPerSecond / 1000000).toStringAsFixed(1)} Mbps';
    } else if (bitsPerSecond >= 1000) {
      return '${(bitsPerSecond / 1000).toStringAsFixed(0)} Kbps';
    }
    return '$bitsPerSecond bps';
  }

  /// Validates port number
  static bool isValidPort(String portStr) {
    final port = int.tryParse(portStr);
    return port != null && port >= 1024 && port <= 65535;
  }

  /// Provides haptic feedback
  static void hapticLight() => HapticFeedback.lightImpact();
  static void hapticMedium() => HapticFeedback.mediumImpact();
  static void hapticHeavy() => HapticFeedback.heavyImpact();

  /// Copies text to clipboard with haptic
  static Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    hapticLight();
  }
}
