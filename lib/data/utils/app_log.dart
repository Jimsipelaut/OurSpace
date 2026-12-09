import 'package:flutter/foundation.dart';

/// Logging terpusat OurSpace.
///
/// Satu pintu untuk semua log aplikasi: format konsisten
/// `[TAG] pesan`, info hanya tampil di mode debug, peringatan dan error
/// selalu tercatat. Ganti implementasi di sini bila nanti perlu
/// crash reporting, tanpa menyentuh pemanggil.
class AppLog {
  AppLog._();

  static void info(String tag, String message) {
    if (kDebugMode) debugPrint('[$tag] $message');
  }

  static void warn(String tag, String message, [Object? error]) {
    debugPrint('[$tag] WARN: $message${error != null ? ' — $error' : ''}');
  }

  static void error(String tag, String message,
      [Object? error, StackTrace? stack]) {
    debugPrint('[$tag] ERROR: $message${error != null ? ' — $error' : ''}');
    if (stack != null && kDebugMode) debugPrint('$stack');
  }
}
