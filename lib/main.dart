import 'dart:async';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  Set<String> muted = {};
  int dayOffset = 0;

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
          onSnooze: () => alarms.snooze(int.parse(parts[0]), parts[1]),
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
      final prefs = await SharedPreferences.getInstance();
      muted = (prefs.getStringList('muted') ?? []).toSet();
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
      final c = city.text.trim();
      message = 'Updated for ${c.isEmpty ? 'your location' : '$c, ${country.text.trim()}'} · Today';
    } catch (e) {
      list = await service.cached();
      final (c, k) = await service.savedCity();
      message = '$e. Showing saved times for ${c.isEmpty ? 'your last location' : '$c, $k'}.';
    }
    try {
      if (list.isNotEmpty) {
        await alarms.scheduleAll(list, muted);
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

  Future<void> _toggle(String name) async {
    setState(() => muted.contains(name) ? muted.remove(name) : muted.add(name));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('muted', muted.toList());
    await alarms.scheduleAll(prayers, muted);
  }

  void _editLocation() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(sheet).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: city, decoration: const InputDecoration(
              labelText: 'City (optional)', helperText: 'Leave empty to use your location')),
          TextField(controller: country, decoration: const InputDecoration(
              labelText: 'Country (only with a city)')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : () {
              Navigator.pop(sheet);
              _refresh();
            },
            child: const Text('Save and update'),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final shown = DateTime(now.year, now.month, now.day + dayOffset);
    final list = prayers.where((p) => DateUtils.isSameDay(p.time, shown));
    final next = prayers.where((p) => p.time.isAfter(now)).firstOrNull;
    String at(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
    String two(int n) => n.toString().padLeft(2, '0');
    final left = next?.time.difference(now) ?? Duration.zero;
    bool has(int offset) => prayers.any((p) => DateUtils.isSameDay(
        p.time, DateTime(now.year, now.month, now.day + offset)));
    const white = TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600);

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton.outlined(
                  onPressed: _editLocation,
                  icon: const Icon(Icons.location_on_outlined, color: blue),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: blue, borderRadius: BorderRadius.circular(20)),
                child: Column(children: [
                  Text(next == null ? 'No times yet' : 'Next: ${next.name} at ${at(next.time)}', style: white),
                  Text(
                    '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                    style: white.copyWith(fontSize: 40, fontWeight: FontWeight.bold),
                  ),
                ]),
              ),
              Row(children: [
                IconButton(
                  onPressed: has(dayOffset - 1) ? () => setState(() => dayOffset--) : null,
                  icon: const Icon(Icons.chevron_left, color: blue),
                ),
                Expanded(
                  child: Text(MaterialLocalizations.of(context).formatMediumDate(shown) + ', ${shown.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  onPressed: has(dayOffset + 1) ? () => setState(() => dayOffset++) : null,
                  icon: const Icon(Icons.chevron_right, color: blue),
                ),
              ]),
              for (final p in list)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.mosque_outlined, color: blue),
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(at(p.time), style: const TextStyle(color: blue, fontSize: 16, fontWeight: FontWeight.w600)),
                      IconButton(
                        onPressed: busy ? null : () => _toggle(p.name),
                        icon: Icon(muted.contains(p.name) ? Icons.volume_off_outlined : Icons.volume_up_outlined),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(busy ? 'Loading...' : status,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          ),
        ]),
      ),
    );
  }
}
