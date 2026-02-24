import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:ramdan/services/iptv_service.dart';
import 'package:ramdan/services/unity_ads_service.dart';
import 'package:ramdan/widgets/live_stream_player.dart';

/// شاشة البث المباشر للحرمين الشريفين
class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key});

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // حالات الشاشة
  bool _isLoading = true;
  String? _errorMessage;
  IptvResult? _channels;

  // مشغلات الفيديو
  // مكة
  VideoPlayerController? _makkahVideoController;
  ChewieController? _makkahChewieController;
  YoutubePlayerController? _makkahYoutubeController;
  bool _isMakkahYoutube = false;

  // المدينة
  VideoPlayerController? _madinahVideoController;
  ChewieController? _madinahChewieController;
  YoutubePlayerController? _madinahYoutubeController;
  bool _isMadinahYoutube = false;

  // تتبع التبويب النشط
  int _currentTabIndex = 0;

  // Timer للإعلانات المكافئة
  Timer? _rewardedAdTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadAds();
    _fetchChannels();
  }

  /// تحميل الإعلانات
  void _loadAds() {
    // عرض إعلان Interstitial عند فتح الشاشة
    UnityAdsService.loadInterstitial(
      onComplete: () {
        if (mounted) {
          UnityAdsService.showInterstitial();
        }
      },
    );
    // تحميل إعلان Rewarded لاستخدامه لاحقاً
    UnityAdsService.loadRewarded();
  }

  /// جدولة إعلان مكافئ بعد 30 ثانية من المشاهدة
  void _scheduleRewardedAd() {
    _rewardedAdTimer?.cancel();
    _rewardedAdTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted) return;

      // إيقاف المشغل الحالي مؤقتاً
      _pauseCurrentPlayer();

      UnityAdsService.showRewarded(
        onReward: () {
          debugPrint('✅ Reward Granted');
          // استئناف التشغيل
          _playCurrentPlayer();

          // إعادة تحميل الإعلان للمرة القادمة
          UnityAdsService.loadRewarded();
        },
        onFailed: () {
          // استئناف التشغيل عند الفشل
          _playCurrentPlayer();

          UnityAdsService.loadRewarded();
        },
      );
    });
  }

  void _pauseCurrentPlayer() {
    if (_currentTabIndex == 0) {
      if (_isMakkahYoutube) {
        _makkahYoutubeController?.pauseVideo();
      } else {
        _makkahChewieController?.pause();
      }
    } else {
      if (_isMadinahYoutube) {
        _madinahYoutubeController?.pauseVideo();
      } else {
        _madinahChewieController?.pause();
      }
    }
  }

  void _playCurrentPlayer() {
    if (_currentTabIndex == 0) {
      if (_isMakkahYoutube) {
        _makkahYoutubeController?.playVideo();
      } else {
        _makkahChewieController?.play();
      }
    } else {
      if (_isMadinahYoutube) {
        _madinahYoutubeController?.playVideo();
      } else {
        _madinahChewieController?.play();
      }
    }
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;

    setState(() {
      _currentTabIndex = _tabController.index;
    });

    // إيقاف المشغل غير النشط وتشغيل النشط
    // إيقاف المشغل غير النشط وتشغيل النشط
    if (_currentTabIndex == 0) {
      // إيقاف المدينة
      if (_isMadinahYoutube) {
        _madinahYoutubeController?.pauseVideo();
      } else {
        _madinahChewieController?.pause();
      }

      // تشغيل مكة
      if (_isMakkahYoutube) {
        _makkahYoutubeController?.playVideo();
      } else {
        _makkahChewieController?.play();
      }
    } else {
      // إيقاف مكة
      if (_isMakkahYoutube) {
        _makkahYoutubeController?.pauseVideo();
      } else {
        _makkahChewieController?.pause();
      }

      // تشغيل المدينة
      if (_isMadinahYoutube) {
        _madinahYoutubeController?.playVideo();
      } else {
        _madinahChewieController?.play();
      }
    }
  }

  Future<void> _fetchChannels() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // ═══ الخطوة 1a: جلب رابط القرآن الكريم ديناميكياً من iptv-org ═══
      String? quranM3u8Url;
      try {
        quranM3u8Url = await fetchQuranStreamUrl();
        debugPrint('✅ تم جلب رابط M3U8 للقرآن: $quranM3u8Url');
      } catch (e) {
        debugPrint('⚠️ فشل جلب رابط M3U8 للقرآن: $e');
      }

      // ═══ الخطوة 1b: جلب رابط السنة النبوية ديناميكياً من iptv-org ═══
      String? sunnahM3u8Url;
      try {
        sunnahM3u8Url = await fetchMadinahStreamUrl();
        debugPrint('✅ تم جلب رابط M3U8 للسنة: $sunnahM3u8Url');
      } catch (e) {
        debugPrint('⚠️ فشل جلب رابط M3U8 للسنة: $e');
      }

      // ═══ الخطوة 2: جلب القنوات من IptvService (احتياطي) ═══
      final result = await IptvService.fetchHaramainChannels();

      if (result.hasError || !result.isSuccess) {
        debugPrint('⚠️ استخدام الروابط الاحتياطية...');
        _channels = await IptvService.fetchFallbackChannels();
      } else {
        _channels = result;
      }

      // ═══ الخطوة 3a: استبدال رابط القرآن بالرابط الديناميكي إذا توفر ═══
      if (quranM3u8Url != null) {
        _channels = IptvResult(
          quranChannel: IptvChannel(
            name: _channels?.quranChannel?.name ?? 'Saudi Quran',
            streamUrl: quranM3u8Url,
            logo: _channels?.quranChannel?.logo,
            group: _channels?.quranChannel?.group,
          ),
          sunnahChannel: _channels?.sunnahChannel,
        );
        debugPrint('🕌 تم استخدام رابط M3U8 المباشر لقناة القرآن الكريم');
      }

      // ═══ الخطوة 3b: استبدال رابط السنة بالرابط الديناميكي إذا توفر ═══
      if (sunnahM3u8Url != null) {
        _channels = IptvResult(
          quranChannel: _channels?.quranChannel,
          sunnahChannel: IptvChannel(
            name: _channels?.sunnahChannel?.name ?? 'Saudi Sunnah',
            streamUrl: sunnahM3u8Url,
            logo: _channels?.sunnahChannel?.logo,
            group: _channels?.sunnahChannel?.group,
          ),
        );
        debugPrint('🕌 تم استخدام رابط M3U8 المباشر لقناة السنة النبوية');
      }

      // تهيئة المشغلات
      await _initializePlayers();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ خطأ: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'فشل تحميل البث المباشر';
      });
    }
  }

  Future<void> _initializePlayers() async {
    // تهيئة مشغل مكة المكرمة
    if (_channels?.quranChannel != null) {
      await _initMakkahPlayer(_channels!.quranChannel!.streamUrl);
    }

    // تهيئة مشغل المدينة المنورة
    if (_channels?.sunnahChannel != null) {
      await _initMadinahPlayer(_channels!.sunnahChannel!.streamUrl);
    }

    // جدولة الإعلان المكافئ بعد 30 ثانية
    _scheduleRewardedAd();
  }

  Future<void> _initMakkahPlayer(String url) async {
    try {
      debugPrint('🔄 تهيئة مشغل مكة المكرمة...');
      debugPrint('📺 رابط البث: $url');

      if (_isYoutubeUrl(url)) {
        _isMakkahYoutube = true;
        _makkahYoutubeController = _createYoutubeController(
          url,
          autoPlay: true,
        );
        debugPrint('✅ تم إنشاء مشغل YouTube لمكة');
      } else {
        _isMakkahYoutube = false;
        _makkahVideoController = VideoPlayerController.networkUrl(
          Uri.parse(url),
        );
        await _makkahVideoController!.initialize();
        _makkahChewieController = _createChewieController(
          _makkahVideoController!,
          autoPlay: true,
        );
        debugPrint('✅ تم تهيئة مشغل الفيديو لمكة');
      }

      if (mounted) setState(() {});
    } catch (e, stackTrace) {
      debugPrint('❌ خطأ في تهيئة مشغل مكة: $e');
      debugPrint('📋 Stack Trace: $stackTrace');
      _isMakkahYoutube = false;
      _makkahYoutubeController = null;
    }
  }

  Future<void> _initMadinahPlayer(String url) async {
    try {
      debugPrint('🔄 تهيئة مشغل المدينة المنورة...');
      debugPrint('📺 رابط البث: $url');

      if (_isYoutubeUrl(url)) {
        _isMadinahYoutube = true;
        _madinahYoutubeController = _createYoutubeController(
          url,
          autoPlay: false,
        );
        debugPrint('✅ تم إنشاء مشغل YouTube للمدينة');
      } else {
        _isMadinahYoutube = false;
        _madinahVideoController = VideoPlayerController.networkUrl(
          Uri.parse(url),
        );
        await _madinahVideoController!.initialize();
        _madinahChewieController = _createChewieController(
          _madinahVideoController!,
          autoPlay: false,
        );
        debugPrint('✅ تم تهيئة مشغل الفيديو للمدينة');
      }

      if (mounted) setState(() {});
    } catch (e, stackTrace) {
      debugPrint('❌ خطأ في تهيئة مشغل المدينة: $e');
      debugPrint('📋 Stack Trace: $stackTrace');
      _isMadinahYoutube = false;
      _madinahYoutubeController = null;
    }
  }

  bool _isYoutubeUrl(String url) {
    return url.contains('youtube.com') || url.contains('youtu.be');
  }

  YoutubePlayerController _createYoutubeController(
    String url, {
    required bool autoPlay,
  }) {
    String? videoId = YoutubePlayerController.convertUrlToId(url);
    if (videoId == null) {
      debugPrint('❌ فشل استخراج معرف الفيديو من: $url');
      throw Exception("Invalid YouTube URL");
    }

    debugPrint('✅ إنشاء مشغل YouTube للفيديو: $videoId');

    return YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: autoPlay,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        playsInline: true,
        mute: false,
        enableCaption: false,
        loop: false,
        strictRelatedVideos: true,
        showVideoAnnotations: false,
        enableJavaScript: true,
      ),
    );
  }

  ChewieController _createChewieController(
    VideoPlayerController videoController, {
    required bool autoPlay,
  }) {
    return ChewieController(
      videoPlayerController: videoController,
      autoPlay: autoPlay,
      looping: false,
      isLive: true,
      aspectRatio: 16 / 9,
      showControls: true,
      allowFullScreen: true,
      allowMuting: true,
      errorBuilder: (context, errorMessage) => _buildPlayerError(),
    );
  }

  Widget _buildPlayerError() {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.signal_wifi_off_rounded,
              color: Colors.white54,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'البث غير متاح حالياً',
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // إلغاء Timer الإعلانات
    _rewardedAdTimer?.cancel();

    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();

    // تنظيف الموارد بشكل صحيح
    _makkahChewieController?.dispose();
    _makkahVideoController?.dispose();
    _makkahYoutubeController?.close();

    _madinahChewieController?.dispose();
    _madinahVideoController?.dispose();
    _madinahYoutubeController?.close();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. الخلفية المتدرجة
          _buildBackground(),

          // 2. المحتوى الرئيسي
          SafeArea(
            child: Column(
              children: [
                // الترويسة
                _buildHeader(),

                // التبويبات
                _buildTabs(),

                // المحتوى
                Expanded(
                  child: _isLoading
                      ? _buildLoadingState()
                      : _errorMessage != null
                      ? _buildErrorState()
                      : _buildContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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
                      AppTheme.primaryGold.withOpacity(0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // دائرة زخرفية سفلية
            Positioned(
              bottom: -50,
              left: -100,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.secondaryEmerald.withOpacity(0.2),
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
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          const Spacer(),

          // العنوان
          Column(
            children: [
              Text(
                'البث المباشر',
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                'الحرمين الشريفين',
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  color: AppTheme.primaryGold,
                ),
              ),
            ],
          ),

          const Spacer(),

          // للتوازن
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: TabBar(
            controller: _tabController,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD4AF37), Color(0xFFF3D576)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            labelColor: Colors.black,
            unselectedLabelColor: Colors.white70,
            labelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            unselectedLabelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.w500,
              fontSize: 16,
            ),
            padding: const EdgeInsets.all(6),
            dividerColor: Colors.transparent,
            tabs: [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.mosque_rounded,
                      size: 20,
                      color: _currentTabIndex == 0
                          ? Colors.black
                          : Colors.white70,
                    ),
                    const SizedBox(width: 8),
                    const Text('مكة المكرمة'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 20,
                      color: _currentTabIndex == 1
                          ? Colors.black
                          : Colors.white70,
                    ),
                    const SizedBox(width: 8),
                    const Text('المدينة المنورة'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Spinner أنيق
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(
                color: AppTheme.primaryGold,
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'جاري تحميل البث...',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'يرجى الانتظار',
            style: GoogleFonts.cairo(color: Colors.white38, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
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
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                color: Colors.red,
                size: 50,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _errorMessage ?? 'حدث خطأ غير متوقع',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'تحقق من اتصال الإنترنت وحاول مرة أخرى',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 32),

            // زر إعادة المحاولة
            GestureDetector(
              onTap: _fetchChannels,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFD4AF37), Color(0xFFF3D576)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryGold.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh_rounded, color: Colors.black87),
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

  Widget _buildContent() {
    return TabBarView(
      controller: _tabController,
      children: [
        // تبويب مكة المكرمة
        _buildPlayerTab(
          chewieController: _makkahChewieController,
          youtubeController: _makkahYoutubeController,
          isYoutube: _isMakkahYoutube,
          title: 'المسجد الحرام',
          subtitle: 'مكة المكرمة',
          icon: Icons.mosque_rounded,
        ),

        // تبويب المدينة المنورة
        _buildPlayerTab(
          chewieController: _madinahChewieController,
          youtubeController: _madinahYoutubeController,
          isYoutube: _isMadinahYoutube,
          title: 'المسجد النبوي',
          subtitle: 'المدينة المنورة',
          icon: Icons.star_rounded,
        ),
      ],
    );
  }

  Widget _buildPlayerTab({
    required ChewieController? chewieController,
    required YoutubePlayerController? youtubeController,
    required bool isYoutube,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // مشغل الفيديو
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryGold.withOpacity(0.2),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: isYoutube
                    ? (youtubeController != null
                          ? YoutubePlayer(
                              controller: youtubeController,
                              aspectRatio: 16 / 9,
                            )
                          : _buildPlayerError())
                    : (chewieController != null
                          ? Chewie(controller: chewieController)
                          : _buildPlayerError()),
              ),
            ),
          ),

          // معلومات القناة
          Container(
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
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primaryGold.withOpacity(0.3),
                        AppTheme.primaryGold.withOpacity(0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppTheme.primaryGold, size: 30),
                ),
                const SizedBox(width: 16),

                // النصوص
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.amiri(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.cairo(
                          color: Colors.white60,
                          fontSize: 14,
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
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'مباشر',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // بطاقة فضل المكان
          _buildSpiritualCard(
            title: title == 'المسجد الحرام'
                ? 'فضل الصلاة فيه'
                : 'فضل مسجد رسول الله',
            content: title == 'المسجد الحرام'
                ? 'قال ﷺ: «صلاة في مسجدي هذا أفضل من ألف صلاة فيما سواه إلا المسجد الحرام، وصلاة في المسجد الحرام أفضل من مائة ألف صلاة فيما سواه»'
                : 'قال ﷺ: «صلاة في مسجدي هذا خير من ألف صلاة فيما سواه، إلا المسجد الحرام»',
            source: 'رواه أحمد وابن ماجه',
          ),

          const SizedBox(height: 100), // مساحة للـ bottom navigation
        ],
      ),
    );
  }

  Widget _buildSpiritualCard({
    required String title,
    required String content,
    required String source,
  }) {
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
          colors: [AppTheme.primaryGold.withOpacity(0.1), Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          // العنوان مع الزخرفة
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_awesome, color: AppTheme.primaryGold, size: 20),
              const SizedBox(width: 12),
              Text(
                title,
                style: GoogleFonts.amiri(
                  color: AppTheme.primaryGold,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.auto_awesome, color: AppTheme.primaryGold, size: 20),
            ],
          ),
          const SizedBox(height: 16),

          // نص الحديث
          Text(
            content,
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              color: Colors.white.withOpacity(0.9),
              fontSize: 17,
              height: 2.0, // تباعد أسطر مريح للقراءة
            ),
          ),

          const SizedBox(height: 16),

          // المصدر وزخرفة سفلية
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              source,
              style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
