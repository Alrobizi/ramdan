import 'dart:io';

import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:ramdan/services/prayer_times_service.dart';

/// خدمة إشعارات الأذان المتقدمة
/// تعمل حتى عند إغلاق التطبيق
class AdhanNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // معرفات الإشعارات
  static const int _fajrNotificationId = 1001; // السحور
  static const int _maghribNotificationId = 1002; // الإفطار
  static const int _fajrReminderNotificationId = 1003; // تذكير السحور
  static const int _maghribReminderNotificationId = 1004; // تذكير الإفطار

  // مفاتيح التخزين
  static const String _keyAdhanEnabled = 'adhan_enabled';
  static const String _keySuhoorReminderEnabled = 'suhoor_reminder_enabled';
  static const String _keyIftarReminderEnabled = 'iftar_reminder_enabled';
  static const String _keySuhoorReminderMinutes = 'suhoor_reminder_minutes';
  static const String _keyIftarReminderMinutes = 'iftar_reminder_minutes';

  /// تهيئة الخدمة
  static Future<void> initialize() async {
    if (kIsWeb) return;

    // تهيئة المنطقة الزمنية
    tz_data.initializeTimeZones();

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

    debugPrint('🔔 تم تهيئة خدمة إشعارات الأذان');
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
    // يمكن إضافة منطق لفتح شاشة معينة
  }

  /// جدولة إشعارات اليوم
  static Future<void> scheduleTodayNotifications() async {
    if (kIsWeb) return;

    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_keyAdhanEnabled) ?? true;

    if (!isEnabled) {
      debugPrint('⚠️ إشعارات الأذان معطلة');
      return;
    }

    try {
      // جلب أوقات الصلاة
      final prayerTimes = await PrayerTimesService.getPrayerTimesWithLocation();
      final prayers = prayerTimes.getTodayPrayers();

      final now = DateTime.now();

      // جدولة أذان الفجر (السحور)
      final fajrTime = prayers['Fajr'];
      if (fajrTime != null && fajrTime.isAfter(now)) {
        await _scheduleAdhanNotification(
          id: _fajrNotificationId,
          title: '🌙 أذان الفجر - وقت السحور',
          body: 'حان وقت أذان الفجر\nانتهى وقت السحور - صيام مبارك',
          scheduledTime: fajrTime,
          channelId: 'fajr_adhan_channel',
          payload: 'fajr',
        );

        // تذكير قبل الفجر
        final suhoorReminderEnabled =
            prefs.getBool(_keySuhoorReminderEnabled) ?? true;
        final suhoorMinutes = prefs.getInt(_keySuhoorReminderMinutes) ?? 30;

        if (suhoorReminderEnabled) {
          final reminderTime = fajrTime.subtract(
            Duration(minutes: suhoorMinutes),
          );
          if (reminderTime.isAfter(now)) {
            await _scheduleReminderNotification(
              id: _fajrReminderNotificationId,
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
          id: _maghribNotificationId,
          title: '🌅 أذان المغرب - وقت الإفطار',
          body: 'حان وقت أذان المغرب\nإفطار شهي! اللهم لك صمت وعلى رزقك أفطرت',
          scheduledTime: maghribTime,
          channelId: 'maghrib_adhan_channel',
          payload: 'maghrib',
        );

        // تذكير قبل المغرب
        final iftarReminderEnabled =
            prefs.getBool(_keyIftarReminderEnabled) ?? true;
        final iftarMinutes = prefs.getInt(_keyIftarReminderMinutes) ?? 15;

        if (iftarReminderEnabled) {
          final reminderTime = maghribTime.subtract(
            Duration(minutes: iftarMinutes),
          );
          if (reminderTime.isAfter(now)) {
            await _scheduleReminderNotification(
              id: _maghribReminderNotificationId,
              title: '⏰ تذكير الإفطار',
              body: 'باقي $iftarMinutes دقيقة على أذان المغرب\nجهز إفطارك!',
              scheduledTime: reminderTime,
              payload: 'iftar_reminder',
            );
          }
        }
      }

      debugPrint('✅ تم جدولة إشعارات اليوم');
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
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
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

    // تحويل الوقت إلى TZDateTime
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
    const androidDetails = AndroidNotificationDetails(
      'reminder_channel',
      'تذكيرات رمضان',
      channelDescription: 'تذكيرات ما قبل الأذان',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(''),
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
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

  /// إعادة جدولة الإشعارات (تُستدعى عند فتح التطبيق)
  static Future<void> rescheduleNotifications() async {
    await cancelAllNotifications();
    await scheduleTodayNotifications();
    debugPrint('🔄 تم إعادة جدولة الإشعارات');
  }
}
