import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'checkin_schedule.dart';
import 'reminder_scheduler.dart';

/// Daily repeating local notifications (Android). Works offline.
class LocalNotificationReminders implements ReminderScheduler {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'nashra_checkin',
      'Nashra check-in',
      channelDescription: 'Din mein kuch baar Nashra ka halka sa hal-chaal',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> enable(List<int> minutes) async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;

    await _cancelCheckIns();
    final times = nextCheckInTimes(DateTime.now(), minutes: minutes);
    for (var i = 0; i < times.length; i++) {
      await _plugin.zonedSchedule(
        i + 1,
        'Nashra',
        checkInMessages[i % checkInMessages.length],
        // Same instant in UTC: repeats every 24 hours, no time zone database needed.
        tz.TZDateTime.from(times[i], tz.UTC),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
    return true;
  }

  @override
  Future<void> disable() async {
    await _init();
    await _cancelCheckIns();
  }

  Future<void> _cancelCheckIns() async {
    for (var id = 1; id <= maxCheckIns; id++) {
      await _plugin.cancel(id);
    }
  }
}
