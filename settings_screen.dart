import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/aliexpress_service.dart';
import '../services/monitor_controller.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController key, secret, tracking;
  String currency = 'USD';

  @override
  void initState() {
    super.initState();
    final c = context.read<MonitorController>().creds;
    key = TextEditingController(text: c.appKey);
    secret = TextEditingController(text: c.appSecret);
    tracking = TextEditingController(text: c.trackingId);
    currency = c.currency;
  }

  @override
  Widget build(BuildContext context) {
    final m = context.read<MonitorController>();
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.link_rounded, color: C.orange),
              SizedBox(width: 8),
              Text('الربط مع علي إكسبرس', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
            const SizedBox(height: 6),
            const Text('أنشئ تطبيقاً في portals.aliexpress.com وفعّل Affiliate API ثم الصق المفاتيح هنا.',
                style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.5)),
            const SizedBox(height: 14),
            TextField(controller: key, decoration: const InputDecoration(labelText: 'App Key')),
            const SizedBox(height: 10),
            TextField(controller: secret, obscureText: true, decoration: const InputDecoration(labelText: 'App Secret')),
            const SizedBox(height: 10),
            TextField(controller: tracking, decoration: const InputDecoration(labelText: 'Tracking ID')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: currency,
              decoration: const InputDecoration(labelText: 'العملة'),
              items: const ['USD', 'EUR', 'GBP', 'SAR', 'AED'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => currency = v ?? 'USD'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                await m.saveCreds(AliCreds(
                    appKey: key.text.trim(), appSecret: secret.text.trim(), trackingId: tracking.text.trim(), currency: currency));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحفظ')));
                  Navigator.pop(context);
                }
              },
              child: const Text('حفظ'),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('الإشعارات والمراقبة', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_active_outlined, color: C.orange),
              title: const Text('السماح بالإشعارات'),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: m.askNotificationPermission,
            ),
            const Text(
              'على أندرويد: تعمل المراقبة كخدمة أمامية كل 5 دقائق. يُفضّل استثناء التطبيق من توفير البطارية.\n'
              'على آيفون: يفحص كل 5 دقائق أثناء فتح التطبيق فقط (قيد من آبل).',
              style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.6),
            ),
          ]),
        ),
      ]),
    );
  }
}
