import 'package:flutter/material.dart';
import 'package:ramdan/models/calendar_day.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:intl/intl.dart';

class DailyDetailCard extends StatelessWidget {
  final CalendarDay day;
  final VoidCallback onReset;

  const DailyDetailCard({super.key, required this.day, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            DateFormat('d MMMM yyyy', 'ar').format(day.date),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTimeColumn(
                context,
                "السحور",
                day.suhoorTime,
                Icons.wb_twilight_rounded, // Best fit for dawn/morning
              ),
              Container(
                width: 1,
                height: 50,
                color: Colors.grey.withValues(alpha: 0.2),
              ),
              _buildTimeColumn(
                context,
                "الإفطار",
                day.iftarTime,
                Icons.wb_sunny_rounded, // Sun/Sunset
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "متبقي على الإفطار", // Dynamic based on time of day? Using static for now
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppTheme.textGrey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "٠٦:١٧:٣٢", // Placeholder for countdown logic
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.textDark,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              OutlinedButton(
                onPressed: onReset,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.primaryGold),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
                child: Text(
                  "العودة لليوم",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.primaryGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeColumn(
    BuildContext context,
    String label,
    String time,
    IconData icon,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: AppTheme.primaryGold, size: 28),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          time,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: AppTheme.primaryGold,
            fontSize: 28,
          ),
        ),
      ],
    );
  }
}
