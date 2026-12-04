import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/tracked_product.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
        requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false);
    await _plugin.initialize(const InitializationSettings(android: android, iOS: ios));
    _ready = true;
  }

  static Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static Future<void> priceDrop(TrackedProduct p) async {
    await init();
    final body = '${p.title}\nالآن ${money(p.currentPrice, p.currency)} — هدفك ${money(p.targetPrice, p.currency)}';
    await _plugin.show(
      p.id.hashCode & 0x7fffffff,
      '📉 نزل السعر!',
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'price_drops',
          'تنبيهات الأسعار',
          channelDescription: 'إشعار عند وصول سعر المنتج إلى هدفك',
          importance: Importance.max,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }
}
