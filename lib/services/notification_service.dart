import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'database_service.dart';

/// Local (on-device) notifications for due / unpaid invoices.
/// Replaces browser Web Notifications for the mobile app.
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _ready = true;
  }

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_ready) await init();
    const android = AndroidNotificationDetails(
      'orbitbills_alerts',
      'OrbitBills alerts',
      channelDescription: 'Due invoices and low stock',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const details =
        NotificationDetails(android: android, iOS: DarwinNotificationDetails());
    await _plugin.show(id, title, body, details);
  }

  /// Scan unpaid invoices and notify if any are due (due_date <= today) or
  /// unpaid older than 7 days. Also low-stock summary.
  Future<int> scanAndNotify() async {
    if (!_ready) await init();
    final invoices = await DatabaseService.instance.getInvoices();
    final overview = await DatabaseService.instance.getOverview();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    int n = 0;

    final due = invoices.where((inv) {
      if (inv.status == 'paid') return false;
      final dueDate = inv.dueDate;
      if (dueDate != null && dueDate.isNotEmpty && dueDate.compareTo(today) <= 0) {
        return true;
      }
      final created = inv.createdAt ?? '';
      if (created.length >= 10) {
        final d = DateTime.tryParse(created.substring(0, 10));
        if (d != null && DateTime.now().difference(d).inDays >= 7) return true;
      }
      return false;
    }).toList();

    if (due.isNotEmpty) {
      final total = due.fold<double>(
          0, (s, i) => s + (i.total - i.amountPaid).clamp(0, double.infinity));
      await showNow(
        id: 1001,
        title: 'Due invoices (${due.length})',
        body:
            'Outstanding ≈ ₹${total.toStringAsFixed(0)} — open Invoices to collect.',
      );
      n++;
    }

    final low = overview['lowStock'] as int? ?? 0;
    if (low > 0) {
      await showNow(
        id: 1002,
        title: 'Low stock ($low items)',
        body: 'Some products are at or below the low-stock limit.',
      );
      n++;
    }

    return n;
  }

  Future<void> scheduleDailyReminder({int hour = 9, int minute = 0}) async {
    if (!_ready) await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      2001,
      'OrbitBills daily check',
      'Review due invoices and stock on this device.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'orbitbills_daily',
          'Daily reminder',
          channelDescription: 'Daily OrbitBills reminder',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
