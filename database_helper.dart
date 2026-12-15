import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/expiry_item.dart';

class Db {
  static Database? _db;
  static Future<Database> get db async => _db ??= await openDatabase(
        join(await getDatabasesPath(), 'expiry_radar_v1.db'),
        version: 1,
        onCreate: (d, _) async {
          await d.execute('''CREATE TABLE expiry_items (
            id TEXT PRIMARY KEY, title TEXT NOT NULL, category TEXT NOT NULL,
            storage_location TEXT, added_at INTEGER NOT NULL, expiry_at INTEGER NOT NULL,
            estimated_value REAL DEFAULT 0.0, barcode TEXT, image_path TEXT, cancel_url TEXT,
            notes TEXT, status TEXT NOT NULL DEFAULT 'active',
            notif_id_primary INTEGER NOT NULL, notif_id_urgent INTEGER NOT NULL)''');
          await d.execute(
              'CREATE INDEX idx_items_status_expiry ON expiry_items(status, expiry_at ASC)');
        },
      );

  static Future<void> save(ExpiryItem i) async => (await db)
      .insert('expiry_items', i.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

  static Future<List<ExpiryItem>> active() async => (await (await db)
          .query('expiry_items', where: "status = 'active'", orderBy: 'expiry_at'))
      .map(ExpiryItem.fromMap)
      .toList();

  static Future<List<ExpiryItem>> all() async =>
      (await (await db).query('expiry_items', orderBy: 'expiry_at')).map(ExpiryItem.fromMap).toList();

  static Future<void> setStatus(String id, String status) async => (await db)
      .update('expiry_items', {'status': status}, where: 'id = ?', whereArgs: [id]);

  static Future<double> saved() async {
    final r = await (await db).rawQuery(
        "SELECT SUM(estimated_value) t FROM expiry_items WHERE status = 'completed'");
    return (r.first['t'] as num?)?.toDouble() ?? 0;
  }
}
