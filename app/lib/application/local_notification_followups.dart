import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'followup_schedule.dart';
import 'followup_scheduler.dart';

/// One-time local notifications (Android) for when the chat goes quiet.
class LocalNotificationFollowUps implements FollowUpScheduler {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const int _baseId = 101;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'nashra_followup',
      'Nashra yaad',
      channelDescription: 'Jab baat band ho to Nashra ka halka sa message',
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

  Future<void> _cancelPending() async {
    for (var i = 0; i < followUpDelays.length; i++) {
      await _plugin.cancel(_baseId + i);
    }
  }

  @override
  Future<bool> schedule(List<DateTime> times) async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;

    await _cancelPending();
    for (var i = 0; i < times.length && i < followUpDelays.length; i++) {
      await _plugin.zonedSchedule(
        _baseId + i,
        'Nashra',
        followUpMessage(i, times[i]),
        tz.TZDateTime.from(times[i], tz.UTC),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    return true;
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _cancelPending();
  }
}
