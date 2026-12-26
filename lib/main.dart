import 'dart:async';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'ui.dart';
import 'services/prayer_service.dart';
import 'services/alarm_service.dart';

final navKey = GlobalKey<NavigatorState>();

void main() => runApp(MaterialApp(
      navigatorKey: navKey,
      theme: appTheme,
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    ));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final service = PrayerService();
  final alarms = AlarmService();
  final city = TextEditingController();
  final country = TextEditingController();
  List<Prayer> prayers = [];
  String status = 'Loading...';
  bool busy = true;

  Timer? ticker;

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  void _openAdhan(String? payload) {
    if (payload == null) return;
    final parts = payload.split('|');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navKey.currentState?.push(MaterialPageRoute(
        builder: (_) => AdhanScreen(
          name: parts[1],
          onStop: () => alarms.stop(int.parse(parts[0])),
        ),
      ));
    });
  }

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    _start();
  }

  Future<void> _start() async {
    try {
      final (c, k) = await service.savedCity();
      city.text = c;
      country.text = k;
      await alarms.init(_openAdhan);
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
      if (list.isNotEmpty) {
        await alarms.scheduleAll(list);
        await HomeWidget.saveWidgetData<String>('schedule',
            list.map((p) => '${p.name}|${p.time.millisecondsSinceEpoch}').join(';'));
        await HomeWidget.updateWidget(androidName: 'PrayerWidget');
      }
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
    final now = DateTime.now();
    final today = prayers.where((p) => DateUtils.isSameDay(p.time, now));
    final next = prayers.where((p) => p.time.isAfter(now)).firstOrNull;
    String at(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
    return Scaffold(
      body: PatternBackground(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (next != null)
            NextCard(
              name: next.name,
              time: at(next.time),
              left: next.time.difference(now).toString().split('.').first,
            ),
          for (final p in today)
            Card(
              child: ListTile(
                leading: const Icon(Icons.mosque_outlined, color: blue),
                title: Text(p.name),
                trailing: Text(at(p.time), style: const TextStyle(fontSize: 18)),
              ),
            ),
          Card(
            child: ExpansionTile(
              title: const Text('Location'),
              childrenPadding: const EdgeInsets.all(12),
              children: [
                TextField(controller: city, decoration: const InputDecoration(
                    labelText: 'City (optional)', helperText: 'Leave empty to use your location')),
                TextField(controller: country, decoration: const InputDecoration(
                    labelText: 'Country (only with a city)')),
                const SizedBox(height: 8),
                FilledButton(onPressed: busy ? null : _refresh, child: const Text('Save and update')),
              ],
            ),
          ),
          Text(busy ? 'Loading...' : status, textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
