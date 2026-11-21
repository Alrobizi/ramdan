import 'dart:io';

import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:ramdan/services/prayer_times_service.dart';

/// خدمة إشعارات الأذان المتقدمة
/// تعمل حتى عند إغلاق التطبيق وتجدول الأيام القادمة وفق موقع GPS والتاريخ الهجري
class AdhanNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  // معرفات الإشعارات الأساسية (تُضاف إليها إزاحة اليوم: dayOffset * 10)
  static const int _baseId = 1000;
  static const int _typeFajr = 1; // أذان الفجر / السحور
  static const int _typeMaghrib = 2; // أذان المغرب / الإفطار
  static const int _typeFajrReminder = 3; // تذكير السحور
  static const int _typeMaghribReminder = 4; // تذكير الإفطار

  // مفاتيح التخزين
  static const String _keyAdhanEnabled = 'adhan_enabled';
  static const String _keySuhoorReminderEnabled = 'suhoor_reminder_enabled';
  static const String _keyIftarReminderEnabled = 'iftar_reminder_enabled';
  static const String _keySuhoorReminderMinutes = 'suhoor_reminder_minutes';
  static const String _keyIftarReminderMinutes = 'iftar_reminder_minutes';

  /// تهيئة الخدمة
  static Future<void> initialize() async {
    if (kIsWeb) return;

    // تهيئة المنطقة الزمنية ومطابقتها مع الجهاز
    if (!_isInitialized) {
      tz_data.initializeTimeZones();
      _configureLocalTimeZone();
    }

    // إعدادات Android — الأيقونة يجب أن تكون أيقونة التطبيق
    // (launcher_icon مولّدة من assets/images/ico.png عبر flutter_launcher_icons)
    // وليس ic_launcher الافتراضي (شعار Flutter)
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    // إعدادات iOS
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // إنشاء قنوات الإشعارات لـ Android
    await _createNotificationChannels();

    _isInitialized = true;
    debugPrint('🔔 تم تهيئة خدمة إشعارات الأذان');
  }

  /// ضبط المنطقة الزمنية المحلية لتتطابق مع إزاحة الجهاز
  static void _configureLocalTimeZone() {
    try {
      final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
      for (final location in tz.timeZoneDatabase.locations.values) {
        if (location.currentTimeZone.offset == offsetMs) {
          tz.setLocalLocation(location);
          return;
        }
      }
    } catch (e) {
      debugPrint('⚠️ تعذر ضبط المنطقة الزمنية المحلية تلقائيًا: $e');
    }
  }

  /// إنشاء قنوات الإشعارات
  static Future<void> _createNotificationChannels() async {
    if (!Platform.isAndroid) return;

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin == null) return;

    // قناة أذان الفجر (السحور)
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'fajr_adhan_channel',
        'أذان الفجر - السحور',
        description: 'إشعارات أذان الفجر ووقت السحور',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('adhan'),
        enableVibration: true,
        enableLights: true,
      ),
    );

    // قناة أذان المغرب (الإفطار)
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'maghrib_adhan_channel',
        'أذان المغرب - الإفطار',
        description: 'إشعارات أذان المغرب ووقت الإفطار',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('adhan'),
        enableVibration: true,
        enableLights: true,
      ),
    );

    // قناة التذكيرات
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'reminder_channel',
        'تذكيرات رمضان',
        description: 'تذكيرات ما قبل الأذان',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    debugPrint('📢 تم إنشاء قنوات الإشعارات');
  }

  /// معالجة النقر على الإشعار
  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('📱 تم النقر على الإشعار: ${response.payload}');
  }

  /// جدولة إشعارات اليوم والأيام القادمة (حتى 7 أيام) بناءً على GPS
  static Future<void> scheduleTodayNotifications({
    PrayerLocationBundle? bundle,
  }) async {
    if (kIsWeb) return;

    if (!_isInitialized) {
      await initialize();
    }

    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_keyAdhanEnabled) ?? true;

    if (!isEnabled) {
      debugPrint('⚠️ إشعارات الأذان معطلة');
      return;
    }

    try {
      final resolvedBundle =
          bundle ?? await PrayerTimesService.getPrayerTimesBundle();
      final now = DateTime.now();

      final suhoorReminderEnabled =
          prefs.getBool(_keySuhoorReminderEnabled) ?? true;
      final suhoorMinutes = prefs.getInt(_keySuhoorReminderMinutes) ?? 30;
      final iftarReminderEnabled =
          prefs.getBool(_keyIftarReminderEnabled) ?? true;
      final iftarMinutes = prefs.getInt(_keyIftarReminderMinutes) ?? 15;

      // بناء قائمة الأيام للجدولة (حتى 7 أيام قادمة من جدول GPS السنوي)
      final Map<DateTime, PrayerTimes> daysToSchedule = {};
      if (resolvedBundle.upcomingDays.isNotEmpty) {
        daysToSchedule.addAll(resolvedBundle.upcomingDays);
      } else {
        final todayDate = DateTime(now.year, now.month, now.day);
        daysToSchedule[todayDate] = resolvedBundle.today;
        daysToSchedule[todayDate.add(const Duration(days: 1))] =
            resolvedBundle.tomorrow ?? resolvedBundle.today;
      }

      // إلغاء الإشعارات القديمة قبل إعادة الجدولة بدقة
      await cancelAllNotifications();

      final sortedDates = daysToSchedule.keys.toList()..sort();
      int scheduledCount = 0;

      for (int dayIndex = 0; dayIndex < sortedDates.length; dayIndex++) {
        final date = sortedDates[dayIndex];
        final prayerTimes = daysToSchedule[date]!;
        final prayers = prayerTimes.getTodayPrayers(forDate: date);
        final idOffset = _baseId + (dayIndex * 10);

        // جدولة أذان الفجر (السحور)
        final fajrTime = prayers['Fajr'];
        if (fajrTime != null && fajrTime.isAfter(now)) {
          await _scheduleAdhanNotification(
            id: idOffset + _typeFajr,
            title: '🌙 أذان الفجر - وقت السحور',
            body: 'حان وقت أذان الفجر\nانتهى وقت السحور - صيام مبارك',
            scheduledTime: fajrTime,
            channelId: 'fajr_adhan_channel',
            payload: 'fajr',
          );
          scheduledCount++;

          if (suhoorReminderEnabled) {
            final reminderTime = fajrTime.subtract(
              Duration(minutes: suhoorMinutes),
            );
            if (reminderTime.isAfter(now)) {
              await _scheduleReminderNotification(
                id: idOffset + _typeFajrReminder,
                title: '⏰ تذكير السحور',
                body:
                    'باقي $suhoorMinutes دقيقة على أذان الفجر\nسارع بتناول سحورك!',
                scheduledTime: reminderTime,
                payload: 'suhoor_reminder',
              );
            }
          }
        }

        // جدولة أذان المغرب (الإفطار)
        final maghribTime = prayers['Maghrib'];
        if (maghribTime != null && maghribTime.isAfter(now)) {
          await _scheduleAdhanNotification(
            id: idOffset + _typeMaghrib,
            title: '🌅 أذان المغرب - وقت الإفطار',
            body: 'حان وقت أذان المغرب\nإفطار شهي! اللهم لك صمت وعلى رزقك أفطرت',
            scheduledTime: maghribTime,
            channelId: 'maghrib_adhan_channel',
            payload: 'maghrib',
          );
          scheduledCount++;

          if (iftarReminderEnabled) {
            final reminderTime = maghribTime.subtract(
              Duration(minutes: iftarMinutes),
            );
            if (reminderTime.isAfter(now)) {
              await _scheduleReminderNotification(
                id: idOffset + _typeMaghribReminder,
                title: '⏰ تذكير الإفطار',
                body: 'باقي $iftarMinutes دقيقة على أذان المغرب\nجهز إفطارك!',
                scheduledTime: reminderTime,
                payload: 'iftar_reminder',
              );
            }
          }
        }
      }

      debugPrint(
        '✅ تم جدولة $scheduledCount أذان للأيام القادمة (${resolvedBundle.cityName})',
      );
    } catch (e) {
      debugPrint('❌ خطأ في جدولة الإشعارات: $e');
    }
  }

  /// جدولة إشعار الأذان
  static Future<void> _scheduleAdhanNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required String channelId,
    required String payload,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelId == 'fajr_adhan_channel' ? 'أذان الفجر' : 'أذان المغرب',
      channelDescription: 'إشعار الأذان',
      importance: Importance.max,
      priority: Priority.max,
      sound: const RawResourceAndroidNotificationSound('adhan'),
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'رمضان كريم 🌙',
      ),
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      autoCancel: false,
      ongoing: false,
      colorized: true,
      color: const Color(0xFF0D5D40),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'adhan.mp3',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // تحويل الوقت إلى TZDateTime بدقة
    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tzScheduledTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    debugPrint('📅 تم جدولة إشعار: $title في ${scheduledTime.toString()}');
  }

  /// جدولة إشعار تذكير
  static Future<void> _scheduleReminderNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required String payload,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      'reminder_channel',
      'تذكيرات رمضان',
      channelDescription: 'تذكيرات ما قبل الأذان',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
      ),
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tzScheduledTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    debugPrint('📅 تم جدولة تذكير: $title في ${scheduledTime.toString()}');
  }

  /// إلغاء جميع الإشعارات المجدولة
  static Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
    debugPrint('🚫 تم إلغاء جميع الإشعارات');
  }

  /// إلغاء إشعار محدد
  static Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
    debugPrint('🚫 تم إلغاء الإشعار: $id');
  }

  /// تفعيل/تعطيل إشعارات الأذان
  static Future<void> setAdhanEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAdhanEnabled, enabled);

    if (enabled) {
      await scheduleTodayNotifications();
    } else {
      await cancelAllNotifications();
    }

    debugPrint('🔔 إشعارات الأذان: ${enabled ? 'مفعلة' : 'معطلة'}');
  }

  /// الحصول على حالة تفعيل الإشعارات
  static Future<bool> isAdhanEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyAdhanEnabled) ?? true;
  }

  /// تفعيل/تعطيل تذكير السحور
  static Future<void> setSuhoorReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySuhoorReminderEnabled, enabled);
    await scheduleTodayNotifications();
  }

  /// تفعيل/تعطيل تذكير الإفطار
  static Future<void> setIftarReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIftarReminderEnabled, enabled);
    await scheduleTodayNotifications();
  }

  /// تعيين وقت تذكير السحور (بالدقائق قبل الفجر)
  static Future<void> setSuhoorReminderMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keySuhoorReminderMinutes, minutes);
    await scheduleTodayNotifications();
  }

  /// تعيين وقت تذكير الإفطار (بالدقائق قبل المغرب)
  static Future<void> setIftarReminderMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyIftarReminderMinutes, minutes);
    await scheduleTodayNotifications();
  }

  /// الحصول على إعدادات التذكيرات
  static Future<Map<String, dynamic>> getReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'adhanEnabled': prefs.getBool(_keyAdhanEnabled) ?? true,
      'suhoorReminderEnabled': prefs.getBool(_keySuhoorReminderEnabled) ?? true,
      'iftarReminderEnabled': prefs.getBool(_keyIftarReminderEnabled) ?? true,
      'suhoorReminderMinutes': prefs.getInt(_keySuhoorReminderMinutes) ?? 30,
      'iftarReminderMinutes': prefs.getInt(_keyIftarReminderMinutes) ?? 15,
    };
  }

  /// اختبار الإشعار فوراً
  static Future<void> testNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'test_channel',
      'اختبار',
      channelDescription: 'إشعار اختبار',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('adhan'),
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      9999,
      '🧪 اختبار إشعار الأذان',
      'إذا ظهر هذا الإشعار مع صوت الأذان، فالإعدادات صحيحة!',
      details,
    );

    debugPrint('🧪 تم إرسال إشعار الاختبار');
  }

  /// إعادة جدولة الإشعارات (تُستدعى عند فتح التطبيق أو تحديث موقع GPS)
  static Future<void> rescheduleNotifications({
    PrayerLocationBundle? bundle,
  }) async {
    await scheduleTodayNotifications(bundle: bundle);
    debugPrint('🔄 تم إعادة جدولة الإشعارات');
  }
}
