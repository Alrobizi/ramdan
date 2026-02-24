import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ramdan/screens/splash_screen.dart';
import 'package:ramdan/theme/app_theme.dart';

// Removed QuranLibrary import as it's now in SplashScreen
// import 'package:quran_library/quran_library.dart';

import 'package:ramdan/services/unity_ads_service.dart';
import 'package:ramdan/services/adhan_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // تهيئة Unity Ads - wrapped in try/catch to not block app
    try {
      if (kDebugMode) {
        // Only await in debug mode to see errors, otherwise run in background
        await UnityAdsService.init();
      } else {
        UnityAdsService.init();
      }
    } catch (e) {
      debugPrint('Error initializing Unity Ads: $e');
    }

    // تهيئة خدمة إشعارات الأذان (للجوال فقط)
    if (!kIsWeb) {
      try {
        await AdhanNotificationService.initialize();
        await AdhanNotificationService.scheduleTodayNotifications();
      } catch (e) {
        debugPrint('Error initializing Notifications: $e');
      }
    }
  } catch (e) {
    debugPrint('Critical error during app initialization: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تقويم رمضان',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Localization Support
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar', 'SA'), // Arabic
      ],
      locale: const Locale('ar', 'SA'), // Force Arabic
      home: const SplashScreen(),
    );
  }
}
