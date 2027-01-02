// Package imports:
import 'package:percent_indicator/percent_indicator.dart';

// Project imports:
import '../../controllers/upgrade_controller.dart';
import '../../imports.dart';
import '../../models/backpack_model.dart';
import '../../models/upgrade_target_model.dart';
import '../../utils/upgrade_math.dart';
import '../main_product/main_product_parts.dart';
import '../sub_product/sub_product_parts.dart';

/// A card's value: the coin, then "12,000 pt".
class UpgradeAmount extends StatelessWidget {
  final double amount;
  final double fontSize;
  final Color? color;

  const UpgradeAmount({
    required this.amount,
    this.fontSize = kFont12,
    this.color,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final double coinSize = (fontSize + 2).r;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AppImage(
          name: AppAssets.coins,
          width: coinSize,
          height: coinSize,
          fit: BoxFit.contain,
        ),
        3.widthSpace,
        Flexible(
          child: AppText(
            '${formatMainProductAmount(amount)} pt',
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: color,
            maxLines: 1,
            isOverflow: true,
          ),
        ),
      ],
    );
  }
}

/// The top of the page: the cards to use, the chance, and the target.
class UpgradeStage extends StatelessWidget {
  final UpgradeController controller;

  const UpgradeStage({required this.controller, super.key});

