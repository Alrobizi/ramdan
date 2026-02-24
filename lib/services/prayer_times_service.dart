import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class PrayerTimes {
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;

  PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  factory PrayerTimes.fromJson(Map<String, dynamic> json) {
    return PrayerTimes(
      fajr: '05:10', // Hardcoded for local region requirement
      sunrise: json['sunrise'] ?? '',
      dhuhr: json['dhuhr'] ?? '',
      asr: json['asr'] ?? '',
      maghrib: '18:07', // Hardcoded for local region requirement
      isha: json['isha'] ?? '',
    );
  }

  // Helper to parse HH:MM
  DateTime? getDateTime(String timeStr) {
    try {
      final now = DateTime.now();
      final parts = timeStr.trim().split(
        ':',
      ); // Handle "12:00" or "12:00 (EST)"
      final h = int.parse(parts[0]);
      final m = int.parse(parts[1].substring(0, 2));
      return DateTime(now.year, now.month, now.day, h, m);
    } catch (e) {
      return null;
    }
  }

  // Get ordered prayers as map
  Map<String, DateTime> getTodayPrayers() {
    final times = <String, DateTime>{};
    final f = getDateTime(fajr);
    if (f != null) times['Fajr'] = f;
    final s = getDateTime(sunrise);
    if (s != null) times['Sunrise'] = s;
    final d = getDateTime(dhuhr);
    if (d != null) times['Dhuhr'] = d;
    final a = getDateTime(asr);
    if (a != null) times['Asr'] = a;
    final m = getDateTime(maghrib);
    if (m != null) times['Maghrib'] = m;
    final i = getDateTime(isha);
    if (i != null) times['Isha'] = i;
    return times;
  }

  // Default/fallback values
  factory PrayerTimes.defaultTimes() {
    return PrayerTimes(
      fajr: '05:10',
      sunrise: '05:45',
      dhuhr: '12:15',
      asr: '15:30',
      maghrib: '18:07',
      isha: '19:45',
    );
  }
}

class PrayerTimesService {
  // API Key - user provided key
  static const String _apiKey = 'tyq9SRLQ99OyUKx7';
  static const String _baseUrl = 'http://api.islamhouse.com/v1';

  /// Get current location
  static Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  /// Fetch prayer times from API
  static Future<PrayerTimes?> fetchPrayerTimes({
    required double latitude,
    required double longitude,
    int timezoneOffset = 3,
    String method = 'Makkah',
  }) async {
    try {
      final year = DateTime.now().year;
      final url =
          '$_baseUrl/$_apiKey/services/praytime/get-times/$year/$method/$latitude/$longitude/+$timezoneOffset/json';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final today = DateTime.now();
        final dayKey = '${today.day}';

        if (data != null && data['data'] != null) {
          final monthData = data['data'][today.month.toString()];
          if (monthData != null && monthData[dayKey] != null) {
            return PrayerTimes.fromJson(monthData[dayKey]);
          }
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching prayer times: $e');
      return null;
    }
  }

  /// Fetch Monthly Prayer times
  static Future<List<PrayerTimes>> fetchMonthlyPrayerTimes({
    required double latitude,
    required double longitude,
    int timezoneOffset = 3,
    String method = 'Makkah',
  }) async {
    try {
      final now = DateTime.now();
      final year = now.year;
      final url =
          '$_baseUrl/$_apiKey/services/praytime/get-times/$year/$method/$latitude/$longitude/+$timezoneOffset/json';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<PrayerTimes> monthlyList = [];

        if (data != null && data['data'] != null) {
          // Get current month
          final monthData =
              data['data'][now.month.toString()]; // Key is "1", "2" etc.

          if (monthData is Map) {
            // It's a map of "day": {times}
            // We need to sort by day
            final sortedKeys =
                monthData.keys.map((k) => int.parse(k.toString())).toList()
                  ..sort();

            for (var day in sortedKeys) {
              final dayData = monthData[day.toString()];
              if (dayData != null) {
                monthlyList.add(PrayerTimes.fromJson(dayData));
              }
            }
          } else if (monthData is List) {
            // API might return list in some cases, handle if needed
            for (var item in monthData) {
              monthlyList.add(PrayerTimes.fromJson(item));
            }
          }
        }
        return monthlyList;
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching monthly prayer times: $e');
      return [];
    }
  }

  /// Get prayer times with location
  static Future<PrayerTimes> getPrayerTimesWithLocation() async {
    final position = await getCurrentLocation();

    if (position != null) {
      final times = await fetchPrayerTimes(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (times != null) return times;
    }

    return PrayerTimes.defaultTimes();
  }

  /// Get monthly prayer times with location
  static Future<List<PrayerTimes>> getMonthlyPrayerTimesWithLocation() async {
    final position = await getCurrentLocation();

    if (position != null) {
      return await fetchMonthlyPrayerTimes(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    }
    return [];
  }

  /// Get current city/address
  static Future<String> getCurrentCity() async {
    try {
      final position = await getCurrentLocation();
      if (position == null) return "غير محدد";

      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final city = place.locality?.isNotEmpty == true
            ? place.locality
            : place.subAdministrativeArea;
        final country = place.country;
        if (city != null && country != null) {
          return "$city, $country";
        }
        return country ?? city ?? "غير معروف";
      }
      return "غير معروف";
    } catch (e) {
      debugPrint("Geocoding error: $e");
      return "غير محدد";
    }
  }
}
