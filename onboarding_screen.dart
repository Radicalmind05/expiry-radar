import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/database_helper.dart';
import '../models/expiry_item.dart';
import '../services/notification_service.dart';
import '../services/preferences_service.dart';
import '../widgets/supporter_tip_dialog.dart';
import 'tutorial_screen.dart';

/// First-run setup, and the settings screen afterwards.
class SetupScreen extends StatefulWidget {
  final bool firstRun;
  const SetupScreen({super.key, this.firstRun = false});
  @override
  State<SetupScreen> createState() => _SetupState();
}

class _SetupState extends State<SetupScreen> {
  Widget toggle(String label, String key, bool value) => SwitchListTile(
      title: Text(label), value: value,
      onChanged: (v) async {
        await Prefs.p.setBool(key, v);
        setState(() {});
      });

  void say(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> restore() async {
    try {
      final text = (await Clipboard.getData('text/plain'))!.text!;
      final list = (jsonDecode(text) as List)
          .map((m) => ExpiryItem.fromMap(Map<String, Object?>.from(m))).toList();
      for (final i in list) {
        await Db.save(i);
        if (i.status == 'active') await Notifications.schedule(i);
      }
      say('Restored ${list.length} items');
    } catch (_) {
      say('Copy a backup to the clipboard first');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(widget.firstRun ? 'Set up your radar' : 'Settings')),
      body: ListView(children: [
        toggle('No fridge (hostel mode)', 'no_fridge', Prefs.noFridge),
        toggle('Warm room climate', 'warm', Prefs.warm),
        toggle('Dates as day/month/year', 'dmy', Prefs.dmy),
        Padding(padding: const EdgeInsets.all(16), child: Wrap(spacing: 8, children: [
          for (final c in ['₹', '€', r'$', '£', '¥'])
            ChoiceChip(label: Text(c), selected: c == Prefs.currency,
                onSelected: (_) async {
                  await Prefs.p.setString('currency', c);
                  setState(() {});
                }),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {Prefs.theme.value},
            onSelectionChanged: (s) async {
              await Prefs.setTheme(s.first);
              setState(() {});
            })),
        if (widget.firstRun)
          Padding(padding: const EdgeInsets.all(16), child: FilledButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                await Prefs.p.setBool('onboarded', true);
                nav.pushReplacement(MaterialPageRoute(builder: (_) => const TutorialScreen()));
              },
              child: const Text('Start tracking')))
        else ...[
          ListTile(title: const Text('Replay tutorial'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TutorialScreen(replay: true)))),
          ListTile(title: const Text('Tip jar'), onTap: () => showDialog(context: context, builder: (_) => const TipDialog())),
          ListTile(title: const Text('Send a test notification'), onTap: Notifications.test),
          ListTile(title: const Text('Copy backup (without photos)'), onTap: () async {
            final all = (await Db.all()).map((i) => i.toMap()).toList();
            await Clipboard.setData(ClipboardData(text: jsonEncode(all)));
            say('Backup copied');
          }),
          ListTile(title: const Text('Restore from clipboard'), onTap: restore),
        ],
      ]));
}
