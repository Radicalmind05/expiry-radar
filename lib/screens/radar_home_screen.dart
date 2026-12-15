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
    final left = i.expiryAt.difference(DateTime.now());
    final color = Color(left.inHours < 24 ? 0xFFDC2626 : left.inDays < 5 ? 0xFFD97706 : 0xFF059669);
    final big = left.isNegative ? '!' : left.inHours < 48 ? '${left.inHours}h' : '${left.inDays}d';
    return Dismissible(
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
      child: ListTile(
        onTap: () => details(i),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: SizedBox(width: 64, child: Text(big,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color))),
        title: Text(i.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${left.isNegative ? 'Expired' : 'Expires'} '
            '${DateFormat(Prefs.dmy ? 'd MMM, h:mm a' : 'MMM d, h:mm a').format(i.expiryAt)}'),
        trailing: i.cancelUrl == null ? null : TextButton(
            onPressed: () => launchUrl(Uri.parse(i.cancelUrl!),
                mode: LaunchMode.externalApplication),
            child: const Text('Cancel plan')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = items.where(matches).toList();
    final urgent = items.where((i) => i.expiryAt.difference(DateTime.now()).inHours < 48).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Expiry Radar'), actions: [
        IconButton(tooltip: 'Vault', icon: const Icon(Icons.savings_outlined),
            onPressed: () => open(const VaultScreen())),
        IconButton(tooltip: 'Settings', icon: const Icon(Icons.tune),
            onPressed: () => open(const SetupScreen())),
      ]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$urgent', style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(width: 12),
            const Expanded(child: Text('due within 48 hours')),
            Text('${Prefs.currency}${saved.toStringAsFixed(0)} saved',
                style: Theme.of(context).textTheme.titleMedium),
          ]),
        ),
        Wrap(spacing: 8, children: [
          for (final f in ['All', 'Groceries', 'Trials & subs', 'Warranties'])
            ChoiceChip(label: Text(f), selected: f == filter,
                onSelected: (_) => setState(() => filter = f)),
        ]),
        Expanded(child: shown.isEmpty
            ? const Center(child: Text('Nothing on the radar. Tap Add to track something.'))
            : ListView(padding: const EdgeInsets.only(bottom: 88),
                children: shown.map(card).toList())),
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
