import 'package:flutter_test/flutter_test.dart';
import 'package:ramdan/services/prayer_times_service.dart';

void main() {
  group('PrayerTimes parsing & formatting', () {
    test('fromApiDay parses actual fajr and maghrib without hardcoding', () {
      final apiDay = {
        'date': '2026-03-01',
        'times': [
          '05:24',
          '06:41',
          '12:31',
          '15:52',
          '18:20',
          '18:20',
          '19:50',
        ],
      };

      final times = PrayerTimes.fromApiDay(apiDay);
      expect(times.fajr, '05:24');
      expect(times.sunrise, '06:41');
      expect(times.dhuhr, '12:31');
      expect(times.asr, '15:52');
      expect(times.maghrib, '18:20');
      expect(times.isha, '19:50');
      expect(times.date, '2026-03-01');
    });

    test('toJson and fromJson roundtrip preserves all fields', () {
      final original = PrayerTimes(
        fajr: '04:42',
        sunrise: '06:05',
        dhuhr: '12:18',
        asr: '15:44',
        maghrib: '18:31',
        isha: '20:01',
        date: '2026-06-15',
      );

      final restored = PrayerTimes.fromJson(original.toJson());
      expect(restored.fajr, '04:42');
      expect(restored.maghrib, '18:31');
      expect(restored.date, '2026-06-15');
    });

    test('formatTo12HourArabic formats 24h times accurately', () {
      expect(PrayerTimes.formatTo12HourArabic('05:10'), '5:10 ص');
      expect(PrayerTimes.formatTo12HourArabic('18:07'), '6:07 م');
      expect(PrayerTimes.formatTo12HourArabic('00:15'), '12:15 ص');
      expect(PrayerTimes.formatTo12HourArabic('12:30'), '12:30 م');
    });

    test('getDateTime builds accurate DateTime for a target date', () {
      final times = PrayerTimes(
        fajr: '04:55',
        sunrise: '06:15',
        dhuhr: '12:20',
        asr: '15:40',
        maghrib: '18:25',
        isha: '19:55',
      );

      final targetDate = DateTime(2026, 3, 15);
      final fajrDt = times.getDateTime(times.fajr, forDate: targetDate);
      final maghribDt = times.getDateTime(times.maghrib, forDate: targetDate);

      expect(fajrDt, DateTime(2026, 3, 15, 4, 55));
      expect(maghribDt, DateTime(2026, 3, 15, 18, 25));
      expect(maghribDt!.difference(fajrDt!), const Duration(hours: 13, minutes: 30));
    });
  });
}
