import 'package:flutter/material.dart';
import 'dart:async';
import 'package:ramdan/theme/app_theme.dart';
import 'package:ramdan/widgets/image_slider_background.dart';

class GlowingCountdownTimer extends StatefulWidget {
  final DateTime targetTime;
  final DateTime periodStartTime;
  final String label;
  final String iftarTime;
  final String suhoorTime;

  const GlowingCountdownTimer({
    super.key,
    required this.targetTime,
    required this.periodStartTime,
    required this.label,
    required this.iftarTime,
    required this.suhoorTime,
  });

  @override
  State<GlowingCountdownTimer> createState() => _GlowingCountdownTimerState();
}

class _GlowingCountdownTimerState extends State<GlowingCountdownTimer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;
  late Timer _timer;
  Duration _timeLeft = Duration.zero;
  double _progressValue = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(
      begin: 2.0,
      end: 10.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _calculateTimeLeft();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _calculateTimeLeft();
    });
  }

  @override
  void didUpdateWidget(covariant GlowingCountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetTime != widget.targetTime ||
        oldWidget.periodStartTime != widget.periodStartTime) {
      _calculateTimeLeft();
    }
  }

  void _calculateTimeLeft() {
    final now = DateTime.now();
    final difference = widget.targetTime.difference(now);

    if (difference.isNegative) {
      if (mounted) {
        setState(() {
          _timeLeft = Duration.zero;
          _progressValue = 1.0;
        });
      }
      return;
    }

    final totalDuration = widget.targetTime.difference(widget.periodStartTime);
    double progress = 0.0;
    if (totalDuration.inSeconds > 0) {
      final elapsed = now.difference(widget.periodStartTime);
      progress = (elapsed.inSeconds / totalDuration.inSeconds).clamp(0.0, 1.0);
    }

    if (mounted) {
      setState(() {
        _timeLeft = difference;
        _progressValue = progress;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer.cancel();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            // Background Slider
            const Positioned.fill(child: ImageSliderBackground()),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.primaryEmerald,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _glowAnimation,
                    builder: (context, child) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          // Glow Container
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryGold.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: _glowAnimation.value,
                                  spreadRadius: _glowAnimation.value / 3,
                                ),
                              ],
                            ),
                          ),
                          // Background Circle (Filled white to hide slider behind circle text area)
                          Container(
                            width: 110,
                            height: 110,
                            decoration: const BoxDecoration(
                              color: AppTheme.surfaceWhite,
                              shape: BoxShape.circle,
                            ),
                          ),
                          // Progress track
                          SizedBox(
                            width: 110,
                            height: 110,
                            child: CircularProgressIndicator(
                              value: 1.0,
                              strokeWidth: 5,
                              color: AppTheme.backgroundCream,
                            ),
                          ),
                          // Foreground Circle
                          SizedBox(
                            width: 110,
                            height: 110,
                            child: CircularProgressIndicator(
                              value: _progressValue,
                              strokeWidth: 5,
                              strokeCap: StrokeCap.round,
                              color: AppTheme.primaryGold,
                              backgroundColor: Colors.transparent,
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _formatDuration(_timeLeft),
                                style: Theme.of(context).textTheme.displayLarge
                                    ?.copyWith(fontSize: 20, letterSpacing: 1),
                              ),
                              Text(
                                "ساعة   دقيقة   ثانية",
                                style: Theme.of(
                                  context,
                                ).textTheme.labelSmall?.copyWith(fontSize: 8),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${(_progressValue * 100).toInt()}%",
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: AppTheme.primaryGold,
                                      fontSize: 12,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoColumn(
                        context,
                        "الافطار",
                        widget.iftarTime,
                        Icons.nights_stay_outlined,
                      ),
                      _buildInfoColumn(
                        context,
                        "السحور",
                        widget.suhoorTime,
                        Icons.wb_twilight,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoColumn(
    BuildContext context,
    String label,
    String time,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.secondaryEmerald),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              time,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }
}
