import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ramdan/services/adhan_notification_service.dart';
import 'package:ramdan/services/prayer_times_service.dart';
import 'package:ramdan/theme/app_theme.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  PrayerTimes? _prayerTimes;
  bool _isLoading = true;
  String _locationName = "جاري تحديد الموقع...";
  int _loadedDay = DateTime.now().day;
  Timer? _timer;

  // Real-time prayer state
  String _nextPrayerName = "";

  // Names map
  final Map<String, String> _prayerNamesAr = {
    'Fajr': 'الفجر',
    'Sunrise': 'الشروق',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  @override
  void initState() {
    super.initState();
    PrayerTimesService.locationVersion.addListener(_onLocationChanged);
    _loadData();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = DateTime.now();
      if (now.day != _loadedDay && !_isLoading) {
        _loadedDay = now.day;
        _loadData();
      } else if (mounted) {
        _updateNextPrayer();
      }
    });
  }

  @override
  void dispose() {
    PrayerTimesService.locationVersion.removeListener(_onLocationChanged);
    _timer?.cancel();
    super.dispose();
  }

  void _onLocationChanged() {
    _loadData(forceRefresh: true);
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    if (forceRefresh && mounted) {
      setState(() {
        _isLoading = true;
        _locationName = "جاري تحديث الموقع...";
      });
    }

    final bundle = await PrayerTimesService.getPrayerTimesBundle(
      forceRefresh: forceRefresh,
    );

    if (forceRefresh) {
      AdhanNotificationService.rescheduleNotifications(bundle: bundle);
    }

    if (mounted) {
      setState(() {
        _prayerTimes = bundle.today;
        _locationName = bundle.cityName;
        _loadedDay = DateTime.now().day;
        _isLoading = false;
        _updateNextPrayer();
      });
    }
  }

  void _updateNextPrayer() {
    if (_prayerTimes == null) return;
    final prayers = _prayerTimes!.getTodayPrayers();
    final now = DateTime.now();

    final sorted = prayers.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    String? nextName;

    for (var entry in sorted) {
      if (entry.key == 'Sunrise') continue;
      if (entry.value.isAfter(now)) {
        nextName = entry.key;
        break;
      }
    }

    nextName ??= 'Fajr';

    setState(() {
      _nextPrayerName = _prayerNamesAr[nextName] ?? nextName ?? "";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Premium Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0D5D40), // Emerald
                  Color(0xFF052419), // Dark Emerald
                  Color(0xFF000000), // Black
                ],
              ),
            ),
          ),

          // 2. Main Layout (No Scroll)
          SafeArea(
            child: Column(
              children: [
                // Header
                buildHeader(),

                // Content
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.primaryGold,
                          ),
                        )
                      : buildFullContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
            ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Column(
            children: [
              Text(
                "مواقيت الصلاة",
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 12,
                    color: AppTheme.primaryGold,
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
          IconButton(
            onPressed: () {
              PrayerTimesService.notifyLocationChanged();
            },
            tooltip: 'تحديث الموقع عبر GPS',
            icon: const Icon(
              Icons.my_location_rounded,
              color: AppTheme.primaryGold,
            ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFullContent() {
    final prayers = [
      {
        'name': 'الفجر',
        'time': _prayerTimes?.fajr,
        'key': 'Fajr',
        'icon': Icons.wb_twilight_rounded,
      },
      {
        'name': 'الشروق',
        'time': _prayerTimes?.sunrise,
        'key': 'Sunrise',
        'icon': Icons.wb_sunny_rounded,
      },
      {
        'name': 'الظهر',
        'time': _prayerTimes?.dhuhr,
        'key': 'Dhuhr',
        'icon': Icons.wb_sunny_outlined,
      },
      {
        'name': 'العصر',
        'time': _prayerTimes?.asr,
        'key': 'Asr',
        'icon': Icons.cloud_queue_rounded,
      },
      {
        'name': 'المغرب',
        'time': _prayerTimes?.maghrib,
        'key': 'Maghrib',
        'icon': Icons.nights_stay_rounded,
      },
      {
        'name': 'العشاء',
        'time': _prayerTimes?.isha,
        'key': 'Isha',
        'icon': Icons.nightlight_round,
      },
    ];

    // Identify current next prayer from logic or manual check
    // We can also just check strictly against _nextPrayerName (Arabic)

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            children: prayers.map((p) {
              final isNext = p['name'] == _nextPrayerName;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: isNext
                        ? const LinearGradient(
                            colors: [Color(0xFFD4AF37), Color(0xFFF1C40F)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          )
                        : null,
                    color: isNext
                        ? null
                        : Colors
                              .transparent, // Glass handled by parent or transparent
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {},
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Right Side: Icon & Name
                            Row(
                              children: [
                                Icon(
                                  p['icon'] as IconData,
                                  color: isNext
                                      ? Colors.black87
                                      : AppTheme.primaryGold,
                                  size: 24,
                                ),
                                const SizedBox(width: 15),
                                Text(
                                  p['name'] as String,
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: isNext
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isNext
                                        ? Colors.black87
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),

                            // Left Side: Time
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isNext
                                    ? Colors.white.withOpacity(0.2)
                                    : Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                p['time'] as String? ?? "--:--",
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1,
                                  color: isNext ? Colors.black87 : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
