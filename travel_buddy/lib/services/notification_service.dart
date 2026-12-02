import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Local notifications, shown by the app itself when a new alert arrives
// through the Firestore listener. No remote push (APNs/FCM): that needs a
// paid Apple Developer Program membership, so notifications only appear
// while the app is running (an accepted limitation, spec 8.4).
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static int _nextId = 0;

  // Asks for iOS notification permission the first time the app starts.
  static Future<void> init() async {
    if (_ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          iOS: DarwinInitializationSettings(),
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _ready = true;
    } catch (_) {
      // Unsupported platform (e.g. tests): alerts still show in-app.
    }
  }

  static Future<void> show(String title, String body) async {
    if (!_ready) return;
    await _plugin.show(
      id: _nextId++,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        iOS: DarwinNotificationDetails(presentBanner: true, presentList: true, presentSound: true),
        android: AndroidNotificationDetails(
          'travel_buddy_alerts',
          'Trip alerts',
          channelDescription: 'Budget warnings, invitations and new expenses',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
