import 'platform_stub.dart' if (dart.library.js_interop) 'platform_web.dart' as impl;

/// Browser features used by the app, with safe fallbacks elsewhere (tests).
class PlatformHelper {
  PlatformHelper._();

  /// Offers a file download. Returns false when not possible.
  static bool download(String fileName, String content, String mime) => impl.download(fileName, content, mime);

  /// Lets the person pick a text file (backup import). Null if cancelled.
  static Future<String?> pickTextFile() => impl.pickTextFile();

  static bool get notificationsSupported => impl.notificationsSupported();
  static String get notificationPermission => impl.notificationPermission();
  static Future<bool> requestNotifications() => impl.requestNotifications();
  static void notify(String title, String body) => impl.notify(title, body);
}
