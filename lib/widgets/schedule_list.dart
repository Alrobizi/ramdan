import 'package:flutter/material.dart';
import 'package:ramdan/models/calendar_day.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:intl/intl.dart';

class ScheduleList extends StatelessWidget {
  final List<CalendarDay> days;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ScheduleList({
    super.key,
    required this.days,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: physics ?? const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        final isEven = index % 2 == 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          decoration: BoxDecoration(
            color: isEven ? AppTheme.surfaceWhite : AppTheme.backgroundCream,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Day of Ramadan and Date
              SizedBox(
                width: 60,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${day.ramadanDay}",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('d MMM', 'ar').format(day.date),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppTheme.textGrey),
                    ),
                  ],
                ),
              ),

              // Suhoor Time
              _buildTimeItem(context, day.suhoorTime, "AM"),

              // Iftar Time
              _buildTimeItem(context, day.iftarTime, "PM"),

              // Duration
              Text(
                day.duration,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppTheme.textGrey),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimeItem(BuildContext context, String time, String period) {
    return Text(
      time,
      style: Theme.of(
        context,
      ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
