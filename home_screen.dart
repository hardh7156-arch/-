import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/tracked_product.dart';
import '../services/monitor_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  String filter = 'الكل';
  String q = '';
  bool panel = false;

  static const chips = [
    ['الكل', 'الكل'],
    ['🔥 تخفيض', 'تخفيض'],
    ['ثابت', 'ثابت'],
    ['↑ ارتفع', 'ارتفع'],
    ['🎯 وصل للهدف', 'هدف'],
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) context.read<MonitorController>().reload();
  }

  List<TrackedProduct> _filtered(List<TrackedProduct> all) => all.where((p) {
        if (q.isNotEmpty && !p.title.toLowerCase().contains(q.toLowerCase())) return false;
        switch (filter) {
          case 'تخفيض':
            return p.currentPrice < p.initialPrice;
          case 'ثابت':
            return p.currentPrice == p.initialPrice;
          case 'ارتفع':
            return p.currentPrice > p.initialPrice;
          case 'هدف':
            return p.reached;
          default:
            return true;
        }
      }).toList();

  Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> _refreshAll(MonitorController m) async {
    if (m.products.isEmpty) {
      toast(context, 'لا توجد منتجات للتحديث');
      return;
    }
    await m.checkNow();
    if (mounted) toast(context, m.lastError != null ? '⚠ ${m.lastError}' : '✅ تم تحديث الأسعار');
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<MonitorController>();
    final list = _filtered(m.products);
    final drops = m.products.where((p) => p.currentPrice < p.initialPrice).length;
    final saved = m.products.fold<double>(0, (s, p) => s + (p.initialPrice - p.currentPrice).clamp(0, double.infinity));

    return Scaffold(
      backgroundColor: C.bg,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          boxShadow: [BoxShadow(color: C.orange.withOpacity(.35), blurRadius: 24, offset: const Offset(0, 4))],
        ),
        child: FloatingActionButton.extended(
          elevation: 0,
          backgroundColor: C.orange,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          onPressed: () => Navigator.push(context, slideUp(const AddProductScreen())),
          label: const Text('＋ إضافة منتج', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ),
      ),
      body: Stack(children: [
        Column(children: [
          _Header(
            hasNotif: m.notifs.isNotEmpty,
            checking: m.checking,
            onBell: () => setState(() => panel = !panel),
            onRefresh: () => _refreshAll(m),
            onSettings: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          Expanded(
            child: RefreshIndicator(
              color: C.orange,
              onRefresh: () => _refreshAll(m),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 130),
                children: [
                  Row(children: [
                    Expanded(child: _Stat('📦', '${m.products.length}', 'منتج متابَع', C.orange, () => setState(() => filter = 'الكل'))),
                    const SizedBox(width: 10),
                    Expanded(child: _Stat('🔥', '$drops', 'تخفيض نشط', C.green, () => setState(() => filter = 'تخفيض'))),
                    const SizedBox(width: 10),
                    Expanded(child: _Stat('💰', '\$${saved.toStringAsFixed(0)}', 'وفّرت', C.blue, null)),
                  ]),
                  if (!m.creds.ready)
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                      child: Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: C.orangeSoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.orange.withOpacity(.3), width: 1.5)),
                        child: const Row(children: [
                          Text('🔑', style: TextStyle(fontSize: 18)),
                          SizedBox(width: 10),
                          Expanded(child: Text('أضف مفاتيح AliExpress من الإعدادات ليبدأ التتبّع', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700))),
                        ]),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => q = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن منتج...',
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: const Padding(padding: EdgeInsets.all(12), child: Text('🔍', style: TextStyle(fontSize: 16))),
                      suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 20),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final c in chips)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => filter = c[1]),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: filter == c[1] ? C.orange : Colors.white,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: filter == c[1] ? C.orange : C.line, width: 1.5),
                              ),
                              child: Text(c[0], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: filter == c[1] ? Colors.white : C.text2)),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    _Empty(searching: q.isNotEmpty, onAdd: () => Navigator.push(context, slideUp(const AddProductScreen())))
                  else
                    for (final p in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ProductCard(
                          p,
                          refreshing: m.refreshing.contains(p.id),
                          onTap: () => Navigator.push(context, slideUp(ProductDetailScreen(id: p.id))),
                          onRefresh: () async {
                            await m.refreshOne(p.id);
                            if (mounted) toast(context, m.lastError != null ? '⚠ ${m.lastError}' : '✅ تم التحديث');
                          },
                          onOpen: () => _open(p.url),
                          onDelete: () async {
                            if (await confirmDelete(context)) {
                              await m.remove(p.id);
                              if (mounted) toast(context, '🗑️ تم حذف المنتج');
                            }
                          },
                        ),
                      ),
                ],
              ),
            ),
          ),
        ]),
        // لوحة الإشعارات
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !panel,
            child: AnimatedSlide(
              offset: panel ? Offset.zero : const Offset(0, -1.05),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: _NotifPanel(m, () => setState(() => panel = false)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  final bool hasNotif, checking;
  final VoidCallback onBell, onRefresh, onSettings;
  const _Header({required this.hasNotif, required this.checking, required this.onBell, required this.onRefresh, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(.95), border: const Border(bottom: BorderSide(color: C.line))),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: C.orange, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: const Text('📉', style: TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text.rich(TextSpan(style: inter(17, w: FontWeight.w900), children: const [
              TextSpan(text: 'Price'),
              TextSpan(text: 'Bot', style: TextStyle(color: C.orange)),
            ])),
          ),
        ]),
        Row(children: [
          _IconBtn(onBell, dot: hasNotif, child: const Text('🔔', style: TextStyle(fontSize: 16))),
          const SizedBox(width: 8),
          _IconBtn(onRefresh,
              child: checking
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: C.orange))
                  : const Text('🔄', style: TextStyle(fontSize: 16))),
          const SizedBox(width: 8),
          _IconBtn(onSettings, child: const Text('⚙️', style: TextStyle(fontSize: 16))),
        ]),
      ]),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool dot;
  const _IconBtn(this.onTap, {required this.child, this.dot = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line, width: 1.5)),
          child: Stack(alignment: Alignment.center, children: [
            child,
            if (dot)
              Positioned(
                top: 5,
                right: 5,
                child: Container(width: 8, height: 8, decoration: BoxDecoration(color: C.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
              ),
          ]),
        ),
      );
}

