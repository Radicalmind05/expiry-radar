import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../services/preferences_service.dart';
import '../services/receipts.dart';
import 'barcode_ocr_scanner_modal.dart';
import '../data/database_helper.dart';
import '../data/seed_food_baselines.dart';
import '../data/seed_service_presets.dart';
import '../models/expiry_item.dart';
import '../services/notification_service.dart';

class QuickAddSheet extends StatefulWidget {
  final bool noFridge, warm;
  const QuickAddSheet({super.key, required this.noFridge, required this.warm});
  @override
  State<QuickAddSheet> createState() => _QuickAddState();
}

class _QuickAddState extends State<QuickAddSheet> {
  late String where = widget.noFridge ? room : 'fridge';
  String get room => widget.warm ? 'room_warm' : 'room_cool';
  final name = TextEditingController(), value = TextEditingController();

  String? photo, barcode;
  List<DateTime> dates = [];

  Future<void> attempt(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) {
        showDialog(context: context, builder: (_) => const AlertDialog(
            content: Text('Could not use the camera. Check permissions, or add the item by hand.')));
      }
    }
  }

  Widget scanTab() => chips([
        ActionChip(label: const Text('Scan barcode'), onPressed: () => attempt(() async {
          final code = await scanBarcode(context);
          if (code == null) return;
          final found = await lookupProduct(code);
          if (!mounted) return;
          setState(() {
            barcode = code;
            if (found != null) name.text = found;
          });
        })),
        ActionChip(label: const Text('Read expiry date'), onPressed: () => attempt(() async {
          final found = await readExpiryDates();
          if (mounted) setState(() => dates = found);
        })),
        const SizedBox(width: double.infinity, child: Text('Then tap when it expires:')),
        for (final d in dates)
          ActionChip(label: Text(DateFormat(Prefs.dmy ? 'd MMM y' : 'MMM d, y').format(d)),
              onPressed: () => add('Packaged item', 'packaged_food', d.difference(DateTime.now()))),
        for (final o in const {'+7d': 7, '+1m': 30, '+3m': 91, '+6m': 182, '+1y': 365}.entries)
          ActionChip(label: Text(o.key),
              onPressed: () => add('Packaged item', 'packaged_food', Duration(days: o.value))),
      ]);

  @override
  void dispose() {
    name.dispose();
    value.dispose();
    super.dispose();
  }

  Future<void> add(String title, String category, Duration life,
      {String? storage, String? url}) async {
    final now = DateTime.now();
    final r = Random();
    final item = ExpiryItem(
        id: const Uuid().v4(),
        title: name.text.trim().isEmpty ? title : name.text.trim(),
        category: category, storage: storage, barcode: barcode, imagePath: photo, cancelUrl: url,
        addedAt: now, expiryAt: now.add(life),
        value: double.tryParse(value.text) ?? 0,
        notifPrimary: r.nextInt(0x3fffffff), notifUrgent: r.nextInt(0x3fffffff));
    await Db.save(item);
    try {
      await Notifications.schedule(item);
    } catch (e) {
      debugPrint('Reminder not scheduled: $e');
    }
    if (mounted) Navigator.pop(context);
  }

  Widget chips(List<Widget> c) => SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(spacing: 8, runSpacing: 4, children: c));

  @override
  Widget build(BuildContext context) => DefaultTabController(
      length: 4,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .65,
          child: Column(children: [
            const TabBar(tabs: [Tab(text: 'Food'), Tab(text: 'Scan'), Tab(text: 'Trial / Sub'), Tab(text: 'Warranty')]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(children: [
                Expanded(flex: 2, child: TextField(controller: name,
                    decoration: const InputDecoration(labelText: 'Custom name (optional)'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: value, keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Value'))),
              ]),
            ),
            Expanded(
              child: TabBarView(children: [
                Column(children: [
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: [
                      if (!widget.noFridge)
                        const ButtonSegment(value: 'fridge', label: Text('Fridge')),
                      ButtonSegment(value: room, label: const Text('Room')),
                      if (!widget.noFridge)
                        const ButtonSegment(value: 'freezer', label: Text('Freezer')),
                    ],
                    selected: {where},
                    onSelectionChanged: (s) => setState(() => where = s.first),
                  ),
                  Expanded(child: chips([
                    for (final f in foods)
                      ActionChip(label: Text('${f.emoji} ${f.name}'),
                          onPressed: () => add(f.name, 'fresh_food',
                              Duration(hours: f.hours(where)), storage: where)),
                  ])),
                ]),
                scanTab(),
                chips([
                  for (final s in services)
                    ActionChip(label: Text('${s.name}, ${s.days}d'),
                        onPressed: () => add(s.name, 'subscription',
                            Duration(days: s.days), url: s.url)),
                ]),
                chips([
                  ActionChip(label: Text(photo == null ? 'Photograph receipt' : 'Receipt attached'),
                      onPressed: () => attempt(() async {
                        final p = await captureReceipt(ImageSource.camera);
                        if (mounted) setState(() => photo = p);
                      })),
                  for (final w in const {'7-day return': 7, '14-day return': 14,
                    '30-day return': 30, '1-year warranty': 365, '2-year warranty': 730}.entries)
                    ActionChip(label: Text(w.key),
                        onPressed: () => add(w.key, 'warranty', Duration(days: w.value))),
                ]),
              ]),
            ),
          ]),
        ),
      ));
}
