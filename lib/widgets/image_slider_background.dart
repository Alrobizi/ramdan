import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:ramdan/theme/app_theme.dart';

class ImageSliderBackground extends StatefulWidget {
  final double? height;
  const ImageSliderBackground({super.key, this.height});

  @override
  State<ImageSliderBackground> createState() => _ImageSliderBackgroundState();
}

class _ImageSliderBackgroundState extends State<ImageSliderBackground> {
  int _currentIndex = 0;
  final List<String> _images = [
    'assets/images/92ba20246f2f364e6907972eaac0150a.webp',
    'assets/images/fgs.webp',
    'assets/images/Gemini_Generated_Image_x5ij0qx5ij0qx5ij.png',
    'assets/images/Gemini_Generated_Image_y2whwmy2whwmy2wh.png',
    'assets/images/htgh.webp',
  ];

  @override
  Widget build(BuildContext context) {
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
                autoPlay: true,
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
                        child: Image.asset(
                          path,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => Container(
                            color: AppTheme.primaryEmerald.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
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
