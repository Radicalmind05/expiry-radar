import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../data/seed_food_baselines.dart';
import '../services/preferences_service.dart';
import '../services/receipts.dart';
import '../widgets/edit_item_dialog.dart';
import '../widgets/supporter_tip_dialog.dart';
import 'onboarding_screen.dart';
import 'vault_stats_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/database_helper.dart';
import '../models/expiry_item.dart';
import '../services/notification_service.dart';
import '../widgets/quick_add_bottom_sheet.dart';

class RadarHomeScreen extends StatefulWidget {
  const RadarHomeScreen({super.key});
  @override
  State<RadarHomeScreen> createState() => _HomeState();
}

class _HomeState extends State<RadarHomeScreen> {
  List<ExpiryItem> items = [];
  double saved = 0;
  String filter = 'All';
  Timer? tick;

  @override
  void initState() {
    super.initState();
    load();
    tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    tick?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final list = await Db.active();
    final total = await Db.saved();
    if (mounted) setState(() { items = list; saved = total; });
  }

  Future<void> close(ExpiryItem i, String status) async {
    setState(() => items.remove(i));
    await Db.setStatus(i.id, status);
    await Notifications.cancel(i);
    await load();
    if (status == 'completed') {
      final wins = (Prefs.p.getInt('wins') ?? 0) + 1;
      await Prefs.p.setInt('wins', wins);
      if ([3, 12, 40].contains(wins) && mounted) {
        showDialog(context: context, builder: (_) => const TipDialog());
      }
    }
  }

