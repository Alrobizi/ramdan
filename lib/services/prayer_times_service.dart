import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerTimes {
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final String? date; // YYYY-MM-DD

  PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    this.date,
  });

  /// تحليل استجابة islamhouse الفعلية:
  /// {"date":"2026-01-01","times":["05:37","06:59","12:24","15:29","17:50","17:50","19:21"]}
  /// الترتيب: [الفجر، الشروق، الظهر، العصر، الغروب، المغرب، العشاء]
  factory PrayerTimes.fromApiDay(Map<String, dynamic> day) {
    final t = (day['times'] as List?)?.map((e) => e.toString()).toList() ?? [];
    String at(int i) => i < t.length ? t[i].trim() : '';
    final maghribVal = at(5).isNotEmpty ? at(5) : at(4);
    return PrayerTimes(
      fajr: at(0),
      sunrise: at(1),
      dhuhr: at(2),
      asr: at(3),
      maghrib: maghribVal,
      isha: at(6),
      date: day['date']?.toString(),
    );
  }

  factory PrayerTimes.fromJson(Map<String, dynamic> json) {
    return PrayerTimes(
      fajr: json['fajr']?.toString() ?? '',
      sunrise: json['sunrise']?.toString() ?? '',
      dhuhr: json['dhuhr']?.toString() ?? '',
      asr: json['asr']?.toString() ?? '',
      maghrib: json['maghrib']?.toString() ?? '',
      isha: json['isha']?.toString() ?? '',
      date: json['date']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'fajr': fajr,
    'sunrise': sunrise,
    'dhuhr': dhuhr,
    'asr': asr,
    'maghrib': maghrib,
    'isha': isha,
    if (date != null) 'date': date,
  };

  /// تحويل نص الوقت HH:MM إلى DateTime لليوم المحدد (افتراضيًا اليوم)
  DateTime? getDateTime(String timeStr, {DateTime? forDate}) {
    try {
      final base = forDate ?? DateTime.now();
      final cleaned = timeStr.trim();
      if (cleaned.isEmpty) return null;
      final parts = cleaned.split(':');
      if (parts.length < 2) return null;
      final h = int.parse(parts[0].trim());
      final minuteStr = parts[1].trim();
      final m = int.parse(
        minuteStr.length >= 2 ? minuteStr.substring(0, 2) : minuteStr,
      );
      return DateTime(base.year, base.month, base.day, h, m);
    } catch (e) {
      return null;
    }
  }

  /// تنسيق وقت 24 ساعة (مثل "18:07") إلى صيغة 12 ساعة عربية (مثل "6:07 م")
  static String formatTo12HourArabic(String timeStr) {
    try {
      final cleaned = timeStr.trim();
      if (cleaned.isEmpty) return '--:--';
      final parts = cleaned.split(':');
      if (parts.length < 2) return cleaned;
      final h24 = int.parse(parts[0].trim());
      final minuteStr = parts[1].trim();
      final m = int.parse(
        minuteStr.length >= 2 ? minuteStr.substring(0, 2) : minuteStr,
      );
      final period = h24 >= 12 ? 'م' : 'ص';
      final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
      return '$h12:${m.toString().padLeft(2, '0')} $period';
    } catch (_) {
      return timeStr.isNotEmpty ? timeStr : '--:--';
    }
  }

  /// الحصول على صلوات اليوم مرتبة
  Map<String, DateTime> getTodayPrayers({DateTime? forDate}) {
    final times = <String, DateTime>{};
    final f = getDateTime(fajr, forDate: forDate);
    if (f != null) times['Fajr'] = f;
    final s = getDateTime(sunrise, forDate: forDate);
    if (s != null) times['Sunrise'] = s;
    final d = getDateTime(dhuhr, forDate: forDate);
    if (d != null) times['Dhuhr'] = d;
    final a = getDateTime(asr, forDate: forDate);
    if (a != null) times['Asr'] = a;
    final m = getDateTime(maghrib, forDate: forDate);
    if (m != null) times['Maghrib'] = m;
    final i = getDateTime(isha, forDate: forDate);
    if (i != null) times['Isha'] = i;
    return times;
  }

  /// قيم احتياطية تُستخدم فقط عند تعذّر GPS وعدم وجود بيانات مخزنة
  factory PrayerTimes.defaultTimes() {
    return PrayerTimes(
      fajr: '05:10',
      sunrise: '06:30',
      dhuhr: '12:15',
      asr: '15:30',
      maghrib: '18:07',
      isha: '19:37',
    );
  }
}