  @override
  Widget build(BuildContext context) {
    final Color primary = context.color.primary;
    final List<UpgradePick> picks = controller.picks.values.toList();
    final UpgradeTargetModel? target = controller.target;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        kHorizontalPadding,
        16,
        kHorizontalPadding,
        14,
      ).r,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [primary.wOpacity(0.1), primary.wOpacity(0)],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: UpgradeSlot(
              image: picks.firstOrNull?.stock.image,
              isFilled: picks.isNotEmpty,
              count: controller.pickedCount,
              label: picks.isEmpty
                  ? context.tr(AppStrings.upgradeSelectCards)
                  : context.tr(
                      AppStrings.upgradeCardsSelected,
                      args: ['${controller.pickedCount}'],
                    ),
              amount: picks.isEmpty ? null : controller.pickedAmount,
              isActive: controller.tab == UpgradeTab.backpack,
              onTap: () => controller.onSelectTab(UpgradeTab.backpack),
              onClear: controller.onClearPicks,
            ),
          ),
          Expanded(flex: 6, child: _gauge(context)),
          Expanded(
            flex: 5,
            child: UpgradeSlot(
              image: target?.image,
              isFilled: target != null,
              label: target?.name ?? context.tr(AppStrings.upgradeSelectTarget),
              amount: target == null ? null : upgradeAmount(target.amount),
              isActive: controller.tab == UpgradeTab.targets,
              onTap: () => controller.onSelectTab(UpgradeTab.targets),
              onClear: controller.onClearTarget,
            ),
          ),
        ],
      ),
    );
  }

  Widget _gauge(BuildContext context) {
    final UpgradeChance? chance = controller.chance;
    final bool isOut = chance != null && !chance.isInRange;

    return Column(
      children: [
        CircularPercentIndicator(
          radius: 46.r,
          lineWidth: 7.r,
          percent: (chance?.percent ?? 0) / 100,
          animation: true,
          animateFromLastPercent: true,
          animationDuration: 350,
          circularStrokeCap: CircularStrokeCap.round,
          backgroundColor: AppColors.greyLight2Color,
          progressColor: isOut
              ? AppColors.toastWarningColor
              : context.color.primary,
          center: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10).r,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(
                    chance?.text ?? '0%',
                    fontSize: kFont20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(
                    context.tr(AppStrings.upgradeSuccessRate),
                    fontSize: kFont10,
                    color: AppColors.loginHintColor,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        10.heightSpace,
        _status(context),
      ],
    );
  }

  Widget _status(BuildContext context) {
    final (String text, Color color) = switch (controller.step) {
      UpgradeStep.loading => (AppStrings.loading, AppColors.loginHintColor),
      UpgradeStep.reload => (
        AppStrings.upgradeStatusLoadFailed,
        AppColors.toastWarningColor,
      ),
      UpgradeStep.disabled => (
        AppStrings.upgradeStatusClosed,
        AppColors.loginHintColor,
      ),
      UpgradeStep.pickCards => (
        AppStrings.upgradeStatusStart,
        AppColors.loginHintColor,
      ),
      UpgradeStep.pickTarget => (
        AppStrings.upgradeSelectTarget,
        AppColors.loginHintColor,
      ),
      UpgradeStep.tooMany => (
        AppStrings.upgradeStatusTooMany,
        AppColors.toastWarningColor,
      ),
      UpgradeStep.tooLow => (
        AppStrings.upgradeStatusTooLow,
        AppColors.toastWarningColor,
      ),
      UpgradeStep.tooHigh => (
        AppStrings.upgradeStatusTooHigh,
        AppColors.toastWarningColor,
      ),
      UpgradeStep.ready => (
        AppStrings.upgradeStatusReady,
        AppColors.toastSuccessColor,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4).r,
      decoration: BoxDecoration(
        color: color.wOpacity(0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: AppText(
        context.tr(text),
        fontSize: kFont11,
        fontWeight: FontWeight.w600,
        color: color,
        maxLines: 1,
        isOverflow: true,
      ),
    );
  }
}

/// One side of the stage: a card-shaped box to tap, empty or showing what
/// was picked, with its label and value under it.
class UpgradeSlot extends StatelessWidget {
  final String? image;
  final bool isFilled;
  final int count;
  final String label;
  final double? amount;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const UpgradeSlot({
    required this.image,
    required this.isFilled,
    required this.label,
    required this.amount,
    required this.isActive,
    required this.onTap,
    required this.onClear,
    this.count = 1,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = context.color.primary;

    return Column(
      children: [
        SizedBox(
          width: 76.r,
          child: AspectRatio(
            aspectRatio: SubProductTile.imageAspectRatio,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: InkWellWrapper(
                    onTap: onTap,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(4).r,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceColor,
                        borderRadius: BorderRadius.circular(10).r,
                        border: Border.all(
                          color: isActive ? primary : primary.wOpacity(0.3),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primary.wOpacity(isActive ? 0.16 : 0.06),
                            blurRadius: 10.r,
                            offset: Offset(0, 3.r),
                          ),
                        ],
                      ),
                      child: isFilled
                          ? AppImage(
                              name: image,
                              fit: BoxFit.contain,
                              borderRadius: BorderRadius.circular(6).r,
                            )
                          : Center(
                              child: Icon(
                                Icons.add_rounded,
                                size: 28.r,
                                color: primary,
                              ),
                            ),
                    ),
                  ),
                ),
                if (isFilled && count > 1)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: SubProductQuantityBadge(quantity: count),
                    ),
                  ),
                if (isFilled)
                  Positioned(top: -8.r, right: -8.r, child: _clear()),
              ],
            ),
          ),
        ),
        8.heightSpace,
        AppText(
          label,
          fontSize: kFont12,
          fontWeight: FontWeight.w600,
          maxLines: 1,
          isOverflow: true,
          textAlign: TextAlign.center,
        ),
        3.heightSpace,
        Opacity(
          opacity: amount == null ? 0 : 1,
          child: UpgradeAmount(amount: amount ?? 0),
        ),
      ],
    );
  }

  Widget _clear() {
    return InkWellWrapper(
      onTap: onClear,
      child: Padding(
        padding: const EdgeInsets.all(2).r,
        child: Container(
          width: 20.r,
          height: 20.r,
          decoration: const BoxDecoration(
            color: AppColors.quantityBadgeColor,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.close_rounded,
            size: 13.r,
            color: AppColors.whiteColor,
          ),
        ),
      ),
    );
  }
}

/// 我的背包 | 升級目標, each with how many it lists.
class UpgradeTabs extends StatelessWidget {
  final UpgradeTab selected;
  final Map<UpgradeTab, int?> counts;
  final ValueChanged<UpgradeTab> onSelect;

