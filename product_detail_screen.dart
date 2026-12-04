import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/tracked_product.dart';
import '../services/monitor_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ProductDetailScreen extends StatelessWidget {
  final String id;
  const ProductDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final m = context.watch<MonitorController>();
    final found = m.products.where((e) => e.id == id);
    if (found.isEmpty) return const Scaffold(backgroundColor: Colors.white);
    final p = found.first;

    final minH = p.minPrice, maxH = p.maxPrice;
    final saved = (p.initialPrice - p.currentPrice).clamp(0, double.infinity).toDouble();
    final disc = p.initialPrice == 0 ? 0 : (p.initialPrice - p.currentPrice) / p.initialPrice * 100;
    final hist = p.history.length > 7 ? p.history.sublist(p.history.length - 7) : p.history;
    final fmt = DateFormat('d/M', 'ar');
    final today = DateTime.now();

    return SheetScaffold(
      title: 'تفاصيل المنتج',
      child: ListView(padding: EdgeInsets.zero, children: [
        // البطل
        Container(
          height: 190,
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [C.orangeSoft, C.blueSoft], begin: Alignment.topRight, end: Alignment.bottomLeft)),
          alignment: Alignment.center,
          child: p.imageUrl.isEmpty
              ? const Text('🛍️', style: TextStyle(fontSize: 80))
              : Image.network(p.imageUrl, height: 190, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Text('🛍️', style: TextStyle(fontSize: 80))),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(p.url), mode: LaunchMode.externalApplication),
              child: const Text('AliExpress ↗', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.orange, decoration: TextDecoration.underline)),
            ),
            const SizedBox(height: 3),
            Text(p.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.5)),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(money(p.currentPrice, p.currency), textDirection: TextDirection.ltr, style: inter(28, color: C.blue)),
              const SizedBox(width: 10),
              if (p.currentPrice != p.initialPrice)
                Text(money(p.initialPrice, p.currency), textDirection: TextDirection.ltr, style: inter(14, w: FontWeight.w400, color: C.muted, deco: TextDecoration.lineThrough)),
            ]),
            const SizedBox(height: 5),
            if (saved > 0)
              _Pill('💰 وفّرت ${money(saved, p.currency)} (${disc.abs().toStringAsFixed(0)}%)', C.green, C.greenSoft)
            else if (p.currentPrice > p.initialPrice)
              _Pill('↑ ارتفع ${money(p.currentPrice - p.initialPrice, p.currency)}', C.red, C.redSoft),
            const SizedBox(height: 18),

            // الرسم
            const _Lbl('تاريخ السعر'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line, width: 1.5)),
              child: Column(children: [
                SizedBox(
                  height: 68,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    for (int i = 0; i < hist.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FractionallySizedBox(
                            heightFactor: (maxH == minH ? 50 : ((hist[i].price - minH) / (maxH - minH)) * 85 + 10) / 100,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 6),
                              decoration: BoxDecoration(
                                color: i == hist.length - 1
                                    ? C.blue
                                    : hist[i].price == minH
                                        ? C.green
                                        : hist[i].price == maxH
                                            ? C.redSoft
                                            : C.blueSoft,
                                border: hist[i].price == maxH && i != hist.length - 1 ? Border.all(color: C.red, width: 1.5) : null,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (int i = 0; i < hist.length; i++)
                    Text(i == hist.length - 1 && hist[i].t.day == today.day ? 'اليوم' : fmt.format(hist[i].t), style: inter(9, w: FontWeight.w400, color: C.muted)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  _Leg(C.blue, 'الحالي'),
                  const SizedBox(width: 12),
                  _Leg(C.green, 'الأدنى ${money(minH, p.currency)}'),
                  const SizedBox(width: 12),
                  _Leg(C.redSoft, 'الأعلى ${money(maxH, p.currency)}', border: C.red),
                ]),
              ]),
            ),
            const SizedBox(height: 18),

            // الشبكة
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.3,
              children: [
                _Info('السعر الحالي', money(p.currentPrice, p.currency), C.blue),
                _Info('عند الإضافة', money(p.initialPrice, p.currency), C.orange),
                _Info('أدنى سعر', money(minH, p.currency), C.green),
                _Info('أعلى سعر', money(maxH, p.currency), C.red),
              ],
            ),
            const SizedBox(height: 18),

            const _Lbl('تعديل نسبة التنبيه'),
            ThresholdChips(small: true, value: p.customTarget == null ? p.threshold : -1, onChanged: (v) => m.setThreshold(p.id, v)),
            const SizedBox(height: 18),

            Row(children: [
              Expanded(
                child: _Btn(m.refreshing.contains(p.id) ? '⏳ ...' : '🔄 تحديث', C.blueSoft, C.blue, border: C.blue.withOpacity(.2),
                    onTap: m.refreshing.contains(p.id) ? null : () => m.refreshOne(p.id)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Btn('↗ مشاركة', C.bg, C.ink, border: C.line, onTap: () async {
                  await Clipboard.setData(ClipboardData(
                      text: '📉 وجدت تخفيضاً!\n${p.title}\nالسعر: ${money(p.currentPrice, p.currency)} (كان ${money(p.initialPrice, p.currency)})\n\nعبر PriceBot\n${p.url}'));
                  if (context.mounted) toast(context, '📋 تم نسخ التفاصيل');
                }),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: _Btn('فتح في AliExpress ↗', C.orange, Colors.white,
                    shadow: true, onTap: () => launchUrl(Uri.parse(p.url), mode: LaunchMode.externalApplication)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Btn('🗑 حذف', C.redSoft, C.red, border: C.red.withOpacity(.2), onTap: () async {
                  final nav = Navigator.of(context);
                  if (await confirmDelete(context)) {
                    await m.remove(p.id);
                    nav.pop();
                  }
                }),
              ),
            ]),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line, width: 1.5)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('🔔 إعدادات التنبيه', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.text2)),
                const SizedBox(height: 8),
                const Text('سيتم إرسال إشعار فوري عندما ينخفض السعر إلى', style: TextStyle(fontSize: 13, color: C.muted)),
                Text(money(p.targetPrice, p.currency), textDirection: TextDirection.ltr, style: inter(16, color: C.orange)),
                Text(p.customTarget != null ? '(سعر حددته يدوياً)' : '(انخفاض ${p.threshold}% عن السعر وقت الضبط)',
                    style: const TextStyle(fontSize: 13, color: C.muted)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  final String t;
  final Color fg, bg;
  const _Pill(this.t, this.fg, this.bg);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
      );
}

class _Lbl extends StatelessWidget {
  final String t;
  const _Lbl(this.t);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.text2)),
      );
}

class _Leg extends StatelessWidget {
  final Color c;
  final String t;
  final Color? border;
  const _Leg(this.c, this.t, {this.border});
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: border == null ? null : Border.all(color: border!))),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 10, color: C.text2)),
      ]);
}

class _Info extends StatelessWidget {
  final String l, v;
  final Color c;
  const _Info(this.l, this.v, this.c);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line, width: 1.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(l, style: const TextStyle(fontSize: 11, color: C.muted)),
          const SizedBox(height: 4),
          Text(v, textDirection: TextDirection.ltr, style: inter(16, color: c)),
        ]),
      );
}

class _Btn extends StatelessWidget {
  final String t;
  final Color bg, fg;
  final Color? border;
  final bool shadow;
  final VoidCallback? onTap;
  const _Btn(this.t, this.bg, this.fg, {this.border, this.shadow = false, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: border == null ? null : Border.all(color: border!, width: 1.5),
            boxShadow: shadow ? [BoxShadow(color: C.orange.withOpacity(.2), blurRadius: 12, offset: const Offset(0, 4))] : null,
          ),
          child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
        ),
      );
}