/// حزمة موحّدة لبيانات الموقع ومواقيت الصلاة (اليوم، الغد، الأمس، والأيام القادمة)
class PrayerLocationBundle {
  final PrayerTimes today;
  final PrayerTimes? tomorrow;
  final PrayerTimes? yesterday;
  final Map<DateTime, PrayerTimes> upcomingDays;
  final String cityName;
  final bool isFromGps;

  const PrayerLocationBundle({
    required this.today,
    this.tomorrow,
    this.yesterday,
    this.upcomingDays = const {},
    required this.cityName,
    required this.isFromGps,
  });
}

class PrayerTimesService {
  // API Key - user provided key
  static const String _apiKey = 'tyq9SRLQ99OyUKx7';
  // HTTPS إلزامي: iOS (ATS) يحظر أي اتصال http:// غير مشفّر
  static const String _baseUrl = 'https://api.islamhouse.com/v1';

  // مفاتيح التخزين المؤقت
  static const String _keyCachedLat = 'cached_gps_lat';
  static const String _keyCachedLng = 'cached_gps_lng';
  static const String _keyCachedCity = 'cached_gps_city';
  static const String _keyCachedYear = 'cached_prayer_year';
  static const String _keyCachedTz = 'cached_prayer_tz';
  static const String _keyCachedDaysJson = 'cached_prayer_days_json';

  /// إشعار لتحديث الشاشات عند تغيّر الموقع أو منح صلاحية GPS
  static final ValueNotifier<int> locationVersion = ValueNotifier<int>(0);

  static void notifyLocationChanged() {
    locationVersion.value++;
  }

  /// تنسيق إزاحة المنطقة الزمنية بشكل صحيح للـ API (يدعم الموجب والسالب والكسور مثل +3, -5, +5.5)
  static String _formatTimezoneOffset(Duration offset) {
    final hours = offset.inMinutes / 60.0;
    final sign = hours >= 0 ? '+' : '';
    if (hours == hours.truncateToDouble()) {
      return '$sign${hours.toInt()}';
    }
    return '$sign$hours';
  }

