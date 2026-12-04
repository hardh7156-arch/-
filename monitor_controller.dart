import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../models/tracked_product.dart';
import 'aliexpress_service.dart';
import 'monitor_service.dart';
import 'notification_service.dart';
import 'storage_service.dart';

class MonitorController extends ChangeNotifier {
  List<TrackedProduct> products = [];
  List<AppNotif> notifs = [];
  AliCreds creds = AliCreds();
  DateTime? lastRun;
  String? lastError;
  bool checking = false;
  bool running = false;
  final Set<String> refreshing = {};
  Timer? _timer; // آيفون: فحص كل 5 دقائق أثناء فتح التطبيق

  Future<void> init() async {
    await reload();
    FlutterForegroundTask.addTaskDataCallback((_) => reload());
    await startMonitoring();
  }

  Future<void> reload() async {
    products = await Storage.loadProducts();
    notifs = await Storage.loadNotifs();
    creds = await Storage.loadCreds();
    lastRun = await Storage.loadLastRun();
    lastError = await Storage.loadLastError();
    notifyListeners();
  }

  Future<void> startMonitoring() async {
    if (products.where((p) => p.active).isEmpty) {
      await stopMonitoring();
      return;
    }
    if (Platform.isAndroid) {
      await FlutterForegroundTask.requestNotificationPermission();
      if (!await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.startService(
          serviceId: 256,
          notificationTitle: 'PriceBot يراقب أسعارك',
          notificationText: 'فحص المنتجات كل 5 دقائق',
          callback: startCallback,
        );
      }
    } else {
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(minutes: 5), (_) => checkNow());
    }
    running = true;
    notifyListeners();
  }

  Future<void> stopMonitoring() async {
    _timer?.cancel();
    if (Platform.isAndroid && await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
    running = false;
    notifyListeners();
  }

  Future<void> checkNow() async {
    if (checking) return;
    checking = true;
    notifyListeners();
    await Monitor.checkAll();
    checking = false;
    await reload();
  }

  Future<void> refreshOne(String id) async {
    refreshing.add(id);
    notifyListeners();
    await Monitor.checkAll(onlyId: id);
    refreshing.remove(id);
    await reload();
  }

  Future<void> add(ProductInfo i, int threshold, double? custom) async {
    final list = await Storage.loadProducts();
    list.removeWhere((e) => e.id == i.productId);
    list.insert(
      0,
      TrackedProduct(
        id: i.productId,
        url: i.url,
        title: i.title,
        imageUrl: i.imageUrl,
        currency: i.currency,
        currentPrice: i.price,
        initialPrice: i.price,
        baseline: i.price,
        threshold: threshold,
        customTarget: custom,
        rating: i.rating,
        sold: i.sold,
        lastChecked: DateTime.now(),
        history: [PricePoint(DateTime.now(), i.price)],
      ),
    );
    await Storage.saveProducts(list);
    await reload();
    await startMonitoring();
  }

  Future<void> setThreshold(String id, int threshold, {double? custom}) async {
    final list = await Storage.loadProducts();
    for (final p in list.where((e) => e.id == id)) {
      p.threshold = threshold;
      p.customTarget = custom;
      p.baseline = p.currentPrice;
      p.lastNotified = null;
    }
    await Storage.saveProducts(list);
    await reload();
  }

  Future<void> remove(String id) async {
    final list = await Storage.loadProducts()
      ..removeWhere((e) => e.id == id);
    await Storage.saveProducts(list);
    await reload();
    await startMonitoring();
  }

  Future<void> clearNotifs() async {
    await Storage.saveNotifs([]);
    await reload();
  }

  Future<void> saveCreds(AliCreds c) async {
    await Storage.saveCreds(c);
    await reload();
  }

  Future<void> askNotificationPermission() => NotificationService.requestPermission();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
