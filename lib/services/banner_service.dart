import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة إدارة صور البانر (الغلاف) عن بُعد.
///
/// تُقرأ قائمة الصور من ملف [configUrl] في مستودع المشروع على GitHub،
/// وتُدار من صفحة «مدير البانر» (banner_manager.html) التي ترفع الصور
/// وتحدّث القائمة في أي وقت دون الحاجة لإعادة نشر التطبيق.
class BannerService {
  BannerService._();

  static final BannerService instance = BannerService._();

  /// رابط ملف قائمة البانرات العام (مستودع ramdan-banners العام عبر raw).
  /// ملاحظة: لا نستخدم alrobizi.github.io لأن Pages محجوب في بعض المناطق.
  /// إذا نقلت الملف إلى مكان آخر، عدّل هذا الرابط فقط.
  static const String configUrl =
      'https://raw.githubusercontent.com/Alrobizi/ramdan-banners/main/banners.json';

  /// صور محلية احتياطية تُعرض عند عدم توفر الإنترنت أو فشل التحميل.
  static const List<String> fallbackAssets = [
    'assets/images/92ba20246f2f364e6907972eaac0150a.webp',
    'assets/images/fgs.webp',
    'assets/images/Gemini_Generated_Image_x5ij0qx5ij0qx5ij.png',
    'assets/images/Gemini_Generated_Image_y2whwmy2whwmy2wh.png',
    'assets/images/htgh.webp',
  ];

  static const String _cacheKey = 'banner_urls_cache';
  static const Duration _timeout = Duration(seconds: 10);

  List<String>? _cached;

  /// القائمة المعروضة حاليًا (كاش محلي أو الاحتياطية).
  /// لا تنتظر الشبكة حتى لا تتعطل الواجهة؛ التحديث يصل لاحقًا عبر [refreshFromNetwork].
  Future<List<String>> loadBanners() async {
    if (_cached != null) return _cached!;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) {
        final list = (jsonDecode(raw) as List).cast<String>().toList();
        if (list.isNotEmpty) {
          _cached = list;
          return list;
        }
      }
    } catch (_) {
      // تجاهل أخطاء الكاش المحلي
    }
    return fallbackAssets;
  }

  /// يجلب أحدث قائمة من الشبكة.
  /// يعيد القائمة الجديدة، أو قائمة فارغة عند الفشل.
  Future<List<String>> refreshFromNetwork() async {
    try {
      final uri = Uri.parse(
        '$configUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode != 200) return const [];

      final data = jsonDecode(res.body);
      final List<String> urls;
      if (data is List) {
        urls = data
            .map((e) {
              if (e is String) return e;
              if (e is Map) return (e['url'] as String?) ?? '';
              return '';
            })
            .whereType<String>()
            .where((u) => u.trim().isNotEmpty)
            .toList();
      } else if (data is Map && data['banners'] is List) {
        urls = (data['banners'] as List)
            .map((e) => e is Map ? (e['url'] as String?) ?? '' : e as String)
            .where((u) => u.trim().isNotEmpty)
            .toList();
      } else {
        return const [];
      }

      if (urls.isEmpty) return const [];

      _cached = urls;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(urls));
      } catch (_) {}
      return urls;
    } catch (_) {
      return const [];
    }
  }

  /// هل المسار رابط شبكة؟
  static bool isNetwork(String path) =>
      path.startsWith('http://') || path.startsWith('https://');
}
