import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tracked_product.dart';
import 'aliexpress_service.dart';

/// يُستدعى من الواجهة ومن خدمة الخلفية (عزلة مختلفة) لذلك نعمل reload قبل كل قراءة
class Storage {
  static Future<SharedPreferences> _p() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p;
  }

  static Future<List<TrackedProduct>> loadProducts() async {
    final raw = (await _p()).getString('products');
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => TrackedProduct.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<void> saveProducts(List<TrackedProduct> l) async =>
      (await _p()).setString('products', jsonEncode(l.map((e) => e.toJson()).toList()));

  static Future<AliCreds> loadCreds() async {
    final raw = (await _p()).getString('creds');
    return raw == null ? AliCreds() : AliCreds.fromJson(jsonDecode(raw));
  }

  static Future<void> saveCreds(AliCreds c) async => (await _p()).setString('creds', jsonEncode(c.toJson()));

  static Future<DateTime?> loadLastRun() async {
    final s = (await _p()).getString('lastRun');
    return s == null ? null : DateTime.tryParse(s);
  }

  static Future<void> saveLastRun(DateTime t) async => (await _p()).setString('lastRun', t.toIso8601String());

  static Future<String?> loadLastError() async => (await _p()).getString('lastError');
  static Future<void> saveLastError(String? e) async {
    final p = await _p();
    e == null ? p.remove('lastError') : p.setString('lastError', e);
  }

  static Future<List<AppNotif>> loadNotifs() async {
    final raw = (await _p()).getString('notifs');
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => AppNotif.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<void> saveNotifs(List<AppNotif> l) async =>
      (await _p()).setString('notifs', jsonEncode(l.map((e) => e.toJson()).toList()));

  static Future<void> addNotif(AppNotif n) async {
    final l = await loadNotifs();
    l.insert(0, n);
    if (l.length > 20) l.removeLast();
    await saveNotifs(l);
  }
}
