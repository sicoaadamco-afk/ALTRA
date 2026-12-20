bool download(String fileName, String content, String mime) => false;
Future<String?> pickTextFile() async => null;
bool notificationsSupported() => false;
String notificationPermission() => 'unsupported';
Future<bool> requestNotifications() async => false;
void notify(String title, String body) {}
