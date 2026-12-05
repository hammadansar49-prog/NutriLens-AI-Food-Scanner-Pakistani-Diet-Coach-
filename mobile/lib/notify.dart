import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api.dart';

/// FR-15: health alerts are also shown as phone notifications.
final _plugin = FlutterLocalNotificationsPlugin();
bool _ready = false;

Future<void> _init() async {
  if (_ready) return;
  await _plugin.initialize(
    const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'), iOS: DarwinInitializationSettings()),
  );
  _ready = true;
}

Future<void> showAlertNotification(HealthAlert a) async {
  try {
    await _init();
    await _plugin.show(
      a.id.hashCode & 0x7fffffff,
      a.type,
      a.message,
      const NotificationDetails(
        android: AndroidNotificationDetails('health_alerts', 'Health alerts',
            channelDescription: 'Alerts when your meals go above your limits', importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
    );
  } on Object {
    // Notifications are off or not available; the alert is still in the app.
  }
}
