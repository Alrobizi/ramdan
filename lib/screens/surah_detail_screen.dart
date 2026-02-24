import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/surah_model.dart';
import '../models/ayah_model.dart';
import '../services/quran_service.dart';
import '../theme/app_theme.dart';

class SurahDetailScreen extends StatefulWidget {
  final Surah surah;

  const SurahDetailScreen({super.key, required this.surah});

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen> {
  final QuranService _quranService = QuranService();
  late Future<List<Ayah>> _ayahsFuture;

  @override
  void initState() {
    super.initState();
    _ayahsFuture = _quranService.getSurahVerses(widget.surah.number);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBE8), // Creamy/Paper background
      appBar: AppBar(
        title: Text(
          widget.surah.nameEn,
          style: GoogleFonts.poppins(
            color: AppTheme.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFFFFBE8),
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.primaryEmerald),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Ayah>>(
        future: _ayahsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryEmerald),
            );
          } else if (snapshot.hasError) {
            return Center(child: Text('Error loading: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No verses found.'));
          }

          final ayahs = snapshot.data!;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  // Surah Interface Header (Simple & Elegant)
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 40,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppTheme.primaryGold, width: 1),
                      borderRadius: BorderRadius.circular(8),
                      image: const DecorationImage(
                        image: NetworkImage(
                          "https://www.transparenttextures.com/patterns/arabesque.png",
                        ), // Subtle pattern if available, or just color
                        opacity: 0.1,
                        fit: BoxFit.cover,
                      ),
                    ),
                    child: Text(
                      'سورة ${widget.surah.nameAr}',
                      style: GoogleFonts.amiri(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryEmerald,
                      ),
                    ),
                  ),

                  // Basmalah
                  if (widget.surah.number != 9) ...[
                    Text(
                      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                      style: GoogleFonts.amiri(
                        fontSize: 24,
                        color: AppTheme.textDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Continuous Text Block (Book Style)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: SelectableText.rich(
                      TextSpan(
                        children: ayahs.expand((ayah) {
                          // Clean the text to ensure no forced newlines exist
                          final cleanText = ayah.text
                              .replaceAll('\n', ' ')
                              .trim();

                          return [
                            TextSpan(
                              text: '$cleanText ', // Add space after text
                              style: GoogleFonts.amiri(
                                fontSize: 22,
                                color: Colors.black,
                                height: 2.2, // Generous line height
                              ),
                            ),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    image: const DecorationImage(
                                      image: AssetImage(
                                        'assets/images/ayah_symbol.png',
                                      ),
                                      fit: BoxFit.contain,
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppTheme.primaryGold,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    '${ayah.numberInSurah}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryEmerald,
                                      height: 1, // Reset height for the number
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                            const TextSpan(text: ' '), // Space after number
                          ];
                        }).toList(),
                      ),
                      textAlign: TextAlign.justify,
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
