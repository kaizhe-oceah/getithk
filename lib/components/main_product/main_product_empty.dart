// Project imports:
import '../../imports.dart';

class MainProductEmpty extends StatelessWidget {
  final VoidCallback? onClearFilter;

  const MainProductEmpty({this.onClearFilter, super.key});

  @override
  Widget build(BuildContext context) {
    final bool filtered = onClearFilter != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32).r,
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(16).r,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            context.tr(
              filtered ? AppStrings.noMatchingProducts : AppStrings.noProducts,
            ),
            fontSize: kFont16,
            fontWeight: FontWeight.w700,
            textAlign: TextAlign.center,
          ),
          6.heightSpace,
          AppText(
            context.tr(
              filtered
                  ? AppStrings.noMatchingProductsHint
                  : AppStrings.noProductsHint,
            ),
            fontSize: kFont13,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
