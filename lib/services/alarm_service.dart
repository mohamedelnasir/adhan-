import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;
import 'prayer_service.dart';

class AlarmService {
  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    if (await android?.canScheduleExactNotifications() == false) {
      await android?.requestExactAlarmsPermission();
    }
    await android?.requestFullScreenIntentPermission();
  }

  /// Replaces all alarms with those for the next 7 days.
  Future<void> scheduleWeek(PrayerService service, dynamic coords) async {
    await _plugin.cancelAll();
    final now = DateTime.now();
    var id = 0;
    for (var d = 0; d < 7; d++) {
      final day = DateTime(now.year, now.month, now.day + d);
      for (final p in service.forDay(coords, day)) {
        if (p.time.isAfter(now)) await _schedule(id++, p);
      }
    }
  }

  Future<void> _schedule(int id, Prayer p) => _plugin.zonedSchedule(
        id,
        '${p.name} prayer',
        'It is time for ${p.name}',
        tz.TZDateTime.from(p.time, tz.UTC),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'azan',
            'Azan',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            fullScreenIntent: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.alarmClock,
      );
}
