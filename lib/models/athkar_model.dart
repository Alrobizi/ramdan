class Thikr {
  final String category;
  final String text;
  final int count;
  final String benefit;

  Thikr({
    required this.category,
    required this.text,
    required this.count,
    this.benefit = '',
  });
}

class AthkarData {
  static final List<Thikr> morning = [
    Thikr(
      category: 'morning',
      text:
          'اللّهُـمَّ بِكَ أَصْـبَحْنا وَبِكَ أَمْسَـينا ، وَبِكَ نَحْـيا وَبِكَ نَمُـوتُ وَإِلَـيْكَ النُّـشُور.',
      count: 1,
    ),
    Thikr(
      category: 'morning',
      text:
          'أَصْبَـحْـنا وَأَصْبَـحَ المُـلْكُ لله وَالحَمدُ لله ، لا إلهَ إلاّ اللّهُ وَحدَهُ لا شَريكَ لهُ، لهُ المُـلْكُ ولهُ الحَمْـد، وهُوَ على كلّ شَيءٍ قدير.',
      count: 1,
    ),
    Thikr(
      category: 'morning',
      text:
          'سُبْحـانَ اللهِ وَبِحَمْـدِهِ عَدَدَ خَلْـقِه ، وَرِضـا نَفْسِـه ، وَزِنَـةَ عَـرْشِـه ، وَمِـدادَ كَلِمـاتِـه.',
      count: 3,
    ),
  ];

  static final List<Thikr> evening = [
    Thikr(
      category: 'evening',
      text:
          'اللّهُـمَّ بِكَ أَمْسَـينا وَبِكَ أَصْـبَحْنا، وَبِكَ نَحْـيا وَبِكَ نَمُـوتُ وَإِلَـيْكَ الْمَصِير.',
      count: 1,
    ),
    Thikr(
      category: 'evening',
      text:
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ لا إِلَهَ إِلا اللَّهُ، وَحْدَهُ لا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      count: 1,
    ),
  ];

  static final List<Thikr> sleep = [
    Thikr(
      category: 'sleep',
      text:
          'بِاسْمِكَ رَبِّـي وَضَعْـتُ جَنْـبي ، وَبِكَ أَرْفَعُـه، إِنْ أَمْسَـكْتَ نَفْسـي فارْحَـمْها ، وَإِنْ أَرْسَلْتَـها فاحْفَظْـها بِمـا تَحْفَـظُ بِه عِبـادَكَ الصّـالِحـين.',
      count: 1,
    ),
  ];
}
