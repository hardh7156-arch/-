import 'package:flutter/material.dart';
import '../models/tracked_product.dart';
import '../theme.dart';
import 'common.dart';

class ProductCard extends StatelessWidget {
  final TrackedProduct p;
  final bool refreshing;
  final VoidCallback onTap, onRefresh, onOpen, onDelete;
  const ProductCard(this.p,
      {super.key, required this.refreshing, required this.onTap, required this.onRefresh, required this.onOpen, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isDown = p.currentPrice < p.initialPrice, isUp = p.currentPrice > p.initialPrice;
    final disc = (((p.currentPrice - p.initialPrice).abs() / p.initialPrice) * 100).toStringAsFixed(0);
    final bg = isDown ? C.greenSoft : isUp ? C.redSoft : C.bg;
    final fg = isDown ? C.green : isUp ? C.red : C.muted;
    final txt = isDown ? '↓$disc%' : isUp ? '↑$disc%' : '─';

    final hist = p.history.length > 14 ? p.history.sublist(p.history.length - 14) : p.history;
    final prices = hist.map((e) => e.price).toList();
    final maxH = prices.reduce((a, b) => a > b ? a : b), minH = prices.reduce((a, b) => a < b ? a : b);

    return Container(
      decoration: cardBox(),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Thumb(p.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  GestureDetector(
                    onTap: onOpen,
                    child: const Text('AliExpress ↗',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: C.orange, decoration: TextDecoration.underline)),
                  ),
                  const SizedBox(height: 2),
                  Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.5)),
                  if (p.rating != null || p.sold != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Row(children: [
                        const Text('★★★★★', style: TextStyle(fontSize: 10, color: C.star)),
                        const SizedBox(width: 5),
                        Text('${p.rating ?? ''}${p.sold != null ? ' · ${p.sold}' : ''}',
                            style: const TextStyle(fontSize: 10, color: C.muted)),
                      ]),
                    ),
                  const SizedBox(height: 5),
                  Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
                    Text(money(p.currentPrice, p.currency), textDirection: TextDirection.ltr, style: inter(18, color: C.blue)),
                    if (isDown || isUp)
                      Text(money(p.initialPrice, p.currency),
                          textDirection: TextDirection.ltr, style: inter(12, w: FontWeight.w400, color: C.muted, deco: TextDecoration.lineThrough)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
                      child: Text(txt, textDirection: TextDirection.ltr, style: inter(11, color: fg)),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
        // رسم مصغّر
        Container(
          height: 26,
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (int i = 0; i < prices.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: FractionallySizedBox(
                    heightFactor: (maxH == minH ? 50 : ((prices[i] - minH) / (maxH - minH)) * 85 + 10) / 100,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 4),
                      decoration: BoxDecoration(
                        color: i == prices.length - 1 ? C.blue : C.blueSoft,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: const BoxDecoration(color: C.bg, border: Border(top: BorderSide(color: C.line, width: 1.5))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: p.reached ? C.green : C.muted, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(p.customTarget != null ? 'تنبيه عند ${money(p.targetPrice, p.currency)}' : 'تنبيه عند ↓${p.threshold}%',
                  style: const TextStyle(fontSize: 11, color: C.text2)),
            ]),
            Row(children: [
              _Act(refreshing ? '⏳ ...' : '🔄 تحديث', refreshing ? null : onRefresh),
              const SizedBox(width: 8),
              _Act('↗ فتح', onOpen),
              const SizedBox(width: 8),
              _Act('🗑', onDelete),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Act extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _Act(this.label, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: C.line, width: 1.5)),
          child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.text2)),
        ),
      );
}
