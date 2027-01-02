// Project imports:
import '../controllers/topup_controller.dart';
import '../imports.dart';
import '../models/payment_method_model.dart';
import '../models/topup_bonus_model.dart';

class TopupPage extends StatelessWidget {
  const TopupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TopupController(),
      child: AppScaffold.basic(
        backgroundColor: AppColors.backgroundColor,
        forceOverlayStyle: AppColors.pageOverlayStyle,
        headerWidgets: [
          AppBarWidget(
            text: context.tr(AppStrings.topUp),
            backgroundColor: AppColors.backgroundColor,
            leading: const AppBarBackButton(),
          ),
        ],
        child: Consumer<TopupController>(
          builder: (context, controller, _) => _content(context, controller),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, TopupController controller) {
    final bool skeleton = controller.isLoading && controller.bonuses.isEmpty;
    final List<TopupBonusModel> bonuses = skeleton
        ? List.generate(3, (_) => TopupBonusModel.placeholder())
        : controller.bonuses;

    return SmartRefresherWrapper(
      controller: controller.refreshController,
      onRefresh: controller.onRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          kHorizontalPadding.r,
          12.r,
          kHorizontalPadding.r,
          20.r + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _balanceCard(context, controller),
          14.heightSpace,
          AppSkeletonizer(
            enabled: controller.isLoading,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _paymentMethods(context, controller, skeleton: skeleton),
                kHorizontalPadding.heightSpace,
                Skeleton.keep(
                  child: AppText(
                    context.tr(AppStrings.selectTopUpAmount),
                    fontSize: kFont15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.loginTextColor,
                  ),
                ),
                10.heightSpace,
                for (final TopupBonusModel bonus in bonuses) ...[
                  _bonusCard(context, controller, bonus),
                  12.heightSpace,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(BuildContext context, TopupController controller) {
    final double points = context.watch<AppController>().points;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.color.primary,
        borderRadius: BorderRadius.circular(16).r,
      ),
      child: Stack(
        children: [
          // the circle runs off the card's right edge, clipped by it
          Positioned(
            right: -28.r,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 132.r,
                height: 132.r,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.whiteColor.wOpacity(0.16),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.only(right: 16.r),
                  child: Image.asset(
                    AppAssets.topUp,
                    width: 84.r,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18.r, 22.r, 120.r, 22.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  context.tr(AppStrings.myBalance),
                  fontSize: kFont13,
                  color: AppColors.whiteColor.wOpacity(0.9),
                ),
                6.heightSpace,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppText(
                    '${NumberFormat('#,##0.00').format(points)} PT',
                    fontSize: kFont26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.whiteColor,
                  ),
                ),
                10.heightSpace,
                _refreshButton(context, controller),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _refreshButton(BuildContext context, TopupController controller) {
    return InkWellWrapper(
      onTap: controller.isLoading
          ? null
          : controller.refreshController.requestRefresh,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4).r,
        decoration: BoxDecoration(
          color: AppColors.whiteColor.wOpacity(0.18),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Iconsax.refresh_copy, size: 14.r, color: AppColors.whiteColor),
            4.widthSpace,
            AppText(
              context.tr(AppStrings.refresh),
              fontSize: kFont12,
              fontWeight: FontWeight.w600,
              color: AppColors.whiteColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentMethods(
    BuildContext context,
    TopupController controller, {
    required bool skeleton,
  }) {
    final List<PaymentMethodModel> methods = controller.paymentMethods;

    if (methods.isEmpty) {
      return skeleton
          ? Bone(height: 56.r, borderRadius: BorderRadius.circular(12).r)
          : const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Skeleton.keep(
          child: AppText(
            context.tr(AppStrings.paymentMethod),
            fontSize: kFont15,
            fontWeight: FontWeight.w700,
            color: AppColors.loginTextColor,
          ),
        ),
        10.heightSpace,
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surfaceColor,
            borderRadius: BorderRadius.circular(12).r,
            border: Border.all(color: AppColors.greyLight2Color),
            boxShadow: _cardShadow,
          ),
          child: Column(
            children: [
              for (final (int index, PaymentMethodModel method)
                  in methods.indexed) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: kHorizontalPadding.r,
                    endIndent: kHorizontalPadding.r,
                    color: AppColors.greyLight2Color,
                  ),
                _methodRow(context, controller, method),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _methodRow(
    BuildContext context,
    TopupController controller,
    PaymentMethodModel method,
  ) {
    final bool isSelected = method == controller.paymentMethod;

    return InkWellWrapper(
      onTap: () => controller.onSelectPaymentMethod(method),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: kHorizontalPadding,
          vertical: 12,
        ).r,
        child: Row(
          children: [
            AppImage(
              // Apple's rules: only its own artwork of the mark, unaltered
              name: method.isApplePay ? AppAssets.applePayMark : method.icon,
              width: 44.r,
              height: 28.r,
              fit: BoxFit.contain,
            ),
            12.widthSpace,
            Expanded(
              child: AppText(
                method.name ?? '',
                fontSize: kFont14,
                fontWeight: FontWeight.w500,
                color: AppColors.loginTextColor,
                isOverflow: true,
              ),
            ),
            12.widthSpace,
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 22.r,
              color: isSelected
                  ? context.color.primary
                  : AppColors.textLightColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bonusCard(
    BuildContext context,
    TopupController controller,
    TopupBonusModel bonus,
  ) {
    final Color primary = context.color.primary;
    final double coinSize = 55.r;
    final String currency =
        context.read<AppController>().user?.currencyCode ?? 'HKD';

    return Container(
      padding: const EdgeInsets.all(14).r,
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(12).r,
        border: Border.all(color: AppColors.greyLight2Color),
        boxShadow: _cardShadow,
      ),
      child: Row(
        children: [
          AppImage(
            name: bonus.image ?? AppAssets.coins,
            width: coinSize,
            height: coinSize,
            fit: BoxFit.contain,
          ),
          kHorizontalPadding.widthSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  '${_pts(bonus.creditedAmount)} pt',
                  fontSize: kFont16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.loginTextColor,
                ),
                4.heightSpace,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ).r,
                  decoration: BoxDecoration(
                    color: primary.wOpacity(0.08),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: AppText(
                    context.tr(
                      AppStrings.bonusRate,
                      args: [NumberFormat('#,##0.##').format(bonus.rate)],
                    ),
                    fontSize: kFont10,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
                6.heightSpace,
                AppText(
                  '$currency ${NumberFormat('#,##0.##').format(bonus.amount)}',
                  fontSize: kFont12,
                  color: AppColors.textLightColor,
                ),
                2.heightSpace,
                AppText(
                  context.tr(
                    AppStrings.extraReward,
                    args: [_pts(bonus.bonusAmount)],
                  ),
                  fontSize: kFont12,
                  color: AppColors.textLightColor,
                ),
              ],
            ),
          ),
          10.widthSpace,
          AppButtonWidget(
            text: context.tr(AppStrings.topUpNow),
            isMinWidth: true,
            radius: 8,
            textSize: kFont12,
            textColor: AppColors.whiteColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8).r,
            onTap: () => controller.onTopUp(bonus),
          ),
        ],
      ),
    );
  }

  String _pts(double value) => NumberFormat('#,##0.00').format(value);

  List<BoxShadow> get _cardShadow => [
    BoxShadow(
      color: AppColors.blackColor.wOpacity(0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
}
