import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:ramdan/services/banner_service.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

/// خلفية سلايدر البانرات.
///
/// تُدار الصور من [BannerService] (كاش محلي ← شبكة ← صور احتياطية)،
/// ويمكن تحديثها عن بُعد من صفحة «مدير البانر» دون إعادة نشر التطبيق.
class ImageSliderBackground extends StatefulWidget {
  final double? height;
  const ImageSliderBackground({super.key, this.height});

  @override
  State<ImageSliderBackground> createState() => _ImageSliderBackgroundState();
}

class _ImageSliderBackgroundState extends State<ImageSliderBackground> {
  int _currentIndex = 0;
  List<String> _images = const [];

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    // 1) قائمة فورية من الكاش المحلي أو الصور الاحتياطية.
    final cached = await BannerService.instance.loadBanners();
    if (!mounted) return;
    setState(() => _images = cached);

    // 2) تحديث من الشبكة في الخلفية عند توفر قائمة أحدث.
    final fresh = await BannerService.instance.refreshFromNetwork();
    if (fresh.isNotEmpty && !listEquals(fresh, _images) && mounted) {
      setState(() {
        _images = fresh;
        if (_currentIndex >= fresh.length) _currentIndex = 0;
      });
    }
  }

  bool listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Widget _buildImage(String path) {
    if (BannerService.isNetwork(path)) {
      return CachedNetworkImage(
        imageUrl: path,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 300),
        placeholder: (c, _) => Container(
          color: AppTheme.primaryEmerald.withValues(alpha: 0.1),
        ),
        errorWidget: (c, _, __) => Container(
          color: AppTheme.primaryEmerald.withValues(alpha: 0.2),
        ),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (c, e, s) => Container(
        color: AppTheme.primaryEmerald.withValues(alpha: 0.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_images.isEmpty) {
      return Container(
        color: AppTheme.primaryEmerald.withValues(alpha: 0.1),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // If height is provided use it, otherwise use available max height if known, else default
        final effectiveHeight =
            widget.height ??
            (constraints.maxHeight != double.infinity
                ? constraints.maxHeight
                : 300.0);

        return Stack(
          alignment: Alignment.bottomCenter, // For dots
          children: [
            CarouselSlider(
              options: CarouselOptions(
                height: effectiveHeight,
                viewportFraction: 1.0,
                autoPlay: _images.length > 1,
                autoPlayInterval: const Duration(seconds: 5),
                onPageChanged: (index, reason) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
              ),
              items: _images.map((path) {
                return SizedBox(
                  width: double.infinity,
                  height: effectiveHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: 0.5, // "Transparency 50%" as requested
                        child: _buildImage(path),
                      ),
                      // Gradient Overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppTheme.surfaceWhite.withValues(alpha: 0.1),
                              AppTheme.surfaceWhite.withValues(alpha: 0.8),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),

            if (_images.length > 1)
              Positioned(
                bottom: 15,
                child: AnimatedSmoothIndicator(
                  activeIndex: _currentIndex,
                  count: _images.length,
                  effect: const ExpandingDotsEffect(
                    dotHeight: 6,
                    dotWidth: 6,
                    activeDotColor: AppTheme.primaryEmerald,
                    dotColor: AppTheme.textGrey,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
