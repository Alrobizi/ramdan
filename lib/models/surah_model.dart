class Surah {
  final int number;
  final String nameAr;
  final String nameEn;
  final String type;
  final int ayatCount;

  Surah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.type,
    required this.ayatCount,
  });

  factory Surah.fromJson(Map<String, dynamic> json) {
    return Surah(
      number: int.parse(json['number'].toString()),
      nameAr: json['name_ar'] ?? '',
      nameEn: json['name_en'] ?? '',
      type: json['type'] ?? '',
      ayatCount: int.parse(json['ayat_count'].toString()),
    );
  }
}
