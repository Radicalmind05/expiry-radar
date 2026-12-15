import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expiry_item.dart';
import '../services/preferences_service.dart';

class EditItemDialog extends StatefulWidget {
  final ExpiryItem item;
  const EditItemDialog({super.key, required this.item});
  @override
  State<EditItemDialog> createState() => _EditState();
}

class _EditState extends State<EditItemDialog> {
  late final title = TextEditingController(text: widget.item.title);
  late final value = TextEditingController(
      text: widget.item.value == 0 ? '' : widget.item.value.toString());
  late final url = TextEditingController(text: widget.item.cancelUrl ?? '');
  late DateTime expiry = widget.item.expiryAt;

  @override
  void dispose() {
    title.dispose();
    value.dispose();
    url.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: expiry, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(expiry));
    setState(() => expiry = DateTime(d.year, d.month, d.day, t?.hour ?? expiry.hour, t?.minute ?? expiry.minute));
  }

  void save() {
    final i = widget.item;
    final added = expiry.isAfter(i.addedAt) ? i.addedAt : DateTime.now();
    final link = url.text.trim();
    Navigator.pop(context, ExpiryItem.fromMap({
      ...i.toMap(),
      'title': title.text.trim().isEmpty ? i.title : title.text.trim(),
      'estimated_value': double.tryParse(value.text) ?? 0,
      'expiry_at': expiry.millisecondsSinceEpoch,
      'added_at': added.millisecondsSinceEpoch,
      'cancel_url': link.isEmpty ? null : (link.startsWith('http') ? link : 'https://$link'),
    }));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
      title: const Text('Edit item'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Name')),
        TextField(controller: value, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Value')),
        if (widget.item.category == 'subscription')
          TextField(controller: url, decoration: const InputDecoration(labelText: 'Cancel link')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(DateFormat(Prefs.dmy ? 'd MMM y, h:mm a' : 'MMM d, y, h:mm a').format(expiry)),
            onPressed: pickDate),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: save, child: const Text('Save')),
      ]);
}
