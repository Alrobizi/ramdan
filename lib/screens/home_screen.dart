import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marquee/marquee.dart';
import 'package:hijri/hijri_calendar.dart';

import 'package:ramdan/services/adhan_notification_service.dart';
import 'package:ramdan/services/prayer_times_service.dart';
import 'package:ramdan/services/ramdan_audio_service.dart';
import 'package:ramdan/services/settings_service.dart';
import 'package:ramdan/screens/settings_screen.dart';
import 'package:ramdan/theme/app_theme.dart';

import 'package:ramdan/widgets/glowing_countdown_timer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PrayerTimes? _prayerTimes;
  bool _isLoadingTimes = true;
  String _locationName = "جاري تحديد الموقع...";

  // Audio & Alert Logic
  final RamadanAudioService _audioService = RamadanAudioService();
  final SettingsService _settingsService = SettingsService();
  Timer? _timer;
  DateTime? _lastAlertTime;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioService.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        PrayerTimesService.getPrayerTimesWithLocation(),
        PrayerTimesService.getCurrentCity(),
      ]);

      if (mounted) {
        setState(() {
          _prayerTimes = results[0] as PrayerTimes;
          _locationName = results[1] as String;
          _isLoadingTimes = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading prayer times: $e');
      // فشل الموقع/الشبكة لا يجب أن يعلّق الشاشة — اعرض الأوقات الافتراضية
      if (mounted) {
        setState(() {
          _prayerTimes = PrayerTimes.defaultTimes();
          _locationName = 'غير محدد';
          _isLoadingTimes = false;
        });
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_prayerTimes != null) {
        _checkPrayers();
      }
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _checkPrayers() async {
    // Check setting first
    final shouldPlay = await _settingsService.getPlayAdhanSound();
    if (!shouldPlay) return;

    final now = DateTime.now();
    // Prevent double triggering in the same minute
    if (_lastAlertTime != null &&
        now.difference(_lastAlertTime!).inMinutes < 1 &&
        now.minute == _lastAlertTime!.minute) {
      return;
    }

    // Parse times
    final maghrib = _parseTime(_prayerTimes!.maghrib);
    final fajr = _parseTime(_prayerTimes!.fajr);

    if (maghrib == null && fajr == null) return;

    // منع الأذان المزدوج: عندما تكون إشعارات الأذان مفعّلة فهي التي
    // تُصدر صوت الأذان (يعمل حتى مع التطبيق مغلقًا)، فيصمت المشغّل الداخلي.
    // وإن كانت معطّلة، يشغّل الصوت الداخلي ليظل الأذان مسموعًا مرة واحدة.
    final notificationsAdhanEnabled =
        await AdhanNotificationService.isAdhanEnabled();
    final playSound = !notificationsAdhanEnabled;

    if (maghrib != null && _isTimeNow(now, maghrib)) {
      _triggerAlert(
        "موعد الإفطار",
        "حان الآن موعد أذان المغرب",
        playSound: playSound,
      );
    } else if (fajr != null && _isTimeNow(now, fajr)) {
      _triggerAlert(
        "موعد السحور/الفجر",
        "حان الآن موعد أذان الفجر",
        playSound: playSound,
      );
    }
  }

  bool _isTimeNow(DateTime now, DateTime target) {
    return now.hour == target.hour && now.minute == target.minute;
  }

  DateTime? _parseTime(String timeStr) {
    // Expected format HH:mm (24h) or H:mm ... needs robust parsing
    try {
      final parts = timeStr.split(':');
      final now = DateTime.now();
      return DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(parts[0].trim()),
        int.parse(parts[1].trim()),
      );
    } catch (e) {
      return null;
    }
  }

  void _triggerAlert(String title, String message, {bool playSound = true}) {
    _lastAlertTime = DateTime.now();
    // تشغيل الصوت الداخلي فقط عندما تكون إشعارات الأذان معطّلة.
    // عندما تكون مفعّلة فهي (نظام الإشعارات) مصدر صوت الأذان الوحيد،
    // وتشغيل الصوت هنا يعني أذانًا مزدوجًا.
    if (playSound) {
      _audioService.playRamadanSound();
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(
              Icons.access_time_filled,
              color: AppTheme.primaryEmerald,
            ),
            const SizedBox(width: 10),
            Text(title, style: GoogleFonts.amiri(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message, style: GoogleFonts.poppins(fontSize: 16)),
        actions: [
          // "Continue" (Dismiss dialog, keep playing? Or just OK?)
          // User asked for "Refuse" (Stop) or "Continue".
          // I will interpret "Continue" as "Let it play" (Close dialog only).
          // And "Stop" as Stop sound.
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Sound continues playing
            },
            child: Text(
              "استمرار", // Continue
              style: GoogleFonts.poppins(color: AppTheme.primaryGold),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryEmerald,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              _audioService.stopSound();
              Navigator.pop(context);
            },
            child: Text(
              "إيقاف الصوت", // Stop/Refuse
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// حساب التاريخ الهجري باستخدام مكتبة hijri
  String _getHijriDate() {
    HijriCalendar.setLocal('ar');
    final hijri = HijriCalendar.now();

    // تحويل الأرقام إلى أرقام عربية شرقية
    String toArabicNumerals(int number) {
      const Map<String, String> arabicDigits = {
        '0': '٠',
        '1': '١',
        '2': '٢',
        '3': '٣',
        '4': '٤',
        '5': '٥',
        '6': '٦',
        '7': '٧',
        '8': '٨',
        '9': '٩',
      };
      return number
          .toString()
          .split('')
          .map((d) => arabicDigits[d] ?? d)
          .join();
    }

    return '${toArabicNumerals(hijri.hDay)} ${hijri.longMonthName} ${toArabicNumerals(hijri.hYear)} هـ';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    DateTime targetIftar =
        _prayerTimes != null && _prayerTimes!.maghrib.isNotEmpty
        ? (_parseTime(_prayerTimes!.maghrib) ??
              DateTime.now().copyWith(hour: 18, minute: 7, second: 0))
        : DateTime.now().copyWith(hour: 18, minute: 7, second: 0);
    targetIftar = DateTime(
      now.year,
      now.month,
      now.day,
      targetIftar.hour,
      targetIftar.minute,
    );

    DateTime targetSuhoor =
        _prayerTimes != null && _prayerTimes!.fajr.isNotEmpty
        ? (_parseTime(_prayerTimes!.fajr) ??
              DateTime.now().copyWith(hour: 5, minute: 10, second: 0))
        : DateTime.now().copyWith(hour: 5, minute: 10, second: 0);
    targetSuhoor = DateTime(
      now.year,
      now.month,
      now.day,
      targetSuhoor.hour,
      targetSuhoor.minute,
    );

    // If we've already passed today's Suhoor time, target tomorrow's Suhoor.
    if (now.isAfter(targetSuhoor)) {
      targetSuhoor = targetSuhoor.add(const Duration(days: 1));
    }

    final durationUntilIftar = targetIftar.difference(now);
    final isIftarTimer =
        durationUntilIftar.inSeconds > 0 &&
        durationUntilIftar.inSeconds <= 5 * 3600;

    final durationUntilSuhoor = targetSuhoor.difference(now);
    final isSuhoorTimer =
        durationUntilSuhoor.inSeconds > 0 &&
        durationUntilSuhoor.inSeconds <= 5 * 3600;

    // Determine target time and label. If neither is active, show the next upcoming one at "00:00:00"
    // For simplicity, if not in either 5h window, we can just show next prayer at 00:00:00.
    final timerTargetTime = isIftarTimer
        ? targetIftar
        : (isSuhoorTimer
              ? targetSuhoor
              : (now.isBefore(targetIftar) ? targetIftar : targetSuhoor));
    final timerLabel = isIftarTimer
        ? "الوقت المتبقي للإفطار"
        : (isSuhoorTimer
              ? "الوقت المتبقي للامساك"
              : (now.isBefore(targetIftar)
                    ? "الوقت المتبقي للإفطار"
                    : "الوقت المتبقي للامساك"));

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // 1. Premium Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0D5D40), // Emerald
                  Color(0xFF052419), // Dark Emerald
                  Color(0xFF000000), // Blackish
                ],
              ),
            ),
          ),

          // Decorative Elements (Blobs)
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primaryGold.withOpacity(0.1),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGold.withOpacity(0.1),
                    blurRadius: 100,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),

          // 2. Main Content (No Scroll)
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Section
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "رمضان كريم",
                            style: GoogleFonts.amiri(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGold,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.5),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _locationName,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Settings Button
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SettingsScreen(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Centerpiece: Timer
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // التاريخ الهجري
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: AppTheme.primaryGold.withOpacity(0.4),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryGold.withOpacity(0.1),
                              blurRadius: 15,
                              spreadRadius: -2,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: AppTheme.primaryGold,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _getHijriDate(),
                              style: GoogleFonts.amiri(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                height: 1.2,
                                shadows: [
                                  Shadow(
                                    color: AppTheme.primaryGold.withOpacity(
                                      0.5,
                                    ),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // The Glowing Timer
                      GlowingCountdownTimer(
                        targetTime: timerTargetTime,
                        label: timerLabel,
                      ),

                      const Spacer(flex: 1), // Reduced top spacer for balance
                      // Golden News Ticker - Ramadan Duas
                      Container(
                        height: 50,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGold.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: AppTheme.primaryGold.withOpacity(0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryGold.withOpacity(0.05),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(25),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                            child: Row(
                              children: [
                                // Icon with glow
                                Container(
                                  width: 40,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryGold.withOpacity(
                                      0.2,
                                    ),
                                    borderRadius: const BorderRadius.only(
                                      topRight: Radius.circular(25),
                                      bottomRight: Radius.circular(25),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: AppTheme.primaryGold,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Scrolling Text
                                Expanded(
                                  child: Marquee(
                                    text:
                                        "اللهم إنك عفو تحب العفو فاعف عنا  ☪  ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار  ☪  اللهم تقبل صيامنا وقيامنا  ☪  سبحان الله والحمد لله ولا إله إلا الله والله أكبر",
                                    style: GoogleFonts.amiri(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    scrollAxis: Axis.horizontal,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    blankSpace: 20.0,
                                    velocity: 30.0,
                                    pauseAfterRound: const Duration(seconds: 1),
                                    startPadding: 10.0,
                                    accelerationDuration: const Duration(
                                      seconds: 1,
                                    ),
                                    accelerationCurve: Curves.linear,
                                    decelerationDuration: const Duration(
                                      milliseconds: 500,
                                    ),
                                    decelerationCurve: Curves.easeOut,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const Spacer(flex: 3), // Bottom buffer
                    ],
                  ),
                ),

                // Bottom Section: Prayer Times (Horizontal Scroll)
                Container(
                  height: 140, // Fixed reduced height
                  margin: const EdgeInsets.only(bottom: 55),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          // Golden Glass Effect
                          color: AppTheme.primaryGold.withOpacity(0.1),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.primaryGold.withOpacity(0.15),
                              AppTheme.primaryGold.withOpacity(0.05),
                            ],
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(30),
                            topRight: Radius.circular(30),
                          ),
                          border: Border(
                            top: BorderSide(
                              color: AppTheme.primaryGold.withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryGold.withOpacity(0.05),
                              blurRadius: 20,
                              offset: const Offset(0, -5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Text(
                                "أوقات الصلاة",
                                style: GoogleFonts.amiri(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(child: _buildPrayerList()),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerList() {
    if (_isLoadingTimes) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryGold),
      );
    }

    final prayers = [
      {
        'name': 'الفجر',
        'time': _prayerTimes?.fajr,
        'icon': Icons.wb_twilight_rounded,
      },
      {
        'name': 'الشروق',
        'time': _prayerTimes?.sunrise,
        'icon': Icons.wb_sunny_rounded,
      },
      {
        'name': 'الظهر',
        'time': _prayerTimes?.dhuhr,
        'icon': Icons.wb_sunny_outlined,
      },
      {
        'name': 'العصر',
        'time': _prayerTimes?.asr,
        'icon': Icons.cloud_queue_rounded,
      },
      {
        'name': 'المغرب',
        'time': _prayerTimes?.maghrib,
        'icon': Icons.nights_stay_rounded,
      },
      {
        'name': 'العشاء',
        'time': _prayerTimes?.isha,
        'icon': Icons.nightlight_round,
      },
    ];

    // Simple active index logic
    int activeIndex = 0;
    final h = DateTime.now().hour;
    if (h >= 4 && h < 6) {
      activeIndex = 0;
    } else if (h >= 6 && h < 12)
      activeIndex = 1;
    else if (h >= 12 && h < 15)
      activeIndex = 2;
    else if (h >= 15 && h < 18)
      activeIndex = 3;
    else if (h >= 18 && h < 20)
      activeIndex = 4;
    else
      activeIndex = 5;

    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: prayers.length,
      itemBuilder: (context, index) {
        final p = prayers[index];
        final isActive = index == activeIndex;

        return Container(
          width: 75,
          margin: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              20,
            ), // More rounded (pill shape)
            gradient: isActive
                ? const LinearGradient(
                    colors: [Color(0xFFD4AF37), Color(0xFFF1C40F)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : LinearGradient(
                    colors: [
                      Colors.white.withOpacity(0.1),
                      Colors.white.withOpacity(0.05),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
            border: Border.all(
              color: isActive
                  ? Colors.white.withOpacity(0.5)
                  : Colors.transparent,
              width: 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                p['icon'] as IconData,
                color: isActive ? Colors.black87 : Colors.white70,
                size: 20,
              ),
              const SizedBox(height: 6),
              Text(
                p['name'] as String,
                style: GoogleFonts.amiri(
                  color: isActive ? Colors.black87 : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                p['time'] as String? ?? "-",
                style: GoogleFonts.poppins(
                  color: isActive ? Colors.black87 : Colors.white60,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
