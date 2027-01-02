// Project imports:
import '../../imports.dart';
import '../../models/upgrade_record_model.dart';
import '../../utils/upgrade_math.dart';
import '../sub_product/sub_product_parts.dart';
import 'upgrade_parts.dart';

enum UpgradeResultAction { details }

/// Up as soon as an upgrade is sent: the target's card under a spinner
/// till [result] is in (and a moment has passed), then the win or the loss.
/// It closes by itself if there's no result to show.
class UpgradeResultDialog extends StatefulWidget {
  final String? image;
  final Future<UpgradeRecordModel?> result;

  const UpgradeResultDialog({
    required this.image,
    required this.result,
    super.key,
  });

  static Future<UpgradeResultAction?> show(
    BuildContext context, {
    required String? image,
    required Future<UpgradeRecordModel?> result,
  }) {
    return DialogHelper<UpgradeResultAction>().showDefaultDialog(
      context2: context,
      barrierDismissible: false,
      child: UpgradeResultDialog(image: image, result: result),
    );
  }

  @override
  State<UpgradeResultDialog> createState() => _UpgradeResultDialogState();
}

class _UpgradeResultDialogState extends State<UpgradeResultDialog> {
  static const Duration _suspense = Duration(milliseconds: 1600);

  UpgradeRecordModel? _record;

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  Future<void> _reveal() async {
    final Future<void> suspense = Future<void>.delayed(_suspense);
    final UpgradeRecordModel? record = await widget.result.catchError(
      (_) => null,
    );
    if (!mounted) return;

    if (record == null) {
      Navigator.of(context).pop();
      return;
    }
    await suspense;
    if (!mounted) return;

    record.isSuccess
        ? HapticFeedback.heavyImpact()
        : HapticFeedback.mediumImpact();
    setState(() => _record = record);
  }

  @override
  Widget build(BuildContext context) {
    final UpgradeRecordModel? record = _record;

    return PopScope(
      canPop: record != null,
      child: Dialog(
        backgroundColor: AppColors.surfaceColor,
        surfaceTintColor: AppColors.transparentColor,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 32,
          vertical: 40,
        ).r,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18).r,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 20).r,
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: record == null
                  ? _rolling(context)
                  : _result(context, record),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(String? image, {double width = 96}) {
    return SizedBox(
      width: width.r,
      child: AspectRatio(
        aspectRatio: SubProductTile.imageAspectRatio,
        child: AppImage(
          name: image,
          fit: BoxFit.contain,
          borderRadius: BorderRadius.circular(8).r,
        ),
      ),
    );
  }

  Widget _rolling(BuildContext context) {
    final double size = 176.r;

    return Column(
      key: const ValueKey('rolling'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  strokeWidth: 4.r,
                  strokeCap: StrokeCap.round,
                  color: context.color.primary,
                  backgroundColor: AppColors.greyLight2Color,
                ),
              ),
              _card(widget.image, width: 84),
            ],
          ),
        ),
        18.heightSpace,
        AppText(
          context.tr(AppStrings.upgradeRolling),
          fontSize: kFont16,
          fontWeight: FontWeight.w700,
        ),
      ],
    );
  }

  Widget _result(BuildContext context, UpgradeRecordModel record) {
    final bool isSuccess = record.isSuccess;
    final Color color = isSuccess
        ? AppColors.toastSuccessColor
        : AppColors.loginHintColor;
    final String? image =
        record.grantedStock?.image ?? record.target?.image ?? widget.image;
    final String message = isSuccess
        ? context.tr(AppStrings.upgradeSuccessDesc)
        : context.tr(AppStrings.upgradeFailDesc);
    final EdgeInsets buttonPadding = const EdgeInsets.symmetric(vertical: 12).r;

    return Column(
      key: const ValueKey('result'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              color: color.wOpacity(0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSuccess ? Icons.check_rounded : Icons.close_rounded,
              size: 26.r,
              color: color,
            ),
          ),
        ),
        10.heightSpace,
        AppText(
          context.tr(
            isSuccess
                ? AppStrings.upgradeSuccessTitle
                : AppStrings.upgradeFailTitle,
          ),
          fontSize: kFont18,
          fontWeight: FontWeight.w800,
          color: isSuccess ? color : null,
          textAlign: TextAlign.center,
        ),
        14.heightSpace,
        Center(
          child: Opacity(opacity: isSuccess ? 1 : 0.4, child: _card(image)),
        ),
        10.heightSpace,
        AppText(
          record.target?.name ?? '',
          fontSize: kFont13,
          fontWeight: FontWeight.w600,
          maxLines: 2,
          isOverflow: true,
          textAlign: TextAlign.center,
        ),
        4.heightSpace,
        UpgradeAmount(amount: upgradeAmount(record.target?.amount)),
        10.heightSpace,
        AppText(
          message,
          fontSize: kFont12,
          color: AppColors.loginHintColor,
          textAlign: TextAlign.center,
          height: 1.4,
        ),
        6.heightSpace,
        AppText(
          '${context.tr(AppStrings.upgradeSuccessRate)} '
          '${formatUpgradePercent(upgradeAmount(record.successPercentage))}%',
          fontSize: kFont12,
          color: AppColors.loginHintColor,
          textAlign: TextAlign.center,
        ),
        18.heightSpace,
        Row(
          children: [
            Expanded(
              child: AppButtonWidget(
                text: context.tr(AppStrings.upgradeViewDetails),
                radius: 10,
                textSize: kFont13,
                fontWeight: FontWeight.w600,
                buttonColor: AppColors.greyBackgroundColor,
                textColor: AppColors.loginTextColor,
                padding: buttonPadding,
                onTap: () =>
                    Navigator.of(context).pop(UpgradeResultAction.details),
              ),
            ),
            10.widthSpace,
            Expanded(
              child: AppButtonWidget(
                text: context.tr(AppStrings.upgradeAgain),
                radius: 10,
                textSize: kFont13,
                fontWeight: FontWeight.w600,
                textColor: AppColors.whiteColor,
                padding: buttonPadding,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
