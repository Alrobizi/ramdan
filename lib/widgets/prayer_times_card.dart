import 'package:flutter/material.dart';
import 'package:ramdan/services/prayer_times_service.dart';
import 'package:ramdan/theme/app_theme.dart';

class PrayerTimesCard extends StatefulWidget {
  const PrayerTimesCard({super.key});

  @override
  State<PrayerTimesCard> createState() => _PrayerTimesCardState();
}

class _PrayerTimesCardState extends State<PrayerTimesCard> {
  PrayerTimes? _prayerTimes;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
  }

  Future<void> _loadPrayerTimes() async {
    setState(() => _isLoading = true);

    final times = await PrayerTimesService.getPrayerTimesWithLocation();

    if (mounted) {
      setState(() {
        _prayerTimes = times;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryGold),
        ),
      );
    }

    final times = _prayerTimes ?? PrayerTimes.defaultTimes();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'مواقيت الصلاة',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: _loadPrayerTimes,
                icon: const Icon(Icons.refresh, color: AppTheme.primaryGold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPrayerTime(
                context,
                'الفجر',
                times.fajr,
                Icons.nightlight_round,
              ),
              _buildPrayerTime(
                context,
                'الشروق',
                times.sunrise,
                Icons.wb_twilight,
              ),
              _buildPrayerTime(context, 'الظهر', times.dhuhr, Icons.wb_sunny),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPrayerTime(
                context,
                'العصر',
                times.asr,
                Icons.wb_sunny_outlined,
              ),
              _buildPrayerTime(
                context,
                'المغرب',
                times.maghrib,
                Icons.wb_twilight_outlined,
              ),
              _buildPrayerTime(
                context,
                'العشاء',
                times.isha,
                Icons.nights_stay,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerTime(
    BuildContext context,
    String name,
    String time,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryGold, size: 24),
        const SizedBox(height: 4),
        Text(
          name,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppTheme.textGrey),
        ),
        const SizedBox(height: 2),
        Text(
          time,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
      ],
    );
  }
}
