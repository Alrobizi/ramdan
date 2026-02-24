import 'package:flutter/material.dart';
import 'package:ramdan/theme/app_theme.dart';

class PrayerScheduleItem extends StatelessWidget {
  final String name;
  final String time;
  final String period; // AM/PM
  final String description; // e.g. "Noon Prayer"
  final IconData icon;
  final bool isActive;
  final VoidCallback? onNotificationToggle;

  const PrayerScheduleItem({
    super.key,
    required this.name,
    required this.time,
    required this.period,
    required this.description,
    required this.icon,
    this.isActive = false,
    this.onNotificationToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryGold : AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isActive
                ? AppTheme.primaryGold.withValues(alpha: 0.4)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Icon(
            icon,
            color: isActive ? Colors.white : AppTheme.primaryGold,
            size: 28,
          ),
          const SizedBox(width: 16),

          // Name & Description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isActive ? Colors.white : AppTheme.textDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isActive ? Colors.white70 : AppTheme.textGrey,
                  ),
                ),
              ],
            ),
          ),

          // Time
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                time,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: isActive ? Colors.white : AppTheme.textDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                period,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isActive ? Colors.white70 : AppTheme.textGrey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          // Notification Bell
          GestureDetector(
            onTap: onNotificationToggle,
            child: Icon(
              Icons
                  .notifications_active_outlined, // Simplified, interactive later
              color: isActive
                  ? Colors.white
                  : AppTheme.textGrey.withValues(alpha: 0.5),
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
