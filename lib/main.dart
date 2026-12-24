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
  final service = PrayerService();
  final alarms = AlarmService();
  final city = TextEditingController();
  final country = TextEditingController();
  List<Prayer> prayers = [];
  String status = 'Loading...';
  bool busy = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final (c, k) = await service.savedCity();
      city.text = c;
      country.text = k;
      await alarms.init();
    } catch (e) {
      status = '$e';
    }
    await _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() => busy = true);
    var message = '';
    var list = <Prayer>[];
    try {
      list = await service.download(city.text.trim(), country.text.trim());
      message = 'Downloaded 15 days';
    } catch (e) {
      list = await service.cached();
      final (c, k) = await service.savedCity();
      message = '$e. Showing saved times for ${c.isEmpty ? 'your last location' : '$c, $k'}.';
    }
    try {
      if (list.isNotEmpty) await alarms.scheduleAll(list);
    } catch (e) {
      message = 'Alarms failed: $e';
    }
    if (mounted) {
      setState(() {
        prayers = list;
        status = message;
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = prayers.where((p) => DateUtils.isSameDay(p.time, DateTime.now()));
    return Scaffold(
      appBar: AppBar(title: const Text('Prayer times')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: city, decoration: const InputDecoration(labelText: 'City (optional)', helperText: 'Leave empty to use your location')),
        TextField(controller: country, decoration: const InputDecoration(labelText: 'Country (only with a city)')),
        const SizedBox(height: 8),
        ElevatedButton(onPressed: busy ? null : _refresh, child: const Text('Save and update')),
        for (final p in today)
          ListTile(
            title: Text(p.name),
            trailing: Text(TimeOfDay.fromDateTime(p.time).format(context)),
          ),
        Text(busy ? 'Loading...' : status),
      ]),
    );
  }
}
