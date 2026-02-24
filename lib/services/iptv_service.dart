import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

/// نموذج بيانات القناة
class IptvChannel {
  final String name;
  final String streamUrl;
  final String? logo;
  final String? group;

  IptvChannel({
    required this.name,
    required this.streamUrl,
    this.logo,
    this.group,
  });
}

/// نتيجة جلب القنوات
class IptvResult {
  final IptvChannel? quranChannel; // Saudi Quran - مكة المكرمة
  final IptvChannel? sunnahChannel; // Saudi Sunnah - المدينة المنورة
  final String? error;

  IptvResult({this.quranChannel, this.sunnahChannel, this.error});

  bool get isSuccess => quranChannel != null || sunnahChannel != null;
  bool get hasError => error != null;
}

/// خدمة جلب وتحليل ملف IPTV M3U
class IptvService {
  // رابط ملف القنوات السعودية
  static const String _playlistUrl =
      'https://iptv-org.github.io/iptv/countries/sa.m3u';

  /// جلب روابط البث للحرمين الشريفين
  static Future<IptvResult> fetchHaramainChannels() async {
    try {
      debugPrint('🔄 جاري جلب قائمة القنوات...');

      final response = await http
          .get(
            Uri.parse(_playlistUrl),
            headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
              'Accept': '*/*',
            },
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception('انتهت مهلة الاتصال');
            },
          );

      if (response.statusCode != 200) {
        throw Exception('فشل تحميل الملف: ${response.statusCode}');
      }

      final String content = response.body;
      debugPrint('✅ تم تحميل الملف بنجاح (${content.length} حرف)');

      // تحليل الملف واستخراج القنوات
      final channels = _parseM3u(content);

      // البحث عن القنوات المطلوبة
      IptvChannel? quranChannel;
      IptvChannel? sunnahChannel;

      for (final channel in channels) {
        final nameLower = channel.name.toLowerCase();

        if (nameLower.contains('saudi quran') ||
            nameLower.contains('quran tv') ||
            nameLower.contains('القرآن الكريم')) {
          quranChannel = channel;
          debugPrint('🕌 تم العثور على قناة القرآن: ${channel.name}');
        }

        if (nameLower.contains('saudi sunnah') ||
            nameLower.contains('sunnah tv') ||
            nameLower.contains('السنة النبوية')) {
          sunnahChannel = channel;
          debugPrint('🕌 تم العثور على قناة السنة: ${channel.name}');
        }

        // إذا وجدنا كلتا القناتين، نتوقف
        if (quranChannel != null && sunnahChannel != null) break;
      }

      if (quranChannel == null && sunnahChannel == null) {
        debugPrint(
          '⚠️ لم يتم العثور على القنوات المطلوبة في القائمة، جاري استخدام الروابط الاحتياطية...',
        );
        return await fetchFallbackChannels();
      }

