import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:ramdan/services/prayer_times_service.dart';
import 'package:ramdan/theme/app_theme.dart';

class GlassPrayerCard extends StatelessWidget {
  final PrayerTimes? prayerTimes;
  final bool isLoading;

  const GlassPrayerCard({
    super.key,
    required this.prayerTimes,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Prepare list of prayers
    final prayers = [
      {'name': 'الفجر', 'time': prayerTimes?.fajr, 'icon': Icons.wb_twilight},
      {
        'name': 'الشروق',
        'time': prayerTimes?.sunrise,
        'icon': Icons.wb_sunny_outlined,
      },
      {'name': 'الظهر', 'time': prayerTimes?.dhuhr, 'icon': Icons.wb_sunny},
      {
        'name': 'العصر',
        'time': prayerTimes?.asr,
        'icon': Icons.wb_cloudy_outlined,
      },
      {
        'name': 'المغرب',
        'time': prayerTimes?.maghrib,
        'icon': Icons.nights_stay_outlined,
      },
      {'name': 'العشاء', 'time': prayerTimes?.isha, 'icon': Icons.nights_stay},
    ];

    // Logic to find current/next prayer
    int activeIndex = 0;
    final now = DateTime.now();

    // Quick heuristic:
    // Quick heuristic:
    final hour = now.hour;
    if (hour >= 4 && hour < 6) {
      activeIndex = 0; // Fajr
    } else if (hour >= 6 && hour < 12) {
      activeIndex = 1; // Sunrise
    } else if (hour >= 12 && hour < 15) {
      activeIndex = 2; // Dhuhr
    } else if (hour >= 15 && hour < 18) {
      activeIndex = 3; // Asr
    } else if (hour >= 18 && hour < 20) {
      activeIndex = 4; // Maghrib
    } else {
      activeIndex = 5; // Isha/Night
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "أوقات الصلاة",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                "عرض الكل",
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.primaryGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 160,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: prayers.length,
            separatorBuilder: (c, i) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final p = prayers[index];
              final isActive = index == activeIndex;

              return _buildSinglePrayerCard(
                context,
                p['name'] as String,
                p['time'] as String?,
                p['icon'] as IconData,
                isActive,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSinglePrayerCard(
    BuildContext context,
    String name,
    String? time,
    IconData icon,
    bool isActive,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 110,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isActive
                ? AppTheme.primaryGold
                : AppTheme.surfaceWhite.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: AppTheme.primaryGold.withValues(alpha: 0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 32,
                color: isActive ? Colors.white : AppTheme.primaryEmerald,
              ),
              const SizedBox(height: 12),
              Text(
                name,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: isActive ? Colors.white : AppTheme.textDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time ?? "--:--",
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isActive ? Colors.white70 : AppTheme.textGrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
