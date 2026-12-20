import 'dart:async';
import 'dart:js_interop';

import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

bool download(String fileName, String content, String mime) {
  try {
    final blob = web.Blob([content.toJS].toJS, web.BlobPropertyBag(type: mime));
    final url = web.URL.createObjectURL(blob);
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName
      ..style.display = 'none';
    web.document.body?.append(a);
    a.click();
    a.remove();
    Timer(const Duration(seconds: 5), () => web.URL.revokeObjectURL(url));
    return true;
  } catch (_) {
    return false;
  }
}

Future<String?> pickTextFile() {
  final done = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.json,application/json';
  input.onchange = ((web.Event _) {
    final file = input.files?.item(0);
    if (file == null) {
      if (!done.isCompleted) done.complete(null);
      return;
    }
    file.text().toDart.then(
      (t) {
        if (!done.isCompleted) done.complete(t.toDart);
      },
      onError: (Object _) {
        if (!done.isCompleted) done.complete(null);
      },
    );
  }).toJS;
  input.click();
  return done.future;
}

bool notificationsSupported() {
  try {
    return (web.window as JSObject).has('Notification');
  } catch (_) {
    return false;
  }
}

String notificationPermission() => notificationsSupported() ? web.Notification.permission : 'unsupported';

Future<bool> requestNotifications() async {
  if (!notificationsSupported()) return false;
  try {
    final result = await web.Notification.requestPermission().toDart;
    return result.toDart == 'granted';
  } catch (_) {
    return false;
  }
}

void notify(String title, String body) {
  if (!notificationsSupported() || web.Notification.permission != 'granted') return;
  try {
    web.Notification(title, web.NotificationOptions(body: body, icon: 'icons/Icon-192.png'));
  } catch (_) {
    // Some mobile browsers only allow notifications from a service worker.
  }
}
