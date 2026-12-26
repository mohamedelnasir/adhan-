import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;
import 'prayer_service.dart';

class AlarmService {
  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init(void Function(String?) onOpen) async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) => onOpen(r.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      onOpen(launch!.notificationResponse?.payload);
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    if (await android?.canScheduleExactNotifications() == false) {
      await android?.requestExactAlarmsPermission();
    }
    await android?.requestFullScreenIntentPermission();
  }

  /// Replaces all alarms with the upcoming downloaded prayers.
  Future<void> scheduleAll(List<Prayer> prayers) async {
    await _plugin.cancelAllPendingNotifications(); // keeps a playing adhan
    final now = DateTime.now();
    var id = 0;
    for (final p in prayers) {
      if (p.time.isAfter(now)) await _schedule(id++, p);
    }
  }

  Future<void> stop(int id) => _plugin.cancel(id);

  Future<void> _schedule(int id, Prayer p) => _plugin.zonedSchedule(
        id,
        '${p.name} prayer',
        'It is time for ${p.name}',
        tz.TZDateTime.from(p.time, tz.UTC),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'azan_adhan',
            'Azan',
            sound: RawResourceAndroidNotificationSound('adhan'),
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            fullScreenIntent: true,
          ),
        ),
        payload: '$id|${p.name}',
        androidScheduleMode: AndroidScheduleMode.alarmClock,
      );
}