class _Stat extends StatelessWidget {
  final String icon, value, label;
  final Color color;
  final VoidCallback? onTap;
  const _Stat(this.icon, this.value, this.label, this.color, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: cardBox(r: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 3),
            Text(value, textDirection: TextDirection.ltr, style: inter(20, color: color)),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 10, color: C.muted, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

class _NotifPanel extends StatelessWidget {
  final MonitorController m;
  final VoidCallback onClose;
  const _NotifPanel(this.m, this.onClose);
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 12,
      shadowColor: const Color(0x33000000),
      child: Container(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 20),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line, width: 1.5))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('الإشعارات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Row(children: [
              GestureDetector(
                onTap: m.clearNotifs,
                child: const Text('مسح الكل', style: TextStyle(fontSize: 12, color: C.orange, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 12),
              GestureDetector(onTap: onClose, child: const Text('✕', style: TextStyle(fontSize: 20, color: C.text2))),
            ]),
          ]),
          const SizedBox(height: 10),
          if (m.notifs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('لا توجد إشعارات', style: TextStyle(color: C.muted, fontSize: 14))),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView(shrinkWrap: true, children: [
                for (final n in m.notifs)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('🔔', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(n.text, style: const TextStyle(fontSize: 13, height: 1.5)),
                          const SizedBox(height: 3),
                          Text(ago(n.t), style: const TextStyle(fontSize: 11, color: C.muted)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final bool searching;
  final VoidCallback onAdd;
  const _Empty({required this.searching, required this.onAdd});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
        child: Column(children: [
          Text(searching ? '🔍' : '📦', style: const TextStyle(fontSize: 52)),
          const SizedBox(height: 12),
          Text(searching ? 'لا توجد نتائج' : 'لا توجد منتجات بعد', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text(searching ? 'جرّب كلمة بحث مختلفة' : 'اضغط ＋ لإضافة أول منتج تريد متابعته',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: C.muted, height: 1.6)),
          if (!searching) ...[
            const SizedBox(height: 16),
            FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(160, 46)), onPressed: onAdd, child: const Text('إضافة منتج', style: TextStyle(fontSize: 14))),
          ],
        ]),
      );
}
