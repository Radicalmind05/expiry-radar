import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

const tipIds = {'tip_small', 'tip_medium', 'tip_large'};

class TipDialog extends StatefulWidget {
  const TipDialog({super.key});
  @override
  State<TipDialog> createState() => _TipState();
}

class _TipState extends State<TipDialog> {
  final iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? sub;
  List<ProductDetails> products = [];
  String msg = 'Loading...';

  @override
  void initState() {
    super.initState();
    try {
      sub = iap.purchaseStream.listen((list) async {
        for (final p in list) {
          if (p.status == PurchaseStatus.purchased && mounted) setState(() => msg = 'Thank you so much!');
          if (p.status == PurchaseStatus.error && mounted) setState(() => msg = 'Payment did not go through.');
          if (p.pendingCompletePurchase) await iap.completePurchase(p);
        }
      });
    } catch (_) {}
    load();
  }

  Future<void> load() async {
    try {
      if (!await iap.isAvailable()) {
        msg = 'Tips work in the Google Play version of the app.';
      } else {
        final r = await iap.queryProductDetails(tipIds);
        products = r.productDetails..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
        msg = products.isEmpty ? 'Tips are not available yet.' : 'Expiry Radar is free and offline. A tip keeps it that way.';
      }
    } catch (_) {
      msg = 'Tips are not available right now.';
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
      title: const Text('Support the app'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(msg),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final p in products)
            FilledButton.tonal(
                onPressed: () => iap.buyConsumable(purchaseParam: PurchaseParam(productDetails: p)),
                child: Text(p.price)),
        ]),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))]);
}
