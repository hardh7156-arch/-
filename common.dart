import 'package:flutter/material.dart';
import '../theme.dart';

String ago(DateTime? t) {
  if (t == null) return 'لم يتم بعد';
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 60) return 'الآن';
  if (d.inMinutes < 60) return 'قبل ${d.inMinutes} د';
  if (d.inHours < 24) return 'قبل ${d.inHours} س';
  return 'قبل ${d.inDays} يوم';
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, textAlign: TextAlign.center),
      margin: const EdgeInsets.fromLTRB(32, 0, 32, 108),
      duration: const Duration(seconds: 2),
    ));
}

Route<T> slideUp<T>(Widget page) => PageRouteBuilder<T>(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );

/// صورة المنتج (أو 🛍️ إن لم تتوفر)
class Thumb extends StatelessWidget {
  final String url;
  final double size, emoji, radius;
  const Thumb(this.url, {super.key, this.size = 68, this.emoji = 30, this.radius = 12});

  @override
  Widget build(BuildContext context) {
    final fallback = Center(child: Text('🛍️', style: TextStyle(fontSize: emoji)));
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: C.line),
      ),
      child: url.isEmpty
          ? fallback
          : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
    );
  }
}

/// غلاف الشاشات المنبثقة (مقبض + عنوان + زر إغلاق)
class SheetScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  const SheetScaffold({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(99)),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line, width: 1.5))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: C.bg, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Text('✕', style: TextStyle(fontSize: 15, color: C.text2)),
                ),
              ),
            ]),
          ),
          Expanded(child: child),
        ]),
      ),
    );
  }
}

Future<bool> confirmDelete(BuildContext context) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('🗑️ حذف المنتج', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('هل تريد إيقاف متابعة هذا المنتج؟ لن تستلم إشعارات بعد الآن.',
            style: TextStyle(fontSize: 14, color: C.muted, height: 1.6)),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.bg, foregroundColor: C.ink, minimumSize: const Size.fromHeight(50)),
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء', style: TextStyle(fontSize: 15)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size.fromHeight(50)),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('حذف', style: TextStyle(fontSize: 15)),
            ),
          ),
        ]),
      ]),
    ),
  );
  return r == true;
}

/// شرائح النسبة 5% … 50%
class ThresholdChips extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final bool small;
  const ThresholdChips({super.key, required this.value, required this.onChanged, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final t in const [5, 10, 15, 20, 30, 50])
        GestureDetector(
          onTap: () => onChanged(t),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: small ? 12 : 14, vertical: small ? 6 : 8),
            decoration: BoxDecoration(
              color: value == t ? C.orangeSoft : Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: value == t ? C.orange : C.line, width: 1.5),
            ),
            child: Text('$t%', style: inter(small ? 12 : 13, w: FontWeight.w700, color: value == t ? C.orange : C.text2)),
          ),
        ),
    ]);
  }
}
