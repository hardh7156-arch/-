import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../models/tracked_product.dart';
import 'aliexpress_service.dart';
import 'notification_service.dart';
import 'storage_service.dart';

class Monitor {
  /// يفحص كل المنتجات النشطة ويرسل إشعاراً عند بلوغ السعر المطلوب. يرجع رسالة خطأ إن وُجدت.
  static Future<String?> checkAll({String? onlyId}) async {
    final creds = await Storage.loadCreds();
    if (!creds.ready) return 'أضف مفاتيح AliExpress من الإعدادات أولاً';
    final list = await Storage.loadProducts();
    String? err;

    for (final p in list.where((e) => e.active && (onlyId == null || e.id == onlyId))) {
      try {
        final info = await AliExpressService.fetch(p.id, creds);
        final now = DateTime.now();
        p.lastChecked = now;
        if ((info.price - p.currentPrice).abs() > 0.001 || p.history.isEmpty) {
          p.currentPrice = info.price;
          p.history.add(PricePoint(now, info.price));
          if (p.history.length > 300) p.history.removeAt(0);
        }
        if (p.currentPrice <= p.targetPrice) {
          if (p.lastNotified == null || p.currentPrice < p.lastNotified!) {
            await NotificationService.priceDrop(p);
            await Storage.addNotif(AppNotif(
                '📉 ${p.title}\nنزل إلى ${money(p.currentPrice, p.currency)} (هدفك ${money(p.targetPrice, p.currency)})', now));
            p.lastNotified = p.currentPrice;
          }
        } else {
          p.lastNotified = null; // ارتفع السعر → أعد التنبيه عند النزول مجدداً
        }
      } catch (e) {
        err = e.toString().replaceFirst('Exception: ', '');
      }
    }

    // دمج النتائج مع آخر نسخة محفوظة (قد يكون المستخدم حذف منتجاً أو غيّر الهدف أثناء الفحص)
    final fresh = await Storage.loadProducts();
    for (final f in fresh) {
      final u = list.where((e) => e.id == f.id);
      if (u.isEmpty) continue;
      final x = u.first;
      f.currentPrice = x.currentPrice;
      f.lastChecked = x.lastChecked;
      f.history = x.history;
      f.lastNotified = x.lastNotified;
    }
    await Storage.saveProducts(fresh);
    await Storage.saveLastRun(DateTime.now());
    await Storage.saveLastError(err);
    return err;
  }
}

// ---------- خدمة الخلفية على أندرويد (كل 5 دقائق) ----------

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(PriceTaskHandler());
}

class PriceTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await NotificationService.init();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    Monitor.checkAll().then((_) => FlutterForegroundTask.sendDataToMain('updated'));
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {}
}
