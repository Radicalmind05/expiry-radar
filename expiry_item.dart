class ExpiryItem {
  final String id, title, category;
  final String? storage, cancelUrl, barcode, imagePath;
  final DateTime addedAt, expiryAt;
  final double value;
  final String status;
  final int notifPrimary, notifUrgent;

  ExpiryItem({required this.id, required this.title, required this.category, this.storage,
      this.cancelUrl, this.barcode, this.imagePath, required this.addedAt, required this.expiryAt, this.value = 0,
      this.status = 'active', required this.notifPrimary, required this.notifUrgent});

  bool get isFood => category.endsWith('food');

  Map<String, Object?> toMap() => {
        'id': id, 'title': title, 'category': category, 'storage_location': storage,
        'added_at': addedAt.millisecondsSinceEpoch, 'expiry_at': expiryAt.millisecondsSinceEpoch,
        'estimated_value': value, 'cancel_url': cancelUrl, 'status': status,
        'barcode': barcode, 'image_path': imagePath, 'notif_id_primary': notifPrimary, 'notif_id_urgent': notifUrgent,
      };

  factory ExpiryItem.fromMap(Map<String, Object?> m) => ExpiryItem(
      id: m['id'] as String, title: m['title'] as String, category: m['category'] as String,
      storage: m['storage_location'] as String?, barcode: m['barcode'] as String?,
      imagePath: m['image_path'] as String?, cancelUrl: m['cancel_url'] as String?,
      addedAt: DateTime.fromMillisecondsSinceEpoch(m['added_at'] as int),
      expiryAt: DateTime.fromMillisecondsSinceEpoch(m['expiry_at'] as int),
      value: (m['estimated_value'] as num?)?.toDouble() ?? 0, status: m['status'] as String,
      notifPrimary: m['notif_id_primary'] as int, notifUrgent: m['notif_id_urgent'] as int);
}
