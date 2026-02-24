import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ramdan/theme/app_theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// دالة جلب رابط بث القرآن الكريم ديناميكياً من مستودع iptv-org
/// ─────────────────────────────────────────────────────────────────────────────
///
/// 1. تقوم بطلب GET على ملف M3U الخاص بالقنوات السعودية
/// 2. تحلل الملف سطراً بسطر
/// 3. تبحث عن السطر الذي يحتوي على كلمة "Quran" (بدون حساسية لحالة الأحرف)
/// 4. تستخرج رابط البث (m3u8) من السطر التالي مباشرة
/// 5. تُرجع الرابط
///
Future<String> fetchQuranStreamUrl() async {
  const String playlistUrl = 'https://iptv-org.github.io/iptv/countries/sa.m3u';

  try {
    final response = await http
        .get(
          Uri.parse(playlistUrl),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
            'Accept': '*/*',
          },
        )
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw Exception('انتهت مهلة الاتصال بالخادم'),
        );

    if (response.statusCode != 200) {
      throw Exception(
        'فشل تحميل قائمة القنوات (كود الحالة: ${response.statusCode})',
      );
    }

    final String body = response.body;
    final List<String> lines = body.split('\n');

    // البحث سطراً بسطر عن القناة التي تحتوي على "Quran"
    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i].trim();

      // سطر معلومات القناة (#EXTINF) يحتوي على اسم القناة
      if (line.toLowerCase().contains('quran')) {
        // الرابط الفعلي (m3u8) يكون في السطر التالي مباشرة
        for (int j = i + 1; j < lines.length; j++) {
          final String nextLine = lines[j].trim();
          // تخطي الأسطر الفارغة والتعليقات
          if (nextLine.isNotEmpty && !nextLine.startsWith('#')) {
            debugPrint('✅ تم العثور على رابط بث القرآن الكريم: $nextLine');
            return nextLine;
          }
        }
      }
    }

    throw Exception('لم يتم العثور على قناة القرآن الكريم في قائمة البث');
  } catch (e) {
    debugPrint('❌ خطأ في جلب رابط البث: $e');
    rethrow;
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// دالة جلب رابط بث السنة النبوية (المدينة المنورة) ديناميكياً من مستودع iptv-org
/// ─────────────────────────────────────────────────────────────────────────────
///
/// 1. تقوم بطلب GET على ملف M3U الخاص بالقنوات السعودية
/// 2. تحلل الملف سطراً بسطر
/// 3. تبحث عن السطر الذي يحتوي على كلمة "Sunnah" أو "Nabawiyah" (بدون حساسية لحالة الأحرف)
/// 4. تستخرج رابط البث (m3u8) من السطر التالي مباشرة
/// 5. تتحقق أن الرابط ينتهي بـ .m3u8
/// 6. في حالة الفشل، تُرجع رابطاً احتياطياً موثوقاً
///
Future<String> fetchMadinahStreamUrl() async {
  const String playlistUrl = 'https://iptv-org.github.io/iptv/countries/sa.m3u';
  const String fallbackUrl = 'https://win.holol.com/live/sunnah/playlist.m3u8';

  try {
    final response = await http
        .get(
          Uri.parse(playlistUrl),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
            'Accept': '*/*',
          },
        )
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw Exception('انتهت مهلة الاتصال بالخادم'),
        );

    if (response.statusCode != 200) {
      throw Exception(
        'فشل تحميل قائمة القنوات (كود الحالة: ${response.statusCode})',
      );
    }

    final String body = response.body;
    final List<String> lines = body.split('\n');

    // البحث سطراً بسطر عن القناة التي تحتوي على "Sunnah" أو "Nabawiyah"
    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i].trim();
      final String lineLower = line.toLowerCase();

      // سطر معلومات القناة (#EXTINF) يحتوي على اسم القناة
      if (lineLower.contains('sunnah') || lineLower.contains('nabawiyah')) {
        // الرابط الفعلي (m3u8) يكون في السطر التالي مباشرة
        for (int j = i + 1; j < lines.length; j++) {
          final String nextLine = lines[j].trim();
          // تخطي الأسطر الفارغة والتعليقات
          if (nextLine.isNotEmpty && !nextLine.startsWith('#')) {
            // التحقق أن الرابط ينتهي بـ .m3u8
            if (nextLine.endsWith('.m3u8')) {
              debugPrint('✅ تم العثور على رابط بث السنة النبوية: $nextLine');
              return nextLine;
            } else {
              debugPrint('⚠️ الرابط لا ينتهي بـ .m3u8: $nextLine — تخطي');
              break; // الرابط غير صالح، نكمل البحث
            }
          }
        }
      }
    }

    // لم يتم العثور على القناة — استخدام الرابط الاحتياطي
    debugPrint(
      '⚠️ لم يتم العثور على قناة السنة النبوية — استخدام الرابط الاحتياطي',
    );
    return fallbackUrl;
  } catch (e) {
    debugPrint('❌ خطأ في جلب رابط بث السنة النبوية: $e');
    debugPrint('⚠️ استخدام الرابط الاحتياطي: $fallbackUrl');
    return fallbackUrl;
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// LiveStreamPlayer — مشغل البث المباشر للقرآن الكريم (مكة المكرمة)
/// ─────────────────────────────────────────────────────────────────────────────
///
/// يجلب رابط البث تلقائياً من iptv-org ويشغله باستخدام Chewie + video_player
/// يستخدم FutureBuilder لعرض حالات التحميل / الخطأ / التشغيل
///
class LiveStreamPlayer extends StatefulWidget {
  const LiveStreamPlayer({super.key});

  @override
  State<LiveStreamPlayer> createState() => _LiveStreamPlayerState();
}

class _LiveStreamPlayerState extends State<LiveStreamPlayer>
    with SingleTickerProviderStateMixin {
  /// Future لجلب رابط البث
  late Future<String> _streamUrlFuture;

  /// مشغلات الفيديو
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;

  /// حالة التشغيل
  bool _isPlayerInitialized = false;
  String? _playerError;

  /// أنيميشن لمؤشر البث المباشر
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _streamUrlFuture = fetchQuranStreamUrl();

    // أنيميشن النبضة لشارة "مباشر"
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  /// تهيئة مشغل الفيديو بعد الحصول على الرابط
  Future<void> _initializePlayer(String streamUrl) async {
    if (_isPlayerInitialized) return;

    try {
      debugPrint('🔄 جاري تهيئة مشغل البث: $streamUrl');

      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(streamUrl),
        httpHeaders: const {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
        },
      );

      await _videoPlayerController!.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController!,
        autoPlay: true,
        looping: false,
        isLive: true,
        aspectRatio: 16 / 9,
        showControls: true,
        allowFullScreen: true,
        allowMuting: true,
        showOptions: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppTheme.primaryGold,
          handleColor: AppTheme.accentGold,
          bufferedColor: AppTheme.primaryGold.withOpacity(0.3),
          backgroundColor: Colors.white24,
        ),
        placeholder: Container(
          color: Colors.black,
          child: const Center(
            child: CircularProgressIndicator(
              color: AppTheme.primaryGold,
              strokeWidth: 3,
            ),
          ),
        ),
        errorBuilder: (context, errorMessage) =>
            _buildPlayerErrorWidget(errorMessage),
      );

      if (mounted) {
        setState(() {
          _isPlayerInitialized = true;
        });
      }

      debugPrint('✅ تم تهيئة مشغل البث بنجاح');
    } catch (e) {
      debugPrint('❌ خطأ في تهيئة المشغل: $e');
      if (mounted) {
        setState(() {
          _playerError = 'فشل تشغيل البث المباشر: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _chewieController?.dispose();
    _videoPlayerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // ─── الخلفية المتدرجة ─────────────────────────────────────────
          _buildBackground(),

          // ─── المحتوى الرئيسي ───────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // ─── الترويسة ─────────────────────────────────────────────
                _buildHeader(),

                // ─── المشغل والمعلومات ────────────────────────────────────
                Expanded(
                  child: FutureBuilder<String>(
                    future: _streamUrlFuture,
                    builder: (context, snapshot) {
                      // ═══ حالة التحميل ═══
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildLoadingState();
                      }

                      // ═══ حالة الخطأ (فشل جلب الرابط) ═══
                      if (snapshot.hasError) {
                        return _buildErrorState(snapshot.error.toString());
                      }

                      // ═══ حالة النجاح (تم جلب الرابط) ═══
                      if (snapshot.hasData) {
                        final String streamUrl = snapshot.data!;

                        // تهيئة المشغل إذا لم يتم بعد
                        if (!_isPlayerInitialized && _playerError == null) {
                          // استخدام addPostFrameCallback لتجنب setState أثناء البناء
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _initializePlayer(streamUrl);
                          });
                        }

                        // خطأ في التهيئة
                        if (_playerError != null) {
                          return _buildErrorState(_playerError!);
                        }

                        // المشغل لم يُهيأ بعد
                        if (!_isPlayerInitialized) {
                          return _buildLoadingState();
                        }

                        // ═══ عرض المشغل ═══
                        return _buildPlayerContent();
                      }

                      // حالة غير متوقعة
                      return _buildErrorState('حدث خطأ غير متوقع');
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  UI Components
  // ─────────────────────────────────────────────────────────────────────────

  /// الخلفية المتدرجة مع الزخارف
  Widget _buildBackground() {
    return Positioned.fill(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF052419), Color(0xFF000000), Color(0xFF0D3D30)],
          ),
        ),
        child: Stack(
          children: [
            // دائرة زخرفية علوية
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primaryGold.withOpacity(0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // دائرة زخرفية سفلية
            Positioned(
              bottom: -80,
              left: -100,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.secondaryEmerald.withOpacity(0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// الترويسة
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // زر الرجوع
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          const Spacer(),

          // العنوان
          Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mosque_rounded,
                    color: AppTheme.primaryGold,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'القرآن الكريم',
                    style: GoogleFonts.amiri(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'بث مباشر من مكة المكرمة',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppTheme.primaryGold.withOpacity(0.8),
                ),
              ),
            ],
          ),

          const Spacer(),

          // شارة البث المباشر
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(
                    0.15 + _pulseAnimation.value * 0.15,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.red.withOpacity(
                      0.3 + _pulseAnimation.value * 0.3,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(_pulseAnimation.value),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(
                              _pulseAnimation.value * 0.5,
                            ),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: GoogleFonts.cairo(
                        color: Colors.red,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// حالة التحميل
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // حاوية Spinner أنيقة
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.primaryGold.withOpacity(0.2)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(22),
              child: CircularProgressIndicator(
                color: AppTheme.primaryGold,
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 28),

          Text(
            'جاري تحميل البث المباشر...',
            style: GoogleFonts.cairo(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'يتم جلب رابط البث من الخادم',
            style: GoogleFonts.cairo(color: Colors.white38, fontSize: 14),
          ),
        ],
      ),
    );
  }

  /// حالة الخطأ
  Widget _buildErrorState(String errorMessage) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // أيقونة الخطأ
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.withOpacity(0.2)),
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                color: Colors.redAccent,
                size: 45,
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'تعذر تحميل البث',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                errorMessage.replaceAll('Exception: ', ''),
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(color: Colors.white54, fontSize: 13),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 12),

            Text(
              'تحقق من اتصال الإنترنت وحاول مرة أخرى',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(color: Colors.white38, fontSize: 13),
            ),
            const SizedBox(height: 32),

            // زر إعادة المحاولة
            GestureDetector(
              onTap: _retry,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 36,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFD4AF37), Color(0xFFF3D576)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryGold.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      color: Colors.black87,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'إعادة المحاولة',
                      style: GoogleFonts.cairo(
                        color: Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// محتوى المشغل بعد التهيئة الناجحة
  Widget _buildPlayerContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 8),

          // ─── مشغل الفيديو ───────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryGold.withOpacity(0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _chewieController != null
                    ? Chewie(controller: _chewieController!)
                    : _buildPlayerErrorWidget('المشغل غير متاح'),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ─── معلومات القناة ──────────────────────────────────────────
          _buildChannelInfoCard(),

          const SizedBox(height: 16),

          // ─── بطاقة فضل البث ─────────────────────────────────────────
          _buildSpiritualCard(),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  /// بطاقة معلومات القناة
  Widget _buildChannelInfoCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              // أيقونة
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryGold.withOpacity(0.3),
                      AppTheme.primaryGold.withOpacity(0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mosque_rounded,
                  color: AppTheme.primaryGold,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),

              // النصوص
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'قناة القرآن الكريم',
                      style: GoogleFonts.amiri(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'بث مباشر من المسجد الحرام',
                      style: GoogleFonts.cairo(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // شارة البث المباشر
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'مباشر',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// بطاقة فضل الاستماع
  Widget _buildSpiritualCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.primaryGold.withOpacity(0.2)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryGold.withOpacity(0.08), Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          // العنوان مع الزخرفة
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_awesome, color: AppTheme.primaryGold, size: 18),
              const SizedBox(width: 10),
              Text(
                'فضل تلاوة القرآن',
                style: GoogleFonts.amiri(
                  color: AppTheme.primaryGold,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.auto_awesome, color: AppTheme.primaryGold, size: 18),
            ],
          ),
          const SizedBox(height: 16),

          // نص الحديث
          Text(
            'قال رسول الله ﷺ: «اقرأوا القرآن فإنه يأتي يوم القيامة شفيعاً لأصحابه»',
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              color: Colors.white.withOpacity(0.85),
              fontSize: 17,
              height: 2.0,
            ),
          ),
          const SizedBox(height: 16),

          // المصدر
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'رواه مسلم',
              style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  /// ويدجت خطأ المشغل
  Widget _buildPlayerErrorWidget(String errorMessage) {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.signal_wifi_off_rounded,
              color: Colors.white38,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              'البث غير متاح حالياً',
              style: GoogleFonts.cairo(color: Colors.white60, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  /// إعادة المحاولة
  void _retry() {
    // تنظيف الموارد السابقة
    _chewieController?.dispose();
    _videoPlayerController?.dispose();

    setState(() {
      _isPlayerInitialized = false;
      _playerError = null;
      _chewieController = null;
      _videoPlayerController = null;
      _streamUrlFuture = fetchQuranStreamUrl();
    });
  }
}
