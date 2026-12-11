// Project imports:
import '../../imports.dart';
import '../../models/main_product_model.dart';
import 'main_product_parts.dart';

class MainProductGetItCard extends StatelessWidget {
  final MainProductModel product;
  final ValueChanged<int>? onDraw;
  final VoidCallback? onTopUp;
  final VoidCallback? onTap;
  final VoidCallback? onStarted;

  const MainProductGetItCard({
    required this.product,
    this.onDraw,
    this.onTopUp,
    this.onTap,
    this.onStarted,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return InkWellWrapper(
      onTap: onTap,
      pressedScale: 0.97,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(14).r,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MainProductImage(image: product.image),
            MainProductCountdown(
              product: product,
              onStarted: onStarted,
              builder: (context) {
                final Duration? toStart = product.timeToStart;
                // the start's countdown first; the end's once it has started
                final Duration? toEnd = toStart == null
                    ? product.timeToEnd
                    : null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12).r,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (product.tags.isNotEmpty) ...[
                            MainProductTags(tags: product.tags),
                            10.heightSpace,
                          ],
                          MainProductPriceAndStock(product: product),
                          if (product.hasTopupUnlock) ...[
                            12.heightSpace,
                            MainProductTopupUnlock(product: product),
                          ],
                          12.heightSpace,
                          if (toEnd != null) ...[
                            MainProductEndsIn(left: toEnd),
                            8.heightSpace,
                          ],
                          MainProductDrawButtons(
                            product: product,
                            onDraw: onDraw,
                            onTopUp: onTopUp,
                          ),
                        ],
                      ),
                    ),
                    if (toStart != null) MainProductStartsIn(left: toStart),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
