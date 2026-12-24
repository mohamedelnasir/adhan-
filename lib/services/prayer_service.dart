import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Prayer {
  final String name;
  final DateTime time; // phone's local time
  Prayer(this.name, this.time);
}

class PrayerService {
  static const names = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  Future<(String, String)> savedCity() async {
    final p = await SharedPreferences.getInstance();
    return (p.getString('city') ?? '', p.getString('country') ?? '');
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<Position> _position() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Turn on location or enter a city');
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.denied ||
        p == LocationPermission.deniedForever) {
      throw Exception('Allow location or enter a city');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  /// Downloads 15 days starting today and saves them.
  Future<List<Prayer>> download(String city, String country) async {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 14);
    // Empty city means: use the phone's location.
    var path = 'calendar';
    final query = {'method': '3', 'iso8601': 'true'};
    if (city.isEmpty) {
      final pos = await _position();
      query['latitude'] = '${pos.latitude}';
      query['longitude'] = '${pos.longitude}';
    } else {
      if (country.isEmpty) throw Exception('Enter the country too');
      path = 'calendarByCity';
      query['city'] = city;
      query['country'] = country;
    }
    final url = Uri.https('api.aladhan.com',
        '/v1/$path/from/${_fmt(now)}/to/${_fmt(end)}', query);
    final res = await http.get(url).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw Exception('Could not download prayer times');
    }
    final prayers = _parse(res.body);
    if (prayers.isEmpty) throw Exception('No times returned');
    final p = await SharedPreferences.getInstance();
    await p.setString('city', city);
    await p.setString('country', country);
    await p.setString('calendar', res.body);
    return prayers;
  }

  /// Last download, for use without internet.
  Future<List<Prayer>> cached() async {
    final p = await SharedPreferences.getInstance();
    final body = p.getString('calendar');
    return body == null ? [] : _parse(body);
  }

  List<Prayer> _parse(String body) {
    final out = <Prayer>[];
    for (final day in jsonDecode(body)['data']) {
      for (final n in names) {
        final raw = (day['timings'][n] as String).split(' ').first;
        out.add(Prayer(n, DateTime.parse(raw).toLocal()));
      }
    }
    return out;
  }
}
