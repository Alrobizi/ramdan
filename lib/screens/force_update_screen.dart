import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// شاشة تحديث إجباري — تمنع استخدام التطبيق حتى يكتمل التحديث من Google Play
class ForceUpdateScreen extends StatefulWidget {
  final AppUpdateInfo? updateInfo;
  const ForceUpdateScreen({super.key, this.updateInfo});

  @override
  State<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends State<ForceUpdateScreen> {
  bool _starting = false;
  bool _downloading = false;
  String? _error;
  StreamSubscription<InstallStatus>? _installSub;
  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=';

  @override
  void initState() {
    super.initState();
    _startUpdate();
  }

  Future<void> _startUpdate() async {
    if (_starting) return;
    setState(() {
      _starting = true;
      _error = null;
    });

    try {
      final info = widget.updateInfo ?? await InAppUpdate.checkForUpdate();

      if (info.immediateUpdateAllowed) {
        // تحديث فوري يديره Play بالكامل (ملء الشاشة)
        final result = await InAppUpdate.performImmediateUpdate();
        if (result == AppUpdateResult.userDeniedUpdate) {
          // المستخدم رفض — نبقى في شاشة الإجبار ونعيد المحاولة
          setState(() {
            _starting = false;
            _error = 'يجب التحديث للمتابعة في استخدام التطبيق';
          });
        } else {
          setState(() => _starting = false);
        }
        return;
      }

      if (info.flexibleUpdateAllowed) {
        // تحديث مرن: تنزيل في الخلفية ثم إكمال التثبيت — مع بقاء الشاشة سدّاً
        _installSub = InAppUpdate.installUpdateListener.listen((status) {
          if (!mounted) return;
          switch (status) {
            case InstallStatus.downloading:
              setState(() {
                _downloading = true;
                _error = null;
              });
            case InstallStatus.downloaded:
              InAppUpdate.completeFlexibleUpdate();
            case InstallStatus.failed:
            case InstallStatus.canceled:
              setState(() {
                _downloading = false;
                _error = 'تعذّر إكمال التحديث — حاول مرة أخرى';
              });
            default:
              break;
          }
        });
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          setState(() => _downloading = true);
        } else {
          setState(() {
            _starting = false;
            _error = 'تعذّر بدء التحديث — حاول مرة أخرى';
          });
        }
        return;
      }

      // التحديث داخل التطبيق غير متاح (لا يوجد Play) — فتح المتجر يدويًا
      setState(() {
        _starting = false;
        _downloading = false;
        _error = 'افتح Google Play يدويًا وحدّث التطبيق ثم عد إلى هنا';
      });
    } catch (e) {
      debugPrint('ForceUpdate error: $e');
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error = 'تعذّر الاتصال بالمتجر — تأكد من اتصال الإنترنت وحاول مجددًا';
      });
    }
  }

  Future<void> _openPlayStore() async {
    try {
      final pkg = await InAppUpdate.checkForUpdate();
      final uri = Uri.parse('$_playStoreUrl${pkg.packageName}');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      debugPrint('Cannot open Play Store');
    }
  }

  @override
  void dispose() {
    _installSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // منع الرجوع — تحديث إجباري
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF001510),
                Color(0xFF0D5D40),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.system_update_alt,
                      color: AppTheme.primaryGold, size: 80),
                  const SizedBox(height: 32),
                  Text(
                    'تحديث جديد متوفر!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'يجب تحديث التطبيق إلى الإصدار الأحدث قبل المتابعة.\nالتحديث يجلب لك أفضل تجربة وأحدث الميزات.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      height: 1.8,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 48),
                  if (_downloading)
                    const Column(
                      children: [
                        CircularProgressIndicator(color: AppTheme.primaryGold),
                        SizedBox(height: 16),
                        Text(
                          'جارٍ تنزيل التحديث...',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    )
                  else if (!_starting)
                    _buildButton(
                      label: 'تحديث الآن',
                      icon: Icons.system_update,
                      onTap: _startUpdate,
                    ),
                  const SizedBox(height: 16),
                  if (!_downloading && !_starting)
                    _buildButton(
                      label: 'فتح Google Play',
                      icon: Icons.shop_outlined,
                      onTap: _openPlayStore,
                      secondary: true,
                    ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        color: Colors.redAccent,
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool secondary = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary ? Colors.white12 : AppTheme.primaryGold,
          foregroundColor: secondary ? Colors.white : const Color(0xFF001510),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: Icon(icon),
        label: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
