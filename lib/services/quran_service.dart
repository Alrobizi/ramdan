import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/surah_model.dart';
import '../models/ayah_model.dart'; // We will create this

class QuranService {
  final String _baseUrl = 'https://quran.yousefheiba.com/api/surahs';
  // Backup API for verses since the first one might not give full text easily
  // HTTPS إلزامي: iOS (ATS) يحظر أي اتصال http:// غير مشفّر
  final String _versesBaseUrl = 'https://api.alquran.cloud/v1/surah';

  Future<List<Surah>> getAllSurahs() async {
    try {
      final response = await http.get(
        Uri.parse(_baseUrl),
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Surah.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load Surahs: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to load Surahs: $e');
    }
  }

  Future<List<Ayah>> getSurahVerses(int surahNumber) async {
    try {
      // Fetching Uthmani script
      final response = await http.get(
        Uri.parse('$_versesBaseUrl/$surahNumber'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> ayahsJson = data['data']['ayahs'];
        return ayahsJson.map((json) => Ayah.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load Verses');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}
