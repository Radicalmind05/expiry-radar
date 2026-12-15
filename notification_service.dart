import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/expiry_item.dart';

class Notifications {
  static final _p = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    } catch (_) {/* unknown zone name: instants stay correct in UTC */}
    await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings()));
    await _p
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> schedule(ExpiryItem i) async {
    final e = i.expiryAt;
    DateTime onDay(int h, int m) => DateTime(e.year, e.month, e.day, h, m);
    final life = e.difference(i.addedAt).inHours;
    DateTime? first;
    DateTime urgent;
    if (i.isFood) {
      if (life > 28) first = e.subtract(const Duration(hours: 24));
      urgent = life < 12 || !onDay(8, 30).isBefore(e)
          ? e.subtract(const Duration(hours: 2))
          : onDay(8, 30);
    } else {
      first = e.subtract(const Duration(hours: 48));
      urgent = i.category == 'subscription' ? e.subtract(const Duration(hours: 6)) : onDay(9, 0);
    }
    if (first != null) await _at(i.notifPrimary, '${i.title} expires soon', first);
    await _at(i.notifUrgent, 'Last call: ${i.title}', urgent);
    if (i.category == 'warranty' && life >= 90 * 24) {
      await _at(i.notifPrimary ^ 0x40000000, '${i.title}: 14 days of warranty left',
          e.subtract(const Duration(days: 14)));
    }
  }

  static Future<void> _at(int id, String title, DateTime when) async {
    if (!when.isAfter(DateTime.now())) return;
    Future<void> go(AndroidScheduleMode mode) => _p.zonedSchedule(
        id, title, 'Open Expiry Radar to act on it.', tz.TZDateTime.from(when, tz.local),
        const NotificationDetails(
            android: AndroidNotificationDetails('expiry', 'Expiry alerts',
                importance: Importance.high, priority: Priority.high),
            iOS: DarwinNotificationDetails()),
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime);
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (_) {
      await go(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  static Future<void> test() => _p.show(1, 'Expiry Radar', 'Reminders are working.',
      const NotificationDetails(android: AndroidNotificationDetails('expiry', 'Expiry alerts',
          importance: Importance.high, priority: Priority.high), iOS: DarwinNotificationDetails()));

  static Future<void> snooze(ExpiryItem i) => _at(i.notifUrgent, 'Reminder: ${i.title}',
      DateTime.now().add(const Duration(hours: 24)));

  static Future<void> cancel(ExpiryItem i) async {
    for (final id in [i.notifPrimary, i.notifUrgent, i.notifPrimary ^ 0x40000000]) {
      await _p.cancel(id);
    }
  }
}