      return IptvResult(
        quranChannel: quranChannel,
        sunnahChannel: sunnahChannel,
      );
    } catch (e) {
      debugPrint('❌ خطأ في جلب القنوات: $e');
      debugPrint('⚠️ جاري استخدام الروابط الاحتياطية...');
      return await fetchFallbackChannels();
    }
  }

  /// تحليل محتوى ملف M3U واستخراج القنوات
  static List<IptvChannel> _parseM3u(String content) {
    final List<IptvChannel> channels = [];
    final lines = content.split('\n');

    String? currentName;
    String? currentLogo;
    String? currentGroup;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();

      // سطر معلومات القناة
      if (line.startsWith('#EXTINF:')) {
        // استخراج اسم القناة (آخر جزء بعد الفاصلة)
        final commaIndex = line.lastIndexOf(',');
        if (commaIndex != -1) {
          currentName = line.substring(commaIndex + 1).trim();
        }

        // استخراج الشعار (tvg-logo)
        final logoMatch = RegExp(r'tvg-logo="([^"]*)"').firstMatch(line);
        if (logoMatch != null) {
          currentLogo = logoMatch.group(1);
        }

        // استخراج المجموعة (group-title)
        final groupMatch = RegExp(r'group-title="([^"]*)"').firstMatch(line);
        if (groupMatch != null) {
          currentGroup = groupMatch.group(1);
        }
      }
      // سطر رابط البث (يأتي بعد سطر المعلومات مباشرة)
      else if (line.isNotEmpty &&
          !line.startsWith('#') &&
          currentName != null) {
        channels.add(
          IptvChannel(
            name: currentName,
            streamUrl: line,
            logo: currentLogo,
            group: currentGroup,
          ),
        );

        // إعادة تعيين المتغيرات
        currentName = null;
        currentLogo = null;
        currentGroup = null;
      }
    }

    debugPrint('📺 تم استخراج ${channels.length} قناة');
    return channels;
  }

  /// روابط احتياطية مع محاولة جلب البث المباشر الحالي
  static Future<IptvResult> fetchFallbackChannels() async {
    debugPrint('🔄 جاري جلب البث المباشر من YouTube...');

    // محاولة جلب معرفات البث المباشر الحالية من القنوات الرسمية
    String? quranId = await _fetchLiveVideoId('@SaudiQuranTv');
    String? sunnahId = await _fetchLiveVideoId('@SaudiSunnahTv');

    // إذا فشل الجلب، نستخدم معرفات احتياطية محدثة
    // هذه المعرفات يجب تحديثها بشكل دوري
    quranId ??= await _fetchLiveVideoIdFromChannel('UCbCbDSxIcQMPkv0V0aW1jZg');
    sunnahId ??= await _fetchLiveVideoIdFromChannel('UCuIJ5b3KD_g68eFk15y-RSg');

    // معرفات احتياطية ثابتة (آخر تحديث: 2026-02-09)
    quranId ??= 'M2r9g_wGjYg';
    sunnahId ??= 'z2f6yT5i-c0';

    debugPrint('📺 Quran ID: $quranId');
    debugPrint('📺 Sunnah ID: $sunnahId');

    return IptvResult(
      quranChannel: IptvChannel(
        name: 'Saudi Quran',
        streamUrl: 'https://www.youtube.com/watch?v=$quranId',
      ),
      sunnahChannel: IptvChannel(
        name: 'Saudi Sunnah',
        streamUrl: 'https://www.youtube.com/watch?v=$sunnahId',
      ),
    );
  }

  /// جلب معرف الفيديو المباشر من معرف القناة
  static Future<String?> _fetchLiveVideoIdFromChannel(String channelId) async {
    try {
      // استخدام YouTube API غير الرسمية للحصول على البث المباشر
      final url = Uri.parse('https://www.youtube.com/channel/$channelId/live');
      final response = await http
          .get(
            url,
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (Linux; Android 10; SM-G960F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Mobile Safari/537.36',
              'Accept-Language': 'ar,en;q=0.9',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return _extractVideoIdFromHtml(response.body);
      }
    } catch (e) {
      debugPrint('❌ فشل جلب البث من القناة $channelId: $e');
    }
    return null;
  }

  /// جلب معرف الفيديو المباشر من صفحة القناة
  static Future<String?> _fetchLiveVideoId(String channelHandle) async {
    try {
      final url = Uri.parse('https://www.youtube.com/$channelHandle/live');
      final response = await http
          .get(
            url,
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (Linux; Android 10; SM-G960F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Mobile Safari/537.36',
              'Accept-Language': 'ar,en;q=0.9',
              'Accept':
                  'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return _extractVideoIdFromHtml(response.body);
      }
    } catch (e) {
      debugPrint('❌ فشل جلب معرف البث لـ $channelHandle: $e');
    }
    return null;
  }

  /// استخراج معرف الفيديو من HTML
  static String? _extractVideoIdFromHtml(String body) {
    // 1. Try finding canonical link
    final canonicalRegExp = RegExp(
      r'link rel="canonical" href="https:\/\/www\.youtube\.com\/watch\?v=([^"]+)"',
    );
    var match = canonicalRegExp.firstMatch(body);

    // 2. Try finding og:url
    if (match == null) {
      final ogRegExp = RegExp(
        r'meta property="og:url" content="https:\/\/www\.youtube\.com\/watch\?v=([^"]+)"',
      );
      match = ogRegExp.firstMatch(body);
    }

    // 3. Try finding videoId in JSON
    if (match == null) {
      final jsonRegExp = RegExp(r'"videoId":"([a-zA-Z0-9_-]{11})"');
      match = jsonRegExp.firstMatch(body);
    }

    // 4. Try finding in ytInitialPlayerResponse
    if (match == null) {
      final playerRegExp = RegExp(
        r'ytInitialPlayerResponse.*?"videoId":"([a-zA-Z0-9_-]{11})"',
      );
      match = playerRegExp.firstMatch(body);
    }

    if (match != null) {
      final id = match.group(1);
      if (id != null && id.length == 11 && !id.contains('/')) {
        debugPrint('✅ تم العثور على معرف الفيديو: $id');
        return id;
      }
    }
    return null;
  }

  /// (deprecated) روابط احتياطية في حالة فشل الجلب
  static IptvResult getFallbackChannels() {
    return IptvResult(
      quranChannel: IptvChannel(
        name: 'Saudi Quran',
        streamUrl: 'https://www.youtube.com/watch?v=Cm1v4bteXbI',
      ),
      sunnahChannel: IptvChannel(
        name: 'Saudi Sunnah',
        streamUrl: 'https://www.youtube.com/watch?v=CXJ0C03Nr_U',
      ),
    );
  }
}
