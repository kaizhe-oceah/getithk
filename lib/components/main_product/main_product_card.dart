// Package imports:
import 'package:haptic_feedback/haptic_feedback.dart';

// Project imports:
import '../../imports.dart';
import '../../models/main_product_model.dart';
import 'main_product_get_it_card.dart';
import 'main_product_parts.dart';

class MainProductCard extends StatelessWidget {
  final MainProductModel product;
  final ValueChanged<int>? onDraw;
  final VoidCallback? onTopUp;
  final VoidCallback? onTap;
  final VoidCallback? onStarted;

  const MainProductCard({
    required this.product,
    this.onDraw,
    this.onTopUp,
    this.onTap,
    this.onStarted,
    super.key,
  });

  static const int getItCategoryId = 1;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onTap = this.onTap;
    // a soft tap felt as the card opens
    final VoidCallback? onTapWithHaptic = onTap == null
        ? null
        : () {
            Haptics.vibrate(HapticsType.soft);
            onTap();
          };

    return switch (product.categoryId) {
      getItCategoryId => MainProductGetItCard(
        product: product,
        onDraw: onDraw,
        onTopUp: onTopUp,
        onTap: onTapWithHaptic,
        onStarted: onStarted,
      ),

      _ => MainProductGetItCard(
        product: product,
        onDraw: onDraw,
        onTopUp: onTopUp,
        onTap: onTapWithHaptic,
        onStarted: onStarted,
      ),
    };
  }
}

class MainProductCardSkeleton extends StatelessWidget {
  const MainProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(8).r;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(14).r,
      ),
      child: AppSkeletonizer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AspectRatio(
              aspectRatio: MainProductImage.bannerAspectRatio,
              child: Bone(),
            ),
            Padding(
              padding: const EdgeInsets.all(12).r,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(width: 180.r, height: 22.r, borderRadius: radius),
                  12.heightSpace,
                  Bone(height: 22.r, borderRadius: radius),
                  12.heightSpace,
                  Bone(height: 46.r, borderRadius: radius),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