  Future<void> open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    await load();
  }

  void toast(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> defer(ExpiryItem i) async {
    if (i.isFood && i.storage != 'freezer' && !Prefs.noFridge) {
      final hours = foods.where((f) => f.name == i.title).firstOrNull?.freezer ?? 720;
      final moved = ExpiryItem.fromMap({...i.toMap(), 'storage_location': 'freezer',
          'added_at': DateTime.now().millisecondsSinceEpoch,
          'expiry_at': DateTime.now().add(Duration(hours: hours)).millisecondsSinceEpoch});
      await Notifications.cancel(i);
      await Db.save(moved);
      await Notifications.schedule(moved);
      toast('${i.title} moved to freezer');
      await load();
    } else {
      await Notifications.snooze(i);
      toast('Will remind you in 24 hours');
    }
  }

  Future<void> edit(ExpiryItem i) async {
    final r = await showDialog<ExpiryItem>(context: context, builder: (_) => EditItemDialog(item: i));
    if (r == null) return;
    await Notifications.cancel(i);
    await Db.save(r);
    await Notifications.schedule(r);
    await load();
  }

  void details(ExpiryItem i) => showModalBottomSheet(context: context, builder: (sheet) {
        Widget action(String label, Future<void> Function() run) => ListTile(
            title: Text(label), onTap: () { Navigator.pop(sheet); run(); });
        return SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(i.title, style: Theme.of(context).textTheme.titleLarge)),
          if (i.imagePath != null) action('View receipt', () async => showReceipt(context, i.imagePath!)),
          action('Edit name or date', () => edit(i)),
          action('Attach photo from gallery', () async {
            final p = await captureReceipt(ImageSource.gallery);
            if (p == null) return;
            await Db.save(ExpiryItem.fromMap({...i.toMap(), 'image_path': p}));
            await load();
          }),
          action('Mark used or cancelled', () => close(i, 'completed')),
          action('Mark wasted or remove', () => close(i, 'expired_wasted')),
        ]));
      });

  bool matches(ExpiryItem i) => switch (filter) {
        'Groceries' => i.isFood,
        'Trials & subs' => i.category == 'subscription',
        'Warranties' => i.category == 'warranty',
        _ => true
      };

  Widget card(ExpiryItem i) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final left = i.expiryAt.difference(DateTime.now());
    final color = Color(left.inHours < 24 ? 0xFFDC2626 : left.inDays < 5 ? 0xFFD97706 : 0xFF059669);
    final big = left.isNegative ? '!' : left.inMinutes < 60 ? '${left.inMinutes}m'
        : left.inHours < 48 ? '${left.inHours}h' : '${left.inDays}d';
    final total = i.expiryAt.difference(i.addedAt).inMinutes;
    final used = DateTime.now().difference(i.addedAt).inMinutes;
    final progress = total <= 0 ? 1.0 : (used / total).clamp(0.0, 1.0);
    final icon = i.isFood ? Icons.restaurant : i.category == 'subscription'
        ? Icons.autorenew : Icons.verified_user_outlined;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Dismissible(
          key: ValueKey(i.id),
          background: Container(color: const Color(0xFF059669), alignment: Alignment.centerLeft,
              padding: const EdgeInsets.all(24), child: const Icon(Icons.check, color: Colors.white)),
          secondaryBackground: Container(color: const Color(0xFF164E63), alignment: Alignment.centerRight,
              padding: const EdgeInsets.all(24), child: const Icon(Icons.ac_unit, color: Colors.white)),
          confirmDismiss: (d) async {
            if (d == DismissDirection.startToEnd) return true;
            await defer(i);
            return false;
          },
          onDismissed: (_) => close(i, 'completed'),
          child: Material(
            color: cs.surfaceContainerLow,
            child: InkWell(
              onTap: () => details(i),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  Row(children: [
                    Container(width: 60, height: 60, alignment: Alignment.center,
                        decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(18)),
                        child: Text(big, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color))),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(icon, size: 14, color: cs.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Flexible(child: Text('${left.isNegative ? 'Expired' : 'Expires'} '
                            '${DateFormat(Prefs.dmy ? 'd MMM, h:mm a' : 'MMM d, h:mm a').format(i.expiryAt)}',
                            style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))),
                      ]),
                    ])),
                    if (i.cancelUrl != null)
                      FilledButton.tonal(
                          onPressed: () => launchUrl(Uri.parse(i.cancelUrl!), mode: LaunchMode.externalApplication),
                          child: const Text('Cancel plan')),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: progress, minHeight: 6,
                          color: color, backgroundColor: color.withAlpha(30))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shown = items.where(matches).toList();
    final urgent = items.where((i) => i.expiryAt.difference(DateTime.now()).inHours < 48).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Expiry Radar'), actions: [
        IconButton(tooltip: 'Vault', icon: const Icon(Icons.savings_outlined),
            onPressed: () => open(const VaultScreen())),
        IconButton(tooltip: 'Settings', icon: const Icon(Icons.tune),
            onPressed: () => open(const SetupScreen())),
      ]),
      body: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(28)),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Due within 48 hours', style: text.bodyMedium?.copyWith(color: cs.onPrimaryContainer)),
              Text('$urgent', style: text.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
            ]),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: cs.surface.withAlpha(190), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.savings_outlined, size: 18),
                const SizedBox(width: 6),
                Text('${Prefs.currency}${saved.toStringAsFixed(0)} saved',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            for (final f in ['All', 'Groceries', 'Trials & subs', 'Warranties'])
              Padding(padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(f), selected: f == filter,
                      onSelected: (_) => setState(() => filter = f))),
          ]),
        ),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          Padding(padding: const EdgeInsets.all(48), child: Column(children: [
            Icon(Icons.radar, size: 64, color: cs.outline),
            const SizedBox(height: 12),
            const Text('All clear. Tap Add to track something.', textAlign: TextAlign.center),
          ]))
        else
          ...shown.map(card),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add'),
        onPressed: () async {
          await showModalBottomSheet(context: context, isScrollControlled: true,
              builder: (_) => QuickAddSheet(noFridge: Prefs.noFridge, warm: Prefs.warm));
          await load();
        },
      ),
    );
  }
}
