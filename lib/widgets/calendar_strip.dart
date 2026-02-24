import 'package:flutter/material.dart';
import 'package:ramdan/models/calendar_day.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:intl/intl.dart';

class HorizontalCalendarStrip extends StatefulWidget {
  final List<CalendarDay> days;
  final Function(CalendarDay) onDaySelected;
  final CalendarDay? selectedDay;

  const HorizontalCalendarStrip({
    super.key,
    required this.days,
    required this.onDaySelected,
    this.selectedDay,
  });

  @override
  State<HorizontalCalendarStrip> createState() =>
      _HorizontalCalendarStripState();
}

class _HorizontalCalendarStripState extends State<HorizontalCalendarStrip> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    // In a real app, we might want to scrollToSelectedDay after build
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: widget.days.length,
        itemBuilder: (context, index) {
          final day = widget.days[index];
          final bool isSelected = widget.selectedDay == day;
          final bool isToday = day.isToday;

          return GestureDetector(
            onTap: () => widget.onDaySelected(day),
            child: Container(
              width: 70,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryGold : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    offset: const Offset(0, 4),
                    blurRadius: 10,
                  ),
                ],
                border: isSelected
                    ? null
                    : Border.all(color: Colors.grey.withValues(alpha: 0.1)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    day.gregorianDayName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isSelected ? Colors.white : AppTheme.textGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${day.date.day}",
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: isSelected ? Colors.white : AppTheme.textDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isToday)
                    Text(
                      "اليوم",
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: isSelected
                            ? Colors.white70
                            : AppTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0,
                      ),
                    )
                  else
                    Text(
                      DateFormat.MMM('ar').format(day.date),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isSelected ? Colors.white70 : AppTheme.textGrey,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (context, index) => const SizedBox(width: 12),
      ),
    );
  }
}
