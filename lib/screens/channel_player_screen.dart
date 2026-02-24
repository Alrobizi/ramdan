import 'package:flutter/material.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'dart:async';
import 'package:ramdan/services/unity_ads_service.dart';

class ChannelPlayerScreen extends StatefulWidget {
  final String streamUrl;
  final String channelName;

  const ChannelPlayerScreen({
    super.key,
    required this.streamUrl,
    required this.channelName,
  });

  @override
  State<ChannelPlayerScreen> createState() => _ChannelPlayerScreenState();
}

class _ChannelPlayerScreenState extends State<ChannelPlayerScreen> {
  // Standard Player
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;

  // YouTube Player
  YoutubePlayerController? _youtubeController;
  bool _isYoutube = false;

  bool _isError = false;
  Timer? _rewardedTimer;

  // Mock qualities for UI selection
  final List<String> _qualities = ['auto', '1080p', '720p', '480p'];
  String _currentQuality = 'auto';

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    _scheduleRewardedAd();
  }

  void _scheduleRewardedAd() {
    // Schedule ad after 30 seconds of watching
    _rewardedTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted) return;

      UnityAdsService.loadRewarded(
        onComplete: () {
          if (!mounted) return;

          // Pause current player
          if (_isYoutube) {
            _youtubeController?.pauseVideo();
          } else {
            _chewieController?.pause();
          }

          UnityAdsService.showRewarded(
            onReward: () {
              debugPrint("Reward Granted: Channels");
            },
            onFailed: () {
              // Resume on fail
              if (_isYoutube) {
                _youtubeController?.playVideo();
              } else {
                _chewieController?.play();
              }
            },
          );
        },
      );
    });
  }

  Future<void> _initializePlayer() async {
    try {
      if (widget.streamUrl.contains('youtube.com') ||
          widget.streamUrl.contains('youtu.be')) {
        _isYoutube = true;

        // Robust ID Extraction
        String? videoId;
        try {
          // 1. Try standard conversion
          videoId = YoutubePlayerController.convertUrlToId(widget.streamUrl);

          // 2. Manual fallback for some formats
          if (videoId == null) {
            if (widget.streamUrl.contains("v=")) {
              videoId = Uri.parse(widget.streamUrl).queryParameters['v'];
            } else if (widget.streamUrl.contains("youtu.be/")) {
              videoId = widget.streamUrl
                  .split("youtu.be/")
                  .last
                  .split("?")
                  .first;
            }
          }
        } catch (e) {
          debugPrint("Error parsing YouTube ID: $e");
        }

        if (videoId == null) throw Exception("Invalid YouTube URL");

        _youtubeController = YoutubePlayerController.fromVideoId(
          videoId: videoId,
          autoPlay: true,
          params: const YoutubePlayerParams(
            showControls: true,
            showFullscreenButton: true,
            strictRelatedVideos: true,
            playsInline: true, // Important for iOS/Web
            mute: false,
          ),
        );
      } else {
        _isYoutube = false;
        _videoPlayerController = VideoPlayerController.networkUrl(
          Uri.parse(widget.streamUrl),
        );

        await _videoPlayerController!.initialize();

        _chewieController = ChewieController(
          videoPlayerController: _videoPlayerController!,
          autoPlay: true,
          looping: true,
          isLive: true,
          aspectRatio: _videoPlayerController!.value.aspectRatio,
          errorBuilder: (context, errorMessage) {
            return Center(
              child: Text(
                'عذراً، البث غير متاح حالياً',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
            );
          },
          additionalOptions: (context) {
            return [
              OptionItem(
                onTap: (context) {
                  _showQualitySheet(context);
                },
                iconData: Icons.settings,
                title: 'دقة الفيديو ($_currentQuality)',
              ),
            ];
          },
        );
      }

      setState(() {});
    } catch (e) {
      setState(() {
        _isError = true;
      });
      print("Error initializing video player: $e");
    }
  }

  void _showQualitySheet(BuildContext context) {
    if (_isYoutube) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("التحكم بالجودة متاح داخل مشغل يوتيوب")),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "جودة الفيديو",
                style: GoogleFonts.amiri(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ..._qualities.map(
                (q) => ListTile(
                  leading: Icon(
                    q == _currentQuality
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: AppTheme.primaryGold,
                  ),
                  title: Text(
                    q,
                    style: GoogleFonts.poppins(color: Colors.white),
                  ),
                  onTap: () {
                    setState(() {
                      _currentQuality = q;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("تم تغيير الدقة إلى $q")),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _rewardedTimer?.cancel();
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    if (_isYoutube) {
      _youtubeController?.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: const BackButton(color: Colors.white),
        title: Text(
          widget.channelName,
          style: GoogleFonts.amiri(color: Colors.white),
        ),
      ),
      body: Center(
        child: _isError
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 50),
                  const SizedBox(height: 10),
                  Text(
                    "حدث خطأ في تشغيل البث",
                    style: GoogleFonts.poppins(color: Colors.white),
                  ),
                ],
              )
            : _buildPlayer(),
      ),
    );
  }

  Widget _buildPlayer() {
    if (_isYoutube) {
      if (_youtubeController == null) {
        return const CircularProgressIndicator(color: AppTheme.primaryGold);
      }
      return YoutubePlayer(
        controller: _youtubeController!,
        aspectRatio: 16 / 9,
      );
    } else {
      if (_chewieController != null &&
          _chewieController!.videoPlayerController.value.isInitialized) {
        return Chewie(controller: _chewieController!);
      } else {
        return const CircularProgressIndicator(color: AppTheme.primaryGold);
      }
    }
  }
}
