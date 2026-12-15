import 'package:flutter/material.dart';
import '../services/preferences_service.dart';
import 'radar_home_screen.dart';

class TutorialScreen extends StatefulWidget {
  final bool replay;
  const TutorialScreen({super.key, this.replay = false});
  @override
  State<TutorialScreen> createState() => _TutorialState();
}

class _TutorialState extends State<TutorialScreen> {
  final pc = PageController();
  int page = 0;
  static const pages = [
    (Icons.bolt, 'Add in seconds', 'Tap Add, then pick a food, a free trial or a warranty. One tap sets the timer. No typing needed.'),
    (Icons.swipe, 'Swipe to act', 'Swipe right when you have used it or cancelled it. Swipe left to move food to the freezer, or to snooze.'),
    (Icons.touch_app, 'Tap for more', 'Tap any item to edit its name or date, attach a receipt photo, or open its cancel link.'),
    (Icons.notifications_active, 'Reminders and privacy', 'Allow notifications so alerts can reach you. Everything stays on your phone. No account, no cloud.'),
  ];

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Future<void> finish() async {
    await Prefs.p.setBool('tutorial_done', true);
    if (!mounted) return;
    widget.replay
        ? Navigator.pop(context)
        : Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RadarHomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final last = page == pages.length - 1;
    return Scaffold(
        body: SafeArea(
            child: Column(children: [
      Align(alignment: Alignment.centerRight,
          child: TextButton(onPressed: finish, child: const Text('Skip'))),
      Expanded(child: PageView(controller: pc, onPageChanged: (p) => setState(() => page = p), children: [
        for (final p in pages)
          Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 132, height: 132,
                decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
                child: Icon(p.$1, size: 64, color: cs.onPrimaryContainer)),
            const SizedBox(height: 32),
            Text(p.$2, textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(p.$3, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          ])),
      ])),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < pages.length; i++)
          AnimatedContainer(duration: const Duration(milliseconds: 200), margin: const EdgeInsets.all(4),
              width: i == page ? 24 : 8, height: 8,
              decoration: BoxDecoration(color: i == page ? cs.primary : cs.outlineVariant,
                  borderRadius: BorderRadius.circular(4))),
      ]),
      Padding(padding: const EdgeInsets.all(24), child: SizedBox(width: double.infinity, height: 52,
          child: FilledButton(
              onPressed: () => last ? finish()
                  : pc.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
              child: Text(last ? 'Get started' : 'Next')))),
    ])));
  }
}
