import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:ramdan/screens/athkar_screen.dart';
import 'package:ramdan/screens/home_screen.dart';
import 'package:ramdan/screens/prayer_times_screen.dart';
import 'package:ramdan/screens/quran_index_screen.dart';
import 'package:ramdan/screens/live_tv_screen.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:ramdan/services/permission_manager.dart';
import 'package:ramdan/services/prayer_times_service.dart';
import 'package:ramdan/services/adhan_notification_service.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
import 'package:ramdan/services/unity_ads_service.dart';
import 'package:ramdan/widgets/permission_onboarding_dialog.dart';

class MainLayoutScreen extends StatefulWidget {
  const MainLayoutScreen({super.key});

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> {
  int _bottomNavIndex = 0; // Default to Home

  @override
  void initState() {
    super.initState();
    // Request permissions on startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRequestPermissions();
    });
  }

  Future<void> _checkAndRequestPermissions() async {
    final granted = await PermissionManager.arePermissionsGranted();
    if (!granted && mounted) {
      showDialog(
        context: context,
        barrierDismissible: false, // User must choose
        builder: (context) => PermissionOnboardingDialog(
          onContinue: () async {
            Navigator.pop(context);
            // User agreed, show system prompts
            await PermissionManager.requestInitialPermissions(context);
            // تحديث الموقع والمواقيت وإعادة جدولة الإشعارات فور منح الصلاحيات
            PrayerTimesService.notifyLocationChanged();
            await AdhanNotificationService.rescheduleNotifications();
          },
          onCancel: () async {
            Navigator.pop(context);
            // User refused, but we still init the plugin (so if they grant later, channels exist)
            await PermissionManager.initializeNotifications();
          },
        ),
      );
    } else {
      // Already granted, just ensure init is called
      if (mounted) {
        await PermissionManager.requestInitialPermissions(context);
      }
    }
  }
  // Logic:
  // 0: Home
  // 1: Prayer
  // 2: TV
  // 3: Athkar
  // FAB: Quran (Index 4 treated specially)

  // We need to map the bar indices to the actual screen list indices.
  // The bar has 4 items.
  // Index 0 -> Home
  // Index 1 -> Prayer
  // Index 2 -> TV
  // Index 3 -> Athkar
  // FAB Click -> Quran

  // Screen List:
  final List<Widget> _screens = [
    const HomeScreen(),
    const PrayerTimesScreen(),
    const LiveTvScreen(),
    const AthkarScreen(),
    const QuranIndexScreen(),
    // Settings moved to a separate route or maybe added if we have space,
    // but for now let's stick to 4 items + FAB.
    // If user needs Settings, we can add it or access from Home.
  ];

  // Icons for the bottom bar (excluding FAB)
  final List<IconData> _iconList = [
    Icons.home_rounded,
    Icons.watch_later_rounded,
    Icons.live_tv_rounded,
    Icons.spa_rounded,
  ];

  // We need a way to track if we are on Quran (FAB) or a bar item.
  // Let's us a distinct index for Quran, e.g., 4.

  void _onTap(int index) {
    setState(() {
      _bottomNavIndex = index;
    });
  }

  void _onFabTap() {
    setState(() {
      _bottomNavIndex = 4; // Quran
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // Important for the curve transparency
      body: Stack(
        children: [
          // 1. Main Content (Full Screen)
          Positioned.fill(child: _screens[_bottomNavIndex]),

          // 2. Unity Banner Ad (Overlay at Top)
          if (_bottomNavIndex != 4)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Center(
                  child: UnityBannerAd(
                    placementId: UnityAdsService.bannerPlacementId,
                    onLoad: (placementId) =>
                        debugPrint('Banner Loaded: $placementId'),
                    onFailed: (placementId, error, message) =>
                        debugPrint('Banner Failed: $error $message'),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primaryGold,
        onPressed: _onFabTap,
        shape: const CircleBorder(),
        child: const Icon(
          Icons.menu_book_rounded,
          color: AppTheme.primaryEmerald,
          size: 28,
        ),
        // params
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AnimatedBottomNavigationBar.builder(
        itemCount: _iconList.length,
        tabBuilder: (int index, bool isActive) {
          final color = isActive ? AppTheme.primaryGold : Colors.white70;
          return Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_iconList[index], size: 24, color: color),
              const SizedBox(height: 4),
              // Optional: Add labels if needed, or keeping it clean
            ],
          );
        },
        activeIndex: _bottomNavIndex == 4
            ? -1
            : _bottomNavIndex, // Hide selection if FAB is active
        gapLocation: GapLocation.center,
        notchSmoothness: NotchSmoothness.softEdge,
        leftCornerRadius: 32,
        rightCornerRadius: 32,
        onTap: _onTap,
        backgroundColor: AppTheme.primaryEmerald.withOpacity(
          0.95,
        ), // Slight transparency
        // other params
      ),
    );
  }
}