  const UpgradeTabs({
    required this.selected,
    required this.counts,
    required this.onSelect,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3).r,
      decoration: BoxDecoration(
        color: AppColors.greyBackgroundColor,
        borderRadius: BorderRadius.circular(12).r,
      ),
      child: Row(
        children: [
          for (final UpgradeTab tab in UpgradeTab.values)
            Expanded(child: _tab(context, tab)),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, UpgradeTab tab) {
    final bool isOn = tab == selected;
    final int? count = counts[tab];

    return InkWellWrapper(
      onTap: () => onSelect(tab),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6).r,
        decoration: BoxDecoration(
          color: isOn ? AppColors.surfaceColor : AppColors.transparentColor,
          borderRadius: BorderRadius.circular(9).r,
          boxShadow: [
            if (isOn)
              BoxShadow(
                color: AppColors.blackColor.wOpacity(0.08),
                blurRadius: 6.r,
                offset: Offset(0, 1.r),
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: AppText(
                context.tr(tab.label),
                fontSize: kFont13,
                fontWeight: FontWeight.w600,
                color: isOn ? context.color.primary : AppColors.loginHintColor,
                maxLines: 1,
                isOverflow: true,
              ),
            ),
            if (count != null) ...[
              5.widthSpace,
              AppText(
                NumberFormat('#,##0').format(count),
                fontSize: kFont11,
                color: AppColors.loginHintColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A card in either grid: its picture with [overlays] on it, its name on
/// two lines and its value.
class UpgradeTile extends StatelessWidget {
  final String? image;
  final String? name;
  final double amount;
  final bool selected;
  final bool dimmed;
  final bool isLoading;
  final VoidCallback? onTap;
  final List<Widget> overlays;

  const UpgradeTile({
    required this.image,
    required this.name,
    required this.amount,
    this.selected = false,
    this.dimmed = false,
    this.isLoading = false,
    this.onTap,
    this.overlays = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = context.color.primary;
    final bool isOn = selected && !isLoading;

    return InkWellWrapper(
      onTap: isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(6).r,
        decoration: BoxDecoration(
          color: isOn ? primary.wOpacity(0.08) : AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(10).r,
          border: Border.all(
            color: isOn ? primary : AppColors.greyLight2Color,
            width: 1.2,
          ),
        ),
        child: Opacity(
          opacity: dimmed ? 0.4 : 1,
          child: AppSkeletonizer(
            enabled: isLoading,
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: SubProductTile.imageAspectRatio,
                  child: isLoading
                      ? Bone(borderRadius: BorderRadius.circular(6).r)
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            AppImage(
                              name: image,
                              fit: BoxFit.contain,
                              borderRadius: BorderRadius.circular(6).r,
                            ),
                            ...overlays,
                          ],
                        ),
                ),
                6.heightSpace,
                // always two lines tall, so a row's tiles line up
                Stack(
                  alignment: Alignment.center,
                  children: [
                    const Opacity(
                      opacity: 0,
                      child: AppText('\n', fontSize: kFont11, maxLines: 2),
                    ),
                    AppText(
                      name ?? '',
                      fontSize: kFont11,
                      maxLines: 2,
                      isOverflow: true,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
                4.heightSpace,
                UpgradeAmount(amount: amount, color: primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpgradeCheck extends StatelessWidget {
  const _UpgradeCheck();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20.r,
      height: 20.r,
      decoration: BoxDecoration(
        color: context.color.primary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.whiteColor, width: 1.5),
      ),
      child: Icon(Icons.check_rounded, size: 13.r, color: AppColors.whiteColor),
    );
  }
}

Widget _gradeArt(BuildContext context, ProductGrade grade) {
  final double height = 18.r;
  final double width = height * SubProductGradeTitle.artworkAspectRatio;

  return AppImage(
    name: grade.image,
    width: width,
    height: height,
    fit: BoxFit.contain,
    cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
  );
}

/// A backpack row to use: tap to pick one copy; with more copies, the
/// stepper on it sets how many.
class UpgradeStockTile extends StatelessWidget {
  final BackpackModel stock;
  final int count;
  final bool dimmed;
  final bool isLoading;
  final VoidCallback onTap;
  final ValueChanged<int> onChangeCount;

  const UpgradeStockTile({
    required this.stock,
    required this.count,
    required this.onTap,
    required this.onChangeCount,
    this.dimmed = false,
    this.isLoading = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final ProductGrade? grade = stock.grade;
    final bool isPicked = count > 0;

    return UpgradeTile(
      image: stock.image,
      name: stock.name,
      amount: stock.amount,
      selected: isPicked,
      dimmed: dimmed,
      isLoading: isLoading,
      onTap: onTap,
      overlays: [
        if (grade != null)
          Positioned(top: 0, left: 0, child: _gradeArt(context, grade)),
        if (isPicked)
          Positioned(top: 2.r, right: 2.r, child: const _UpgradeCheck()),
        if (isPicked && stock.quantity > 1)
          Positioned(
            left: 2.r,
            right: 2.r,
            bottom: 2.r,
            child: UpgradeStepper(
              count: count,
              max: stock.quantity,
              onChange: onChangeCount,
            ),
          )
        else if (stock.quantity > 1)
          Positioned(
            right: 0,
            bottom: 0,
            child: SubProductQuantityBadge(quantity: stock.quantity),
          ),
      ],
    );
  }
}

/// − 2/3 +: how many of a row's copies to use.
class UpgradeStepper extends StatelessWidget {
  final int count;
  final int max;
  final ValueChanged<int> onChange;

  const UpgradeStepper({
    required this.count,
    required this.max,
    required this.onChange,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28.r,
      decoration: BoxDecoration(
        color: AppColors.quantityBadgeColor,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        children: [
          _button(Icons.remove_rounded, () => onChange(-1)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(
                '$count/$max',
                fontSize: kFont11,
                fontWeight: FontWeight.w700,
                color: AppColors.whiteColor,
              ),
            ),
          ),
          _button(Icons.add_rounded, count < max ? () => onChange(1) : null),
        ],
      ),
    );
  }

  Widget _button(IconData icon, VoidCallback? onTap) {
    return InkWellWrapper(
      onTap: onTap ?? () {},
      child: SizedBox(
        width: 30.r,
        height: 28.r,
        child: Icon(
          icon,
          size: 16.r,
          color: AppColors.whiteColor.wOpacity(onTap == null ? 0.35 : 1),
        ),
      ),
    );
  }
}

/// A card to try to win; with cards picked, the chance they'd give it.
class UpgradeTargetTile extends StatelessWidget {
  final UpgradeTargetModel target;
  final bool selected;
  final UpgradeChance? chance;
  final bool isLoading;
  final VoidCallback onTap;

  const UpgradeTargetTile({
    required this.target,
    required this.selected,
    required this.chance,
    required this.onTap,
    this.isLoading = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final ProductGrade? grade = target.grade;
    final String gradeName = target.gradeName ?? '';
    final UpgradeChance? chance = this.chance;
    final int? remaining = target.remainingQuantity;
    final double psaSize = 18.r;

    return UpgradeTile(
      image: target.image,
      name: target.name,
      amount: upgradeAmount(target.amount),
      selected: selected,
      isLoading: isLoading,
      onTap: onTap,
      overlays: [
        Positioned(
          top: 0,
          left: 0,
          right: 24.r,
          child: Row(
            children: [
              if (grade != null)
                _gradeArt(context, grade)
              else if (gradeName.isNotEmpty)
                Flexible(child: _chip(gradeName, AppColors.quantityBadgeColor)),
              if (target.isPsa10) ...[
                3.widthSpace,
                AppImage(
                  name: AppAssets.psa,
                  width: psaSize,
                  height: psaSize,
                  fit: BoxFit.contain,
                ),
              ],
            ],
          ),
        ),
        if (selected)
          Positioned(top: 2.r, right: 2.r, child: const _UpgradeCheck()),
        if (chance != null)
          Positioned(
            left: 2.r,
            bottom: 2.r,
            child: _chip(
              chance.label,
              chance.isInRange
                  ? AppColors.toastSuccessColor
                  : AppColors.quantityBadgeColor,
            ),
          ),
        if (remaining != null)
          Positioned(
            right: 2.r,
            bottom: 2.r,
            child: _chip(
              context.tr(AppStrings.upgradeRemaining, args: ['$remaining']),
              AppColors.quantityBadgeColor,
            ),
          ),
      ],
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2).r,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(100),
      ),
      child: AppText(
        text,
        fontSize: kFont10,
        fontWeight: FontWeight.w700,
        color: AppColors.whiteColor,
        maxLines: 1,
        isOverflow: true,
      ),
    );
  }
}
