import 'dart:io';
import 'package:flutter/material.dart';
import '../data/database_helper.dart';
import '../models/expiry_item.dart';
import '../services/preferences_service.dart';

void showReceipt(BuildContext context, String path) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(),
        body: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(File(path)))))));

class VaultScreen extends StatelessWidget {
  const VaultScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Saved value and receipts')),
      body: FutureBuilder<List<ExpiryItem>>(
          future: Db.all(),
          builder: (context, snap) {
            final all = snap.data ?? [];
            String sum(bool Function(ExpiryItem) f) => '${Prefs.currency}'
                '${all.where(f).fold(0.0, (t, i) => t + i.value).toStringAsFixed(0)}';
            Widget row(String a, String b) => ListTile(title: Text(a),
                trailing: Text(b, style: Theme.of(context).textTheme.titleLarge));
            final receipts = all.where((i) => i.imagePath != null).toList();
            return ListView(children: [
              row('Food rescued', sum((i) => i.isFood && i.status == 'completed')),
              row('Trials and subs cancelled', sum((i) => i.category == 'subscription' && i.status == 'completed')),
              row('Under warranty now', sum((i) => i.category == 'warranty' && i.status == 'active' && i.expiryAt.isAfter(DateTime.now()))),
              row('Wasted', sum((i) => i.status == 'expired_wasted')),
              if (receipts.isNotEmpty)
                GridView.count(crossAxisCount: 3, shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(), children: [
                  for (final i in receipts)
                    GestureDetector(onTap: () => showReceipt(context, i.imagePath!),
                        child: GridTile(footer: GridTileBar(backgroundColor: Colors.black54, title: Text(i.title)),
                            child: Image.file(File(i.imagePath!), fit: BoxFit.cover))),
                ]),
              for (final i in all.where((i) => i.status != 'active'))
                ListTile(title: Text(i.title),
                    subtitle: Text(i.status == 'completed' ? 'Used or cancelled' : 'Wasted or removed')),
            ]);
          }));
}
