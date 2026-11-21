import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:ramdan/services/adhan_notification_service.dart';

class PermissionManager {
  /// Requests initial permissions for Location and Notifications (Adhan)
  /// Call this when the app starts (e.g., initState of MainLayout)
  static Future<void> requestInitialPermissions(BuildContext context) async {
    await _requestNotificationPermission();
    await _requestLocationPermission();
    await initializeNotifications();
  }

  /// Check if core permissions are granted
  static Future<bool> arePermissionsGranted() async {
    if (kIsWeb) return true;

    // Check Notification
    if (await Permission.notification.isDenied) return false;

    // Check Location
    if (await Permission.location.isDenied) return false;

    return true;
  }

  static Future<void> _requestNotificationPermission() async {
    // Skip on Web if not needed/supported the same way
    if (kIsWeb) return;

    // Android 13+ requires explicit permission
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    // Check for exact alarm permission on Android 12+
    if (defaultTargetPlatform == TargetPlatform.android) {
      if (await Permission.scheduleExactAlarm.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
    }
  }

  static Future<void> _requestLocationPermission() async {
    if (kIsWeb) return;

    var status = await Permission.location.status;
    if (status.isDenied) {
      await Permission.location.request();
    }
  }

  static Future<void> initializeNotifications() async {
    await AdhanNotificationService.initialize();
  }
}
