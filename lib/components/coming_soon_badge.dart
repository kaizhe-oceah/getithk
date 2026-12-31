// Project imports:
import '../imports.dart';

/// 敬請期待 with a clock, on top of a picture that has no page to open yet.
class ComingSoonBadge extends StatelessWidget {
  final bool dense;

  const ComingSoonBadge({this.dense = false, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 7 : 10,
        vertical: dense ? 3 : 5,
      ).r,
      decoration: BoxDecoration(
        color: AppColors.blackColor.wOpacity(0.65),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Iconsax.clock,
            size: (dense ? 11 : 14).r,
            color: AppColors.whiteColor,
          ),
          4.widthSpace,
          AppText(
            context.tr(AppStrings.comingSoon),
            fontSize: dense ? kFont10 : kFont12,
            fontWeight: FontWeight.w600,
            color: AppColors.whiteColor,
          ),
        ],
      ),
    );
  }
}
