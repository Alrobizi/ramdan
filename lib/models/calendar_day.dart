class CalendarDay {
  final int ramadanDay;
  final DateTime date;
  final String hijriMonth; // "Ramadan"
  final String gregorianDayName; // "Wed"
  final String suhoorTime;
  final String iftarTime;
  final String duration;
  final bool isToday;

  CalendarDay({
    required this.ramadanDay,
    required this.date,
    required this.hijriMonth,
    required this.gregorianDayName,
    required this.suhoorTime,
    required this.iftarTime,
    required this.duration,
    this.isToday = false,
  });

  factory CalendarDay.mock(int index, DateTime baseDate) {
    // Assuming start of Ramadan is index 1
    return CalendarDay(
      ramadanDay: index + 1,
      date: baseDate,
      hijriMonth: "رمضان",
      gregorianDayName: _getDayName(baseDate.weekday),
      suhoorTime: "٠٤:${30 + (index % 20)} ص",
      iftarTime: "٠٦:${15 + (index % 20)} م",
      duration: "١٣س ${45 + (index % 10)}د",
      isToday: index == 0,
    );
  }

  static String _getDayName(int weekday) {
    const days = [
      "الاثنين",
      "الثلاثاء",
      "الأربعاء",
      "الخميس",
      "الجمعة",
      "السبت",
      "الأحد",
    ];
    return days[(weekday - 1) % 7];
  }
}
