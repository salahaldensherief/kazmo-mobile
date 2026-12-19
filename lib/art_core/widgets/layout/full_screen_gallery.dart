import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import '../images/app_images.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/widgets/layout/app_loader.dart';
import '../text/app_text.dart';

class FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String heroTag;

  const FullScreenGallery({
    super.key,
    required this.images,
    required this.initialIndex,
    required this.heroTag,
  });

  @override
  State<FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<FullScreenGallery> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Center(
                  child: Hero(
                    tag: index == 0 ? widget.heroTag : 'gallery_image_$index',
                    child: AppImage(
                      urlImg: widget.images[index],
                      fit: BoxFit.contain,
                      borderRadius: 0,
                      placeholderWidget: const Center(
                        child: AppLoader(size: 36),
                      ),
                      errorWidget: const Icon(Icons.error, color: Colors.white),
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(AppSpacingTokens.s16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black.withValues(alpha: 0.5),
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s12,
                      vertical: AppSpacingTokens.s8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(
                        AppRadiusTokens.dialog,
                      ),
                    ),
                    child: AppText(
                      text: "${_currentIndex + 1} / ${widget.images.length}",
                      color: Colors.white,
                      variant: AppTextVariant.body,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(
                    width: AppSpacingTokens.s48,
                  ), // Spacer for balance
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
