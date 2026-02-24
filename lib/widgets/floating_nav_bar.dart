import 'package:flutter/material.dart';
import 'package:ramdan/screens/prayer_times_screen.dart';
import 'package:ramdan/screens/quran_index_screen.dart';
import 'package:ramdan/screens/settings_screen.dart';
import 'package:ramdan/screens/athkar_screen.dart';
import 'package:ramdan/screens/live_tv_screen.dart';
import 'dart:ui';
import 'package:ramdan/theme/app_theme.dart';

class FloatingNavBar extends StatelessWidget {
  final int activeIndex;

  const FloatingNavBar({super.key, this.activeIndex = 0});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: AppTheme.primaryEmerald.withOpacity(0.9),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryEmerald.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(
                  context,
                  Icons.mosque_rounded,
                  activeIndex == 0,
                  () {
                    if (activeIndex != 0) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  },
                ),
                _buildNavItem(
                  context,
                  Icons.watch_later_rounded,
                  activeIndex == 1,
                  () {
                    if (activeIndex != 1) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrayerTimesScreen(),
                        ),
                      );
                    }
                  },
                ),
                _buildNavItem(
                  context,
                  Icons.auto_stories_rounded,
                  activeIndex == 2,
                  () {
                    if (activeIndex != 2) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const QuranIndexScreen(),
                        ),
                      );
                    }
                  },
                ),
                _buildNavItem(context, Icons.spa_rounded, activeIndex == 3, () {
                  if (activeIndex != 3) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AthkarScreen(),
                      ),
                    );
                  }
                }),
                _buildNavItem(
                  context,
                  Icons.live_tv_rounded,
                  activeIndex == 4,
                  () {
                    if (activeIndex != 4) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LiveTvScreen(),
                        ),
                      );
                    }
                  },
                ),
                _buildNavItem(
                  context,
                  Icons.tune_rounded,
                  activeIndex == 5,
                  () {
                    if (activeIndex != 5) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: isSelected
            ? BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              )
            : null,
        child: Icon(
          icon,
          color: isSelected ? AppTheme.primaryGold : Colors.white70,
          size: 26,
        ),
      ),
    );
  }
}
