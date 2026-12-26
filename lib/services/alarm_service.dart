import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;
import 'prayer_service.dart';

const snoozeMinutes = 5;

/// Runs when Snooze is tapped in the popup, even if the app is closed.
@pragma('vm:entry-point')
Future<void> onBackgroundAction(NotificationResponse r) async {
  if (r.actionId != 'snooze' || r.payload == null) return;
  tzdata.initializeTimeZones();
  final parts = r.payload!.split('|');
  await AlarmService().snooze(int.parse(parts[0]), parts[1]);
}

class AlarmService {
  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init(void Function(String?) onOpen) async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) async {
        final payload = r.payload;
        if (payload == null) return;
        final parts = payload.split('|');
        if (parts.length != 2) return;
        final id = int.tryParse(parts[0]);
        if (id == null) return;

        if (r.actionId == 'snooze') {
          await snooze(id, parts[1]);
        } else if (r.actionId == 'stop') {
          await stop(id);
        } else {
          onOpen(payload);
        }
      },
      onDidReceiveBackgroundNotificationResponse: onBackgroundAction,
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
  Future<void> scheduleAll(List<Prayer> prayers, Set<String> muted) async {
    // Ids from 1000 up are snoozes: leave them alone.
    for (final r in await _plugin.pendingNotificationRequests()) {
      if (r.id < 1000) await _plugin.cancel(r.id);
    }
    final now = DateTime.now();
    var id = 0;
    for (final p in prayers) {
      if (p.time.isAfter(now)) await _schedule(id++, p, muted.contains(p.name));
    }
  }

  Future<void> stop(int id) => _plugin.cancel(id);

  Future<void> snooze(int id, String name) async {
    await _plugin.cancel(id);
    await _schedule(
      id < 1000 ? id + 1000 : id,
      Prayer(name, DateTime.now().add(const Duration(minutes: snoozeMinutes))),
      false,
    );
  }

  Future<void> _schedule(int id, Prayer p, bool mute) => _plugin.zonedSchedule(
        id,
        '${p.name} prayer',
        'It is time for ${p.name}',
        tz.TZDateTime.from(p.time, tz.UTC),
        NotificationDetails(
          android: AndroidNotificationDetails(
            mute ? 'azan_silent' : 'azan_adhan',
            mute ? 'Azan (muted)' : 'Azan',
            sound: mute ? null : const RawResourceAndroidNotificationSound('adhan'),
            playSound: !mute,
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            fullScreenIntent: !mute,
            actions: mute
                ? null
                : const [
                    AndroidNotificationAction('snooze', 'Snooze', cancelNotification: true),
                    AndroidNotificationAction('stop', 'Stop', cancelNotification: true),
                  ],
          ),
        ),
        payload: '$id|${p.name}',
        androidScheduleMode: AndroidScheduleMode.alarmClock,
      );
}