  static String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  /// Get current location
  static Future<Position?> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }

      if (permission == LocationPermission.deniedForever) return null;

      // iOS يتطلب AppleSettings وإلا قد تبقى الراية انتظار مطلقًا
      // مع حد زمني 20 ثانية لمنع تعليق الشاشة
      final LocationSettings settings = Platform.isIOS
          ? AppleSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: const Duration(seconds: 20),
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            );

      try {
        return await Geolocator.getCurrentPosition(locationSettings: settings);
      } catch (e) {
        debugPrint('getCurrentPosition failed, trying last known: $e');
        // احتياطي: آخر موقع معروف (سريع وموثوق على iOS)
        return await Geolocator.getLastKnownPosition();
      }
    } catch (e) {
      debugPrint('getCurrentLocation error: $e');
      return null;
    }
  }

  /// جلب جدول السنة الكاملة من API كخريطة (YYYY-MM-DD -> PrayerTimes)
  static Future<Map<String, PrayerTimes>?> _fetchYearSchedule({
    required double latitude,
    required double longitude,
    required int year,
    required String tzOffsetStr,
    String method = 'Makkah',
  }) async {
    try {
      final url =
          '$_baseUrl/$_apiKey/services/praytime/get-times/$year/$method/$latitude/$longitude/$tzOffsetStr/json';

      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map && data['days'] is List) {
          final result = <String, PrayerTimes>{};
          for (final d in (data['days'] as List)) {
            if (d is Map && d['date'] != null) {
              final key = d['date'].toString();
              result[key] = PrayerTimes.fromApiDay(
                Map<String, dynamic>.from(d),
              );
            }
          }
          if (result.isNotEmpty) return result;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching yearly prayer times: $e');
      return null;
    }
  }

  /// استخراج اسم المدينة من الإحداثيات
  static Future<String> _resolveCityName(
    double latitude,
    double longitude, {
    String? fallback,
  }) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final city = (place.locality?.isNotEmpty == true)
            ? place.locality
            : (place.subAdministrativeArea?.isNotEmpty == true)
            ? place.subAdministrativeArea
            : place.administrativeArea;
        final country = place.country;
        if (city != null &&
            city.isNotEmpty &&
            country != null &&
            country.isNotEmpty) {
          return '$city، $country';
        }
        return city ?? country ?? fallback ?? 'غير معروف';
      }
      return fallback ?? 'غير معروف';
    } catch (e) {
      debugPrint('Geocoding error: $e');
      return fallback ?? 'غير محدد';
    }
  }

  /// قراءة جدول السنة المخزن محليًا
  static Map<String, PrayerTimes>? _decodeCachedDays(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return null;
    try {
      final decoded = json.decode(rawJson);
      if (decoded is Map) {
        final map = <String, PrayerTimes>{};
        decoded.forEach((k, v) {
          if (v is Map) {
            map[k.toString()] = PrayerTimes.fromJson(
              Map<String, dynamic>.from(v),
            );
          }
        });
        return map.isNotEmpty ? map : null;
      }
    } catch (e) {
      debugPrint('Error decoding cached prayer days: $e');
    }
    return null;
  }

  /// بناء حزمة مواقيت اليوم والغد والأمس و7 أيام قادمة من جدول السنة
  static PrayerLocationBundle _buildBundleFromSchedule({
    required Map<String, PrayerTimes> schedule,
    required String cityName,
    required bool isFromGps,
  }) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final yesterdayDate = todayDate.subtract(const Duration(days: 1));
    final tomorrowDate = todayDate.add(const Duration(days: 1));

    final todayTimes =
        schedule[_dateKey(todayDate)] ?? PrayerTimes.defaultTimes();
    final tomorrowTimes = schedule[_dateKey(tomorrowDate)];
    final yesterdayTimes = schedule[_dateKey(yesterdayDate)];

    final upcoming = <DateTime, PrayerTimes>{};
    for (int offset = 0; offset < 7; offset++) {
      final d = todayDate.add(Duration(days: offset));
      final pt = schedule[_dateKey(d)];
      if (pt != null) {
        upcoming[d] = pt;
      }
    }

    return PrayerLocationBundle(
      today: todayTimes,
      tomorrow: tomorrowTimes,
      yesterday: yesterdayTimes,
      upcomingDays: upcoming,
      cityName: cityName,
      isFromGps: isFromGps,
    );
  }

  /// الدالة الرئيسية الموحّدة: تحدد المدينة عبر GPS وتجلب/تخزّن المواقيت الدقيقة
  static Future<PrayerLocationBundle> getPrayerTimesBundle({
    bool forceRefresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final currentYear = now.year;
    final tzOffsetStr = _formatTimezoneOffset(now.timeZoneOffset);

    final cachedLat = prefs.getDouble(_keyCachedLat);
    final cachedLng = prefs.getDouble(_keyCachedLng);
    final cachedCity = prefs.getString(_keyCachedCity);
    final cachedYear = prefs.getInt(_keyCachedYear);
    final cachedTz = prefs.getString(_keyCachedTz);
    final cachedSchedule = _decodeCachedDays(
      prefs.getString(_keyCachedDaysJson),
    );

    // 1. محاولة الحصول على موقع GPS الحالي
    final position = await getCurrentLocation();

    if (position != null) {
      final lat = position.latitude;
      final lng = position.longitude;

      // التحقق هل الموقع لم يتغير بشكل ملحوظ (< ~5 كم) مع تطابق السنة والمنطقة الزمنية
      final bool sameLocation =
          cachedLat != null &&
          cachedLng != null &&
          (lat - cachedLat).abs() < 0.05 &&
          (lng - cachedLng).abs() < 0.05;

      final bool cacheValid =
          !forceRefresh &&
          sameLocation &&
          cachedYear == currentYear &&
          cachedTz == tzOffsetStr &&
          cachedSchedule != null &&
          cachedSchedule.containsKey(_dateKey(now));

      if (cacheValid) {
        final city = (cachedCity != null && cachedCity.isNotEmpty)
            ? cachedCity
            : await _resolveCityName(lat, lng);
        if (city != cachedCity) {
          await prefs.setString(_keyCachedCity, city);
        }
        return _buildBundleFromSchedule(
          schedule: cachedSchedule,
          cityName: city,
          isFromGps: true,
        );
      }

      // جلب اسم المدينة وجدول السنة بالتوازي
      final cityFuture = _resolveCityName(lat, lng, fallback: cachedCity);
      final scheduleFuture = _fetchYearSchedule(
        latitude: lat,
        longitude: lng,
        year: currentYear,
        tzOffsetStr: tzOffsetStr,
      );

      final cityName = await cityFuture;
      var schedule = await scheduleFuture;

      // إذا كنا في آخر أيام السنة (أواخر ديسمبر)، نجلب بداية السنة التالية أيضًا
      if (schedule != null && now.month == 12 && now.day >= 25) {
        final nextYearSchedule = await _fetchYearSchedule(
          latitude: lat,
          longitude: lng,
          year: currentYear + 1,
          tzOffsetStr: tzOffsetStr,
        );
        if (nextYearSchedule != null) {
          schedule.addAll(nextYearSchedule);
        }
      }

      if (schedule != null) {
        // حفظ في الذاكرة المحلية للعمل السريع وبدون إنترنت
        final encoded = json.encode(
          schedule.map((k, v) => MapEntry(k, v.toJson())),
        );
        await Future.wait([
          prefs.setDouble(_keyCachedLat, lat),
          prefs.setDouble(_keyCachedLng, lng),
          prefs.setString(_keyCachedCity, cityName),
          prefs.setInt(_keyCachedYear, currentYear),
          prefs.setString(_keyCachedTz, tzOffsetStr),
          prefs.setString(_keyCachedDaysJson, encoded),
        ]);

        return _buildBundleFromSchedule(
          schedule: schedule,
          cityName: cityName,
          isFromGps: true,
        );
      }

      // في حال فشل الاتصال بالإنترنت لكن لدينا جدول مخزن لنفس الموقع
      if (cachedSchedule != null) {
        return _buildBundleFromSchedule(
          schedule: cachedSchedule,
          cityName: cityName,
          isFromGps: true,
        );
      }
    }

    // 2. في حال تعذر GPS الآن، استخدم آخر موقع GPS مخزن مسبقًا
    if (cachedLat != null && cachedLng != null) {
      if (cachedSchedule != null &&
          cachedYear == currentYear &&
          cachedTz == tzOffsetStr &&
          cachedSchedule.containsKey(_dateKey(now))) {
        return _buildBundleFromSchedule(
          schedule: cachedSchedule,
          cityName: cachedCity ?? 'آخر موقع محفوظ',
          isFromGps: true,
        );
      }

      // تجديد جدول السنة للإحداثيات المحفوظة إن تغيرت السنة
      final refreshed = await _fetchYearSchedule(
        latitude: cachedLat,
        longitude: cachedLng,
        year: currentYear,
        tzOffsetStr: tzOffsetStr,
      );
      if (refreshed != null) {
        final encoded = json.encode(
          refreshed.map((k, v) => MapEntry(k, v.toJson())),
        );
        await Future.wait([
          prefs.setInt(_keyCachedYear, currentYear),
          prefs.setString(_keyCachedTz, tzOffsetStr),
          prefs.setString(_keyCachedDaysJson, encoded),
        ]);
        return _buildBundleFromSchedule(
          schedule: refreshed,
          cityName: cachedCity ?? 'آخر موقع محفوظ',
          isFromGps: true,
        );
      }
    }

    // 3. احتياطي أخير
    return PrayerLocationBundle(
      today: PrayerTimes.defaultTimes(),
      cityName: 'غير محدد (فعّل GPS)',
      isFromGps: false,
    );
  }

  /// Fetch prayer times from API
  static Future<PrayerTimes?> fetchPrayerTimes({
    required double latitude,
    required double longitude,
    int? timezoneOffset,
    String method = 'Makkah',
  }) async {
    final now = DateTime.now();
    final tzStr = timezoneOffset != null
        ? (timezoneOffset >= 0 ? '+$timezoneOffset' : '$timezoneOffset')
        : _formatTimezoneOffset(now.timeZoneOffset);

    final schedule = await _fetchYearSchedule(
      latitude: latitude,
      longitude: longitude,
      year: now.year,
      tzOffsetStr: tzStr,
      method: method,
    );

    return schedule?[_dateKey(now)];
  }

  /// Fetch Monthly Prayer times
  static Future<List<PrayerTimes>> fetchMonthlyPrayerTimes({
    required double latitude,
    required double longitude,
    int? timezoneOffset,
    String method = 'Makkah',
  }) async {
    final now = DateTime.now();
    final tzStr = timezoneOffset != null
        ? (timezoneOffset >= 0 ? '+$timezoneOffset' : '$timezoneOffset')
        : _formatTimezoneOffset(now.timeZoneOffset);

    final schedule = await _fetchYearSchedule(
      latitude: latitude,
      longitude: longitude,
      year: now.year,
      tzOffsetStr: tzStr,
      method: method,
    );

    return schedule?.values.toList() ?? [];
  }

  /// Get prayer times with location
  static Future<PrayerTimes> getPrayerTimesWithLocation() async {
    final bundle = await getPrayerTimesBundle();
    return bundle.today;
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
    final bundle = await getPrayerTimesBundle();
    return bundle.cityName;
  }
}
