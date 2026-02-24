import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _keyPlayAdhanSound = 'play_adhan_sound';

  Future<bool> getPlayAdhanSound() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPlayAdhanSound) ?? true; // Default to true
  }

  Future<void> setPlayAdhanSound(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPlayAdhanSound, value);
  }
}
