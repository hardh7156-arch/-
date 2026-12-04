String money(double v, String cur) {
  if (cur == 'USD') return '\$${v.toStringAsFixed(2)}';
  const sym = {'EUR': '€', 'GBP': '£', 'SAR': 'ر.س', 'AED': 'د.إ'};
  return '${v.toStringAsFixed(2)} ${sym[cur] ?? cur}';
}

class PricePoint {
  final DateTime t;
  final double price;
  PricePoint(this.t, this.price);
  Map<String, dynamic> toJson() => {'t': t.toIso8601String(), 'p': price};
  factory PricePoint.fromJson(Map<String, dynamic> j) =>
      PricePoint(DateTime.parse(j['t']), (j['p'] as num).toDouble());
}

class AppNotif {
  final String text;
  final DateTime t;
  AppNotif(this.text, this.t);
  Map<String, dynamic> toJson() => {'x': text, 't': t.toIso8601String()};
  factory AppNotif.fromJson(Map<String, dynamic> j) => AppNotif(j['x'], DateTime.parse(j['t']));
}

class TrackedProduct {
  final String id;
  String url, title, imageUrl, currency;
  double currentPrice, initialPrice;
  double baseline; // السعر وقت ضبط نسبة التنبيه
  int threshold; // نسبة الانخفاض %
  double? customTarget; // سعر محدد يدوياً (اختياري)
  double? rating;
  int? sold;
  double? lastNotified;
  DateTime? lastChecked;
  List<PricePoint> history;
  bool active;

  TrackedProduct({
    required this.id,
    required this.url,
    required this.title,
    required this.imageUrl,
    required this.currency,
    required this.currentPrice,
    required this.initialPrice,
    required this.baseline,
    this.threshold = 10,
    this.customTarget,
    this.rating,
    this.sold,
    this.lastNotified,
    this.lastChecked,
    List<PricePoint>? history,
    this.active = true,
  }) : history = history ?? [];

  /// السعر الذي يُرسل عنده الإشعار
  double get targetPrice => customTarget ?? baseline * (1 - threshold / 100);
  bool get reached => currentPrice <= targetPrice;
  double get minPrice => history.isEmpty ? currentPrice : history.map((e) => e.price).reduce((a, b) => a < b ? a : b);
  double get maxPrice => history.isEmpty ? currentPrice : history.map((e) => e.price).reduce((a, b) => a > b ? a : b);

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'title': title,
        'img': imageUrl,
        'cur': currency,
        'now': currentPrice,
        'init': initialPrice,
        'base': baseline,
        'thr': threshold,
        'ct': customTarget,
        'rate': rating,
        'sold': sold,
        'notified': lastNotified,
        'checked': lastChecked?.toIso8601String(),
        'history': history.map((e) => e.toJson()).toList(),
        'active': active,
      };

  factory TrackedProduct.fromJson(Map<String, dynamic> j) => TrackedProduct(
        id: j['id'],
        url: j['url'],
        title: j['title'],
        imageUrl: j['img'] ?? '',
        currency: j['cur'] ?? 'USD',
        currentPrice: (j['now'] as num).toDouble(),
        initialPrice: (j['init'] as num).toDouble(),
        baseline: ((j['base'] ?? j['init']) as num).toDouble(),
        threshold: (j['thr'] as num?)?.toInt() ?? 10,
        customTarget: (j['ct'] as num?)?.toDouble(),
        rating: (j['rate'] as num?)?.toDouble(),
        sold: (j['sold'] as num?)?.toInt(),
        lastNotified: (j['notified'] as num?)?.toDouble(),
        lastChecked: j['checked'] == null ? null : DateTime.parse(j['checked']),
        history: ((j['history'] ?? []) as List).map((e) => PricePoint.fromJson(Map<String, dynamic>.from(e))).toList(),
        active: j['active'] ?? true,
      );
}
