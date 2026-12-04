import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tracked_product.dart';
import '../services/aliexpress_service.dart';
import '../services/monitor_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});
  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final link = TextEditingController();
  final custom = TextEditingController();
  Timer? _debounce;
  ProductInfo? info;
  bool loading = false;
  String? error;
  int thr = 5;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void onUrl(String v) {
    _debounce?.cancel();
    setState(() {
      info = null;
      error = null;
    });
    if (v.trim().length < 12) return;
    _debounce = Timer(const Duration(milliseconds: 700), lookup);
  }

  Future<void> lookup() async {
    final m = context.read<MonitorController>();
    if (!m.creds.ready) {
      setState(() => error = 'أضف مفاتيح AliExpress من الإعدادات أولاً');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final text = link.text.trim();
      var id = AliExpressService.extractId(text);
      if (id == null) {
        final u = AliExpressService.extractUrl(text);
        if (u != null) id = AliExpressService.extractId(await AliExpressService.resolve(u));
      }
      if (id == null) throw Exception('لم أجد رقم المنتج في الرابط');
      final i = await AliExpressService.fetch(id, m.creds);
      if (mounted) setState(() => info = i);
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    final c = custom.text.trim().isEmpty ? null : double.tryParse(custom.text.replaceAll(',', '.'));
    if (custom.text.trim().isNotEmpty && (c == null || c <= 0)) {
      setState(() => error = 'أدخل سعراً صحيحاً');
      return;
    }
    final nav = Navigator.of(context);
    final m = context.read<MonitorController>();
    await m.add(info!, thr, c);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'إضافة منتج جديد',
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const _Label('رابط المنتج'),
        TextField(
          controller: link,
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          onChanged: onUrl,
          decoration: const InputDecoration(hintText: 'https://www.aliexpress.com/item/...'),
        ),
        const SizedBox(height: 18),
        if (loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(99)),
                child: LinearProgressIndicator(minHeight: 3, color: C.orange, backgroundColor: C.orangeSoft),
              ),
              SizedBox(height: 6),
              Text('جاري جلب بيانات المنتج...', style: TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text('⚠ $error', style: const TextStyle(color: C.red, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        if (info != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: cardBox(),
            child: Row(children: [
              Thumb(info!.imageUrl, size: 52, emoji: 24, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('AliExpress', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: C.orange)),
                  const SizedBox(height: 3),
                  Text(info!.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.4)),
                  const SizedBox(height: 4),
                  Text(money(info!.price, info!.currency), textDirection: TextDirection.ltr, style: inter(18, color: C.blue)),
                ]),
              ),
            ]),
          ),
          const _Label('أنبّهني عند انخفاض السعر بنسبة'),
          ThresholdChips(value: thr, onChanged: (v) => setState(() => thr = v)),
          const SizedBox(height: 18),
          const _Label('أو حدّد سعراً مباشراً (اختياري)'),
          TextField(
            controller: custom,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(hintText: 'مثال: ${(info!.price * .9).toStringAsFixed(2)}'),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: save, child: const Text('📌 حفظ وبدء المتابعة')),
        ] else if (!loading) ...[
          const SizedBox(height: 12),
          const Center(child: Text('🔗', style: TextStyle(fontSize: 48))),
          const SizedBox(height: 12),
          const Text('الصق رابط أي منتج من AliExpress\nوسنتابع سعره ونرسل لك تنبيهاً عند التخفيض',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: C.muted, height: 1.7)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line, width: 1.5)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('مثال على رابط صحيح:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.text2)),
              const SizedBox(height: 8),
              Text('https://www.aliexpress.com/item/\n1005006123456789.html',
                  textDirection: TextDirection.ltr, style: inter(11, w: FontWeight.w400, color: C.muted)),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _Tile('🔔', 'إشعار فوري', C.green, C.greenSoft)),
            const SizedBox(width: 8),
            Expanded(child: _Tile('📊', 'رسم بياني', C.blue, C.blueSoft)),
          ]),
        ],
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  final String t;
  const _Label(this.t);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.text2)),
      );
}

class _Tile extends StatelessWidget {
  final String icon, text;
  final Color fg, bg;
  const _Tile(this.icon, this.text, this.fg, this.bg);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: fg.withOpacity(.15), width: 1.5)),
        child: Column(children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
        ]),
      );
}
