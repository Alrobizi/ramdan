import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';

import 'package:ramdan/services/prayer_times_service.dart';

class RamadanHomeCard extends StatefulWidget {
  final PrayerTimes? prayerTimes;
  final bool isLoading;

  const RamadanHomeCard({super.key, this.prayerTimes, this.isLoading = false});

  @override
  State<RamadanHomeCard> createState() => _RamadanHomeCardState();
}

class _RamadanHomeCardState extends State<RamadanHomeCard>
    with SingleTickerProviderStateMixin {
  late Timer _timer;
  Duration _timeUntilNextPrayer = Duration.zero;
  String _nextPrayerName = '';
  double _progress = 0.0;
  bool _isFasting = true; // True if between Fajr and Maghrib

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        _updateTime();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _updateTime() {
    final now = DateTime.now();
    // Default times if not provided
    final fajrStr = widget.prayerTimes?.fajr ?? '05:10';
    final maghribStr = widget.prayerTimes?.maghrib ?? '18:07';

    final fajr = _parseTime(fajrStr, now);
    final maghrib = _parseTime(maghribStr, now);

    // Logic to determine next prayer and fasting state
    if (now.isBefore(fajr)) {
      // Before Fajr - Counting down to Start Fasting (Imsak)
      _isFasting = false;
      _nextPrayerName = 'الفجر';
      _timeUntilNextPrayer = fajr.difference(now);
      // Progress calculation (Night progress approx)
      // Assuming night started at yesterday's Maghrib (approx 18:07 previous day)
      // This is a simplification
      _progress = 1.0;
    } else if (now.isAfter(fajr) && now.isBefore(maghrib)) {
      // During Fasting - Counting down to Iftar
      _isFasting = true;
      _nextPrayerName = 'المغرب';
      _timeUntilNextPrayer = maghrib.difference(now);

      final totalFastingDuration = maghrib.difference(fajr).inSeconds;
      final elapsed = now.difference(fajr).inSeconds;
      _progress = elapsed / totalFastingDuration;
    } else {
      // After Maghrib - Fasting Done
      _isFasting = false;
      _nextPrayerName = 'الفجر'; // Next Fajr (tomorrow)
      final tomorrowFajr = fajr.add(const Duration(days: 1));
      _timeUntilNextPrayer = tomorrowFajr.difference(now);
      _progress = 1.0;
    }

    setState(() {});
  }

  DateTime _parseTime(String timeStr, DateTime now) {
    // Expected format "HH:MM" (24h) or "HH:MM"
    // The service seems to return 24h format based on default values.
    try {
      final parts = timeStr.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(
        parts[1].split(' ')[0],
      ); // Handle potentially attached AM/PM if any

      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (e) {
      return now;
    }
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    HijriCalendar.setLocal('ar');
    final hijri = HijriCalendar.now();
    final hijriDate = "${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear}";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _isFasting
              ? [
                  const Color(0xFF1E3C72),
                  const Color(0xFF2A5298),
                ] // Day/Fasting Blue
              : [
                  const Color(0xFF0F2027),
                  const Color(0xFF203A43),
                ], // Night Dark
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header Area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "رمضان كريم",
                      style: GoogleFonts.tajawal(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: Colors.white70,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hijriDate,
                          style: GoogleFonts.tajawal(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "الرياض", // Mock Location
                        style: GoogleFonts.tajawal(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. Central Focus Area (Countdown)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Fajr Time
                _buildSideTime(
                  "الفجر",
                  widget.prayerTimes?.fajr ?? "05:10",
                  Icons.wb_twilight_rounded,
                ),

                const SizedBox(width: 20),

                // Main Circular Timer
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: CircularProgressIndicator(
                        value: _progress,
                        strokeWidth: 8,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          const Color(0xFFFFD700), // Gold
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isFasting
                              ? "متبقي على الإفطار"
                              : "متبقي على الإمساك",
                          style: GoogleFonts.tajawal(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDuration(_timeUntilNextPrayer),
                          style: GoogleFonts.roboto(
                            // English numerals for better readability
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${(_progress * 100).toInt()}%",
                          style: GoogleFonts.tajawal(
                            fontSize: 14,
                            color: const Color(0xFFFFD700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(width: 20),

                // Maghrib Time
                _buildSideTime(
                  "المغرب",
                  widget.prayerTimes?.maghrib ?? "18:07",
                  Icons.nights_stay_rounded,
                ),
              ],
            ),
          ),

          // 3. Stats Bar / Divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Divider(color: Colors.white.withValues(alpha: 0.1)),
          ),

          // 4. Prayer Times Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildPrayerItem(
                  "الفجر",
                  widget.prayerTimes?.fajr ?? "05:10",
                  _nextPrayerName == 'الفجر',
                ),
                _buildPrayerItem(
                  "الظهر",
                  widget.prayerTimes?.dhuhr ?? "12:15",
                  false,
                ),
                _buildPrayerItem(
                  "العصر",
                  widget.prayerTimes?.asr ?? "15:30",
                  false,
                ),
                _buildPrayerItem(
                  "المغرب",
                  widget.prayerTimes?.maghrib ?? "18:07",
                  _nextPrayerName == 'المغرب',
                ),
                _buildPrayerItem(
                  "العشاء",
                  widget.prayerTimes?.isha ?? "19:45",
                  false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideTime(String label, String time, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 6),
        Text(
          time,
          style: GoogleFonts.tajawal(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.tajawal(fontSize: 12, color: Colors.white60),
        ),
      ],
    );
  }

  Widget _buildPrayerItem(String name, String time, bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: isActive
          ? BoxDecoration(
              color: const Color(
                0xFFFFD700,
              ).withValues(alpha: 0.2), // Gold highlight
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFFD700).withValues(alpha: 0.3),
              ),
            )
          : null,
      child: Column(
        children: [
          Text(
            name,
            style: GoogleFonts.tajawal(
              fontSize: 12,
              color: isActive ? Colors.white : Colors.white70,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: GoogleFonts.tajawal(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isActive ? const Color(0xFFFFD700) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
