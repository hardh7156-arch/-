import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

class AliCreds {
  String appKey, appSecret, trackingId, currency;
  AliCreds({this.appKey = '', this.appSecret = '', this.trackingId = '', this.currency = 'USD'});
  bool get ready => appKey.isNotEmpty && appSecret.isNotEmpty && trackingId.isNotEmpty;
  Map<String, dynamic> toJson() => {'k': appKey, 's': appSecret, 't': trackingId, 'c': currency};
  factory AliCreds.fromJson(Map<String, dynamic> j) => AliCreds(
      appKey: j['k'] ?? '', appSecret: j['s'] ?? '', trackingId: j['t'] ?? '', currency: j['c'] ?? 'USD');
}

class ProductInfo {
  final String productId, title, imageUrl, url, currency;
  final double price;
  final double? rating;
  final int? sold;
  ProductInfo(this.productId, this.title, this.imageUrl, this.url, this.price, this.currency, {this.rating, this.sold});
}

/// يستخدم واجهة AliExpress الرسمية (Affiliate / Open Platform):
/// aliexpress.affiliate.productdetail.get — تحتاج App Key و App Secret و Tracking ID
class AliExpressService {
  static const _gateway = 'https://api-sg.aliexpress.com/sync';

  static String? extractId(String text) {
    final patterns = [
      RegExp(r'/item/(\d{6,})'),
      RegExp(r'(\d{8,})\.html'),
      RegExp(r'productIds?=(\d{6,})'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m != null) return m.group(1);
    }
    return null;
  }

  static String? extractUrl(String text) =>
      RegExp(r'https?://\S+').firstMatch(text)?.group(0);

  /// يتتبّع الروابط المختصرة مثل a.aliexpress.com/_xxxx
  static Future<String> resolve(String url) async {
    var cur = Uri.parse(url);
    final client = http.Client();
    try {
      for (var i = 0; i < 6; i++) {
        final req = http.Request('GET', cur)
          ..followRedirects = false
          ..headers['User-Agent'] = 'Mozilla/5.0 (Linux; Android 13)';
        final res = await client.send(req).timeout(const Duration(seconds: 12));
        final loc = res.headers['location'];
        if (res.statusCode >= 300 && res.statusCode < 400 && loc != null) {
          cur = cur.resolve(loc);
        } else {
          break;
        }
      }
    } finally {
      client.close();
    }
    return cur.toString();
  }

  static String _sign(Map<String, String> params, String secret) {
    final keys = params.keys.toList()..sort();
    final sb = StringBuffer();
    for (final k in keys) {
      sb
        ..write(k)
        ..write(params[k]);
    }
    final mac = Hmac(sha256, utf8.encode(secret));
    return mac.convert(utf8.encode(sb.toString())).toString().toUpperCase();
  }

  static Future<ProductInfo> fetch(String productId, AliCreds c) async {
    final params = <String, String>{
      'app_key': c.appKey,
      'method': 'aliexpress.affiliate.productdetail.get',
      'sign_method': 'sha256',
      'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
      'product_ids': productId,
      'target_currency': c.currency,
      'target_language': 'AR',
      'tracking_id': c.trackingId,
    };
    params['sign'] = _sign(params, c.appSecret);

    final res = await http.post(Uri.parse(_gateway), body: params).timeout(const Duration(seconds: 20));
    final j = jsonDecode(utf8.decode(res.bodyBytes));
    if (j['error_response'] != null) {
      throw Exception(j['error_response']['msg'] ?? 'خطأ من AliExpress');
    }
    final r = j['aliexpress_affiliate_productdetail_get_response']?['resp_result'];
    if (r == null || r['resp_code'].toString() != '200') {
      throw Exception(r?['resp_msg'] ?? 'ردّ غير متوقع من AliExpress');
    }
    final list = r['result']?['products']?['product'] as List?;
    if (list == null || list.isEmpty) throw Exception('المنتج غير متاح في واجهة الشركاء');
    final x = list.first;
    final price = double.tryParse('${x['target_sale_price'] ?? x['target_app_sale_price']}');
    if (price == null) throw Exception('تعذّر قراءة السعر');
    final n = double.tryParse('${x['evaluate_rate'] ?? ''}'.replaceAll('%', ''));
    return ProductInfo(
      productId,
      '${x['product_title'] ?? 'منتج'}',
      '${x['product_main_image_url'] ?? ''}',
      '${x['promotion_link'] ?? x['product_detail_url'] ?? 'https://www.aliexpress.com/item/$productId.html'}',
      price,
      '${x['target_sale_price_currency'] ?? c.currency}',
      rating: n == null ? null : double.parse((n / 20).toStringAsFixed(1)),
      sold: int.tryParse('${x['lastest_volume'] ?? ''}'),
    );
  }
}
