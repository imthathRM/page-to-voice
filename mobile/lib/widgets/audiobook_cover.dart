import 'package:flutter/material.dart';

import '../models/mock_data.dart';
import '../theme/app_theme.dart';

/// Stylized book cover artwork matching the Figma audiobook cards without external images.
class AudiobookCover extends StatelessWidget {
  const AudiobookCover({
    super.key,
    required this.style,
    this.width = 70,
    this.height = 88,
    this.showAudioBadge = false,
  });

  final BookCoverStyle style;
  final double width;
  final double height;
  final bool showAudioBadge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: width,
            height: height,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: _gradientFor(style),
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x140F172A),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: _buildCoverContent(),
          ),
          if (showAudioBadge)
            Positioned(
              right: 4,
              bottom: 4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xCC0F172A),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.volume_up_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  LinearGradient _gradientFor(BookCoverStyle coverStyle) {
    switch (coverStyle) {
      case BookCoverStyle.cleanCode:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3EFE8), Color(0xFFCAD8D6)],
        );
      case BookCoverStyle.computerNetworking:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MockAppData.coverNavy, MockAppData.coverTeal],
        );
      case BookCoverStyle.designingData:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3F6F5), MockAppData.coverMint],
        );
    }
  }

  Widget _buildCoverContent() {
    switch (style) {
      case BookCoverStyle.cleanCode:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'CLEAN CODE\nARCHITECTURE',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 6.2,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.15,
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                3,
                (_) => Container(
                  width: 11,
                  height: 22,
                  decoration: BoxDecoration(
                    color: MockAppData.coverTeal,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ],
        );
      case BookCoverStyle.computerNetworking:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Computer\nNetworking',
              style: TextStyle(
                fontSize: 7,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.15,
              ),
            ),
            const Spacer(),
            Align(
              alignment: Alignment.bottomRight,
              child: Icon(
                Icons.hub_outlined,
                size: width * 0.36,
                color: AppColors.accentMint,
              ),
            ),
          ],
        );
      case BookCoverStyle.designingData:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'DATA-INTENSIVE',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 5.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              height: height * 0.44,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.primarySoftBorder),
              ),
              child: const Icon(
                Icons.account_tree_outlined,
                size: 16,
                color: AppColors.primary,
              ),
            ),
          ],
        );
    }
  }
}
