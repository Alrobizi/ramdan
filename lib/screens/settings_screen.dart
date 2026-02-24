import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart'; // For calls/emails if needed
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';

import 'dart:async';
import 'package:ramdan/services/unity_ads_service.dart'; // Import Service
import 'package:ramdan/services/adhan_notification_service.dart';
import 'package:ramdan/widgets/privacy_policy_view.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settingsService = SettingsService();
  bool _playAdhanSound = true;
  bool _isLoading = true;
  Timer? _rewardedTimer;

  // Notification Settings
  bool _suhoorEnabled = true;
  bool _iftarEnabled = true;
  int _suhoorMinutes = 30;
  int _iftarMinutes = 15;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _handleAds();
  }

  void _handleAds() {
    // 1. Interstitial on Entry
    UnityAdsService.loadInterstitial(
      onComplete: () {
        if (mounted) {
          UnityAdsService.showInterstitial();
        }
      },
    );

    // 2. Rewarded after delay (e.g., 20 seconds)
    _rewardedTimer = Timer(const Duration(seconds: 20), () {
      if (mounted) {
        UnityAdsService.loadRewarded(
          onComplete: () {
            if (mounted) {
              UnityAdsService.showRewarded(
                onReward: () {
                  // Reward Logic
                  debugPrint("User rewarded in Settings");
                },
              );
            }
          },
        );
      }
    });
  }

  @override
  void dispose() {
    _rewardedTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final playSound = await _settingsService.getPlayAdhanSound();

    // Load advanced notification settings
    final notificationSettings =
        await AdhanNotificationService.getReminderSettings();

    if (mounted) {
      setState(() {
        _playAdhanSound = playSound;
        _suhoorEnabled = notificationSettings['suhoorReminderEnabled'];
        _iftarEnabled = notificationSettings['iftarReminderEnabled'];
        _suhoorMinutes = notificationSettings['suhoorReminderMinutes'];
        _iftarMinutes = notificationSettings['iftarReminderMinutes'];
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleSound(bool value) async {
    setState(() {
      _playAdhanSound = value;
    });
    await _settingsService.setPlayAdhanSound(value);
    await AdhanNotificationService.setAdhanEnabled(value);
  }

  Future<void> _toggleSuhoor(bool value) async {
    setState(() {
      _suhoorEnabled = value;
    });
    await AdhanNotificationService.setSuhoorReminderEnabled(value);
  }

  Future<void> _toggleIftar(bool value) async {
    setState(() {
      _iftarEnabled = value;
    });
    await AdhanNotificationService.setIftarReminderEnabled(value);
  }

  Future<void> _updateSuhoorMinutes(int value) async {
    setState(() {
      _suhoorMinutes = value;
    });
    await AdhanNotificationService.setSuhoorReminderMinutes(value);
  }

  Future<void> _updateIftarMinutes(int value) async {
    setState(() {
      _iftarMinutes = value;
    });
    await AdhanNotificationService.setIftarReminderMinutes(value);
  }

  // Helper to open URLs
  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      // debugPrint('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryEmerald,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'الإعدادات',
          style: GoogleFonts.amiri(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.white),
      ),
      body: Stack(
        children: [
          // 1. Background Gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0D5D40), // Emerald
                    Color(0xFF052419), // Dark Emerald
                    Color(0xFF000000), // Blackish
                  ],
                ),
              ),
            ),
          ),

          // 2. Decorative Blobs
          Positioned(
            top: -100,
            left: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primaryGold.withOpacity(0.15),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGold.withOpacity(0.1),
                    blurRadius: 100,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.secondaryEmerald.withOpacity(0.2),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.secondaryEmerald.withOpacity(0.1),
                    blurRadius: 100,
                  ),
                ],
              ),
            ),
          ),

          // 3. Content
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryGold),
                )
              : SafeArea(
                  child: Column(
                    children: [
                      // Unity Banner Ad
                      UnityBannerAd(
                        placementId: UnityAdsService.bannerPlacementId,
                        onLoad: (placementId) =>
                            debugPrint('Banner Loaded: $placementId'),
                        onFailed: (placementId, error, message) =>
                            debugPrint('Banner Failed: $error $message'),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            // Settings Section
                            _buildGlassSection(
                              title: "التنبيهات والصوت",
                              children: [
                                _buildSwitchTile(
                                  title: "صوت الإفطار والسحور",
                                  subtitle:
                                      "تشغيل تنبيه صوتي عند حلول موعد الإفطار والسحور",
                                  value: _playAdhanSound,
                                  onChanged: _toggleSound,
                                  icon: Icons.volume_up_rounded,
                                ),
                                if (_playAdhanSound) ...[
                                  const Divider(color: Colors.white10),
                                  // Suhoor Settings
                                  _buildSwitchTile(
                                    title: "تذكير السحور",
                                    subtitle: "تنبيه قبل أذان الفجر",
                                    value: _suhoorEnabled,
                                    onChanged: _toggleSuhoor,
                                    icon: Icons.wb_twilight_rounded,
                                  ),
                                  if (_suhoorEnabled)
                                    _buildTimeSlider(
                                      title: "وقت التذكير قبل الفجر",
                                      value: _suhoorMinutes,
                                      min: 10,
                                      max: 60,
                                      onChanged: (val) =>
                                          _updateSuhoorMinutes(val.toInt()),
                                    ),

                                  const Divider(color: Colors.white10),
                                  // Iftar Settings
                                  _buildSwitchTile(
                                    title: "تذكير الإفطار",
                                    subtitle: "تنبيه قبل أذان المغرب",
                                    value: _iftarEnabled,
                                    onChanged: _toggleIftar,
                                    icon: Icons.nights_stay_rounded,
                                  ),
                                  if (_iftarEnabled)
                                    _buildTimeSlider(
                                      title: "وقت التذكير قبل المغرب",
                                      value: _iftarMinutes,
                                      min: 5,
                                      max: 30,
                                      onChanged: (val) =>
                                          _updateIftarMinutes(val.toInt()),
                                    ),
                                ],
                              ],
                            ),

                            // About Section
                            _buildGlassSection(
                              title: "حول التطبيق",
                              children: [
                                ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.privacy_tip_rounded,
                                      color: AppTheme.primaryGold,
                                    ),
                                  ),
                                  title: Text(
                                    "سياسة الخصوصية",
                                    style: GoogleFonts.amiri(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    color: Colors.white24,
                                    size: 16,
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const PrivacyPolicyView(),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Developer Info Section
                            _buildDeveloperSection(),

                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildGlassSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(children: children),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
  }) {
    return SwitchListTile(
      activeThumbColor: AppTheme.primaryGold,
      inactiveThumbColor: Colors.white,
      inactiveTrackColor: Colors.white24,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      secondary: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppTheme.primaryGold),
      ),
      title: Text(
        title,
        style: GoogleFonts.amiri(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontSize: 16,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: Text(
          subtitle,
          style: GoogleFonts.poppins(fontSize: 10, color: Colors.white60),
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildTimeSlider({
    required String title,
    required int value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
              ),
              Text(
                "$value دقيقة",
                style: GoogleFonts.amiri(
                  color: AppTheme.primaryGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppTheme.primaryGold,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              overlayColor: AppTheme.primaryGold.withOpacity(0.2),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: value.toDouble(),
              min: min,
              max: max,
              divisions: (max - min) ~/ 5,
              label: "$value",
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeveloperSection() {
    return Column(
      children: [
        // Avatar / Logo
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.primaryGold, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGold.withOpacity(0.3),
                blurRadius: 20,
              ),
            ],
          ),
          child: const CircleAvatar(
            radius: 40,
            backgroundColor: Color(0xFF0D5D40),
            child: Icon(Icons.code_rounded, size: 40, color: Colors.white),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "المطور صبري الربيزي",
          style: GoogleFonts.amiri(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGold,
            shadows: [const Shadow(color: Colors.black45, blurRadius: 10)],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "نحن نهتم بتحويل أفكاركم إلى واقع رقمي ملموس وبأعلى جودة",
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.white70,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 24),

        // Contact Card
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppTheme.primaryGold.withOpacity(0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "📞 معلومات التواصل",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "للاستفسارات أو لطلب الخدمات البرمجية",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.white54,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildContactRow(
                    Icons.person_outline,
                    "الاسم",
                    "صبري الربيزي",
                  ),
                  const Divider(color: Colors.white10),
                  _buildContactRow(
                    Icons.phone_iphone_rounded,
                    "رقم الهاتف",
                    "00967772055335",
                    onTap: () => _launchUrl("tel:00967772055335"),
                  ),
                  const Divider(color: Colors.white10),
                  _buildContactRow(
                    Icons.email_outlined,
                    "البريد الإلكتروني",
                    "s772055335@gmail.com",
                    onTap: () => _launchUrl("mailto:s772055335@gmail.com"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactRow(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.primaryGold, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.white54,
                    ),
                  ),
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                    textDirection:
                        TextDirection.ltr, // For phone/email handling
                    textAlign: TextAlign
                        .right, // Align right within the LTR/RTL context
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white24,
                size: 14,
              ),
          ],
        ),
      ),
    );
  }
}
