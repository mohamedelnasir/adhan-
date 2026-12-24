import 'package:flutter/material.dart';
import 'services/prayer_service.dart';
import 'services/alarm_service.dart';

void main() => runApp(const MaterialApp(home: TestScreen()));

/// Temporary screen for testing; the real design comes later.
class TestScreen extends StatefulWidget {
  const TestScreen({super.key});
  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  List<Prayer> prayers = [];
  String status = 'Loading...';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final service = PrayerService();
      final coords = await service.location();
      if (!mounted) return;
      setState(() => prayers = service.forDay(coords, DateTime.now()));
      final alarms = AlarmService();
      await alarms.init();
      await alarms.scheduleWeek(service, coords);
      if (mounted) setState(() => status = 'Alarms set for 7 days');
    } catch (e) {
      if (mounted) setState(() => status = '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Prayer times')),
        body: ListView(children: [
          for (final p in prayers)
            ListTile(
              title: Text(p.name),
              trailing: Text(TimeOfDay.fromDateTime(p.time).format(context)),
            ),
          ListTile(title: Text(status)),
        ]),
      );
}
