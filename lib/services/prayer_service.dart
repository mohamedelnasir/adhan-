import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';

class Prayer {
  final String name;
  final DateTime time;
  Prayer(this.name, this.time);
}

class PrayerService {
  Future<Coordinates> location() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Turn on location, then try again.');
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.denied ||
        p == LocationPermission.deniedForever) {
      throw Exception('Allow location permission in settings.');
    }
    final pos = await Geolocator.getCurrentPosition();
    return Coordinates(pos.latitude, pos.longitude);
  }

  List<Prayer> forDay(Coordinates c, DateTime day) {
    final params = CalculationMethod.muslim_world_league.getParameters();
    final t = PrayerTimes(c, DateComponents.from(day), params);
    return [
      Prayer('Fajr', t.fajr),
      Prayer('Dhuhr', t.dhuhr),
      Prayer('Asr', t.asr),
      Prayer('Maghrib', t.maghrib),
      Prayer('Isha', t.isha),
    ];
  }
}
