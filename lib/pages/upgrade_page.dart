// Package imports:
import 'package:flutter_sticky_header/flutter_sticky_header.dart';

// Project imports:
import '../components/default/app_bar_action_button.dart';
import '../components/default/app_search_field.dart';
import '../components/default/bottom_nav_bar_widget.dart';
import '../components/default/filter_button.dart';
import '../components/upgrade/upgrade_parts.dart';
import '../controllers/upgrade_controller.dart';
import '../imports.dart';
import '../models/backpack_model.dart';
import '../models/upgrade_target_model.dart';
import '../utils/upgrade_math.dart';
import 'login_page.dart';

/// 卡牌升級: cards from the backpack for a chance at a target card.
class UpgradePage extends StatelessWidget {
  const UpgradePage({super.key});

  static const int _columns = 3;
  static double get _spacing => 8.r;

  @override
  Widget build(BuildContext context) {
    if (context.watch<AppController>().user == null) {
      return const LoginPage(isTab: true);
    }

    return ChangeNotifierProvider(
      create: (_) => UpgradeController(),
      child: AppScaffold.basic(
        backgroundColor: AppColors.backgroundColor,
        forceOverlayStyle: AppColors.pageOverlayStyle,
        headerWidgets: [
          AppBarWidget(
            centerTitle: false,
            backgroundColor: AppColors.backgroundColor,
            text: context.tr(AppStrings.upgradeTitle),
            actions: [
              Consumer<UpgradeController>(
                builder: (context, controller, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _action(Icons.history_rounded, controller.onOpenHistory),
                    _action(
                      Icons.verified_user_outlined,
                      controller.onOpenFairness,
                    ),
                    _action(Icons.help_outline_rounded, controller.onOpenHelp),
                    6.widthSpace,
                  ],
                ),
              ),
            ],
          ),
        ],
        child: Consumer<UpgradeController>(
          builder: (context, controller, _) => _content(context, controller),
        ),
      ),
    );
  }

  Widget _action(IconData icon, VoidCallback onTap) {
    return AppBarActionButton(
      size: 40.r,
      onTap: onTap,
      child: Icon(icon, size: 22.r),
    );
  }

  Widget _content(BuildContext context, UpgradeController controller) {
    return Column(
      children: [
        Expanded(
          child: SmartRefresherWrapper(
            controller: controller.refreshController,
            onRefresh: controller.onRefresh,
            enablePullUp: controller.canLoadMore,
            onLoading: controller.onLoading,
            showNoDataText: false,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: UpgradeStage(controller: controller)),
                SliverStickyHeader(
                  header: _listHeader(context, controller),
                  sliver: SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      kHorizontalPadding.r,
                      4.r,
                      kHorizontalPadding.r,
                      8.r,
                    ),
                    sliver: controller.tab == UpgradeTab.backpack
                        ? _stocks(context, controller)
                        : _targets(context, controller),
                  ),
                ),
              ],
            ),
          ),
        ),
        _bottomBar(context, controller),
      ],
    );
  }

  /// Stays at the top while its list scrolls: the two tabs, then the
  /// current one's search, filter and sort.
  Widget _listHeader(BuildContext context, UpgradeController controller) {
    final UpgradeTab tab = controller.tab;
    final bool isBackpack = tab == UpgradeTab.backpack;

    return Container(
      color: AppColors.backgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 8).r,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: kHorizontalPadding.r),
            child: Column(
              children: [
                UpgradeTabs(
                  selected: tab,
                  counts: {
                    UpgradeTab.backpack: controller.stockTotal,
                    UpgradeTab.targets: controller.targetTotal,
                  },
                  onSelect: controller.onSelectTab,
                ),
                8.heightSpace,
                Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        key: ValueKey(tab),
                        controller: controller.searchControllers[tab]!,
                        hintText: context.tr(AppStrings.upgradeSearchCards),
                      ),
                    ),
                    if (isBackpack) ...[
                      8.widthSpace,
                      FilterButton(
                        count: controller.stockCategory == null ? 0 : 1,
                        onTap: () => BottomSheetHelper.categoryFilter(
                          selected: controller.stockCategory,
                          onConfirm: controller.onFilterStockCategory,
                        ),
                      ),
                    ],
                    8.widthSpace,
                    _sortButton(context, controller),
                  ],
                ),
              ],
            ),
          ),
          if (!isBackpack && controller.targetCategories.isNotEmpty) ...[
            8.heightSpace,
            _targetCategories(context, controller),
          ],
        ],
      ),
    );
  }

  Widget _sortButton(BuildContext context, UpgradeController controller) {
    return InkWellWrapper(
      onTap: controller.onSort,
      child: Container(
        padding: FilterButton.padding,
        decoration: BoxDecoration(
          color: FilterButton.backgroundColor(context),
          borderRadius: BorderRadius.circular(FilterButton.radius).r,
          border: Border.all(color: AppColors.transparentColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_vert_rounded, size: 15.r),
            4.widthSpace,
            AppText(
              context.tr(AppStrings.upgradeSort),
              fontSize: kFont12,
              fontWeight: FilterButton.fontWeight,
            ),
          ],
        ),
      ),
    );
  }

  Widget _targetCategories(BuildContext context, UpgradeController controller) {
    return SizedBox(
      height: 30.r,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: kHorizontalPadding.r),
        children: [
          _categoryChip(
            context,
            label: context.tr(AppStrings.all),
            isOn: controller.targetCategoryId == null,
            onTap: () => controller.onSelectTargetCategory(null),
          ),
          for (final category in controller.targetCategories)
            _categoryChip(
              context,
              label: '${category.name ?? ''} ${category.total}',
              isOn: controller.targetCategoryId == category.id,
              onTap: () => controller.onSelectTargetCategory(category.id),
            ),
        ],
      ),
    );
  }

  Widget _categoryChip(
    BuildContext context, {
    required String label,
    required bool isOn,
    required VoidCallback onTap,
  }) {
    final Color primary = context.color.primary;

    return Padding(
      padding: EdgeInsets.only(right: 8.r),
      child: InkWellWrapper(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12).r,
          decoration: BoxDecoration(
            color: isOn ? primary.wOpacity(0.1) : AppColors.surfaceColor,
            border: Border.all(
              color: isOn ? primary : AppColors.greyLight2Color,
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(100),
          ),
          child: AppText(
            label,
            fontSize: kFont12,
            fontWeight: FontWeight.w500,
            color: isOn ? primary : AppColors.loginHintColor,
          ),
        ),
      ),
    );
  }

  Widget _stocks(BuildContext context, UpgradeController controller) {
    final bool isLoading = controller.isLoadingStocks;
    if (!isLoading && controller.stocks.isEmpty) {
      return _empty(context, AppStrings.upgradeNoCards);
    }

    final List<BackpackModel> stocks = isLoading
        ? List.generate(6, (_) => BackpackModel.placeholder())
        : controller.stocks;

    return _grid([
      for (final BackpackModel stock in stocks)
        UpgradeStockTile(
          stock: stock,
          count: isLoading ? 0 : controller.countOf(stock),
          dimmed: !isLoading && controller.isSameAsTarget(stock),
          isLoading: isLoading,
          onTap: () => controller.onTapStock(stock),
          onChangeCount: (by) => controller.onChangeCount(stock, by),
        ),
    ]);
  }

  Widget _targets(BuildContext context, UpgradeController controller) {
    final bool isLoading = controller.isLoadingTargets;
    if (!isLoading && controller.targets.isEmpty) {
      return _empty(context, AppStrings.upgradeNoTargets);
    }

    final List<UpgradeTargetModel> targets = isLoading
        ? List.generate(6, (_) => UpgradeTargetModel.placeholder())
        : controller.targets;

    return _grid([
      for (final UpgradeTargetModel target in targets)
        UpgradeTargetTile(
          target: target,
          selected: !isLoading && controller.isTarget(target),
          chance: isLoading ? null : controller.chanceFor(target),
          isLoading: isLoading,
          onTap: () => controller.onTapTarget(target),
        ),
    ]);
  }

  Widget _grid(List<Widget> tiles) {
    return SliverList.builder(
      itemCount: (tiles.length / _columns).ceil(),
      itemBuilder: (context, row) => Padding(
        padding: EdgeInsets.only(bottom: _spacing),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int column = 0; column < _columns; column++) ...[
              if (column > 0) SizedBox(width: _spacing),
              Expanded(
                child:
                    tiles.elementAtOrNull(row * _columns + column) ??
                    const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, String text) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 56).r,
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 40.r,
              color: AppColors.loginHintColor,
            ),
            10.heightSpace,
            AppText(
              context.tr(text),
              fontSize: kFont13,
              color: AppColors.loginHintColor,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// What the line above the button says about the step, and whether it's
  /// something in the way.
  (String, bool) _hint(BuildContext context, UpgradeController controller) {
    final config = controller.config;
    String percent(String? value) => formatUpgradePercent(upgradeAmount(value));

    return switch (controller.step) {
      UpgradeStep.loading => (context.tr(AppStrings.loading), false),
      UpgradeStep.reload => (
        context.tr(
          controller.isUnconfirmed
              ? AppStrings.upgradeHintUnconfirmed
              : AppStrings.loadFailTryAgain,
        ),
        true,
      ),
      UpgradeStep.disabled => (
        context.tr(AppStrings.upgradeHintDisabled),
        true,
      ),
      UpgradeStep.pickCards => (
        context.tr(AppStrings.upgradeHintPickCards),
        false,
      ),
      UpgradeStep.pickTarget => (
        context.tr(AppStrings.upgradeHintPickTarget),
        false,
      ),
      UpgradeStep.tooMany => (
        context.tr(
          AppStrings.upgradeMaxCards,
          args: ['${config?.maxInputNum ?? 1}'],
        ),
        true,
      ),
      UpgradeStep.tooLow => (
        context.tr(
          AppStrings.upgradeHintTooLow,
          args: [percent(config?.minSuccessPercentage)],
        ),
        true,
      ),
      UpgradeStep.tooHigh => (
        context.tr(
          AppStrings.upgradeHintTooHigh,
          args: [percent(config?.maxSuccessPercentage)],
        ),
        true,
      ),
      UpgradeStep.ready => (context.tr(AppStrings.upgradeHintReady), false),
    };
  }

  String _buttonText(BuildContext context, UpgradeController controller) {
    final String upgrade = context.tr(AppStrings.upgradeButton);

    return switch (controller.step) {
      UpgradeStep.reload => context.tr(AppStrings.refresh),
      UpgradeStep.pickCards when controller.canContinue => context.tr(
        AppStrings.upgradeNextSelectCards,
      ),
      UpgradeStep.pickTarget when controller.canContinue => context.tr(
        AppStrings.upgradeNextSelectTarget,
      ),
      UpgradeStep.ready => '$upgrade · ${controller.chance?.text ?? ''}',
      _ => upgrade,
    };
  }

  Widget _bottomBar(BuildContext context, UpgradeController controller) {
    final (String hint, bool isWarning) = _hint(context, controller);

    return Container(
      padding: EdgeInsets.fromLTRB(
        kHorizontalPadding.r,
        10.r,
        kHorizontalPadding.r,
        BottomNavigationWidget.contentBottomInset(context),
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: AppColors.blackColor.wOpacity(0.08),
            blurRadius: 8.r,
            offset: Offset(0, -2.r),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            hint,
            fontSize: kFont12,
            color: isWarning
                ? AppColors.toastWarningColor
                : AppColors.loginHintColor,
            textAlign: TextAlign.center,
            maxLines: 2,
            isOverflow: true,
          ),
          8.heightSpace,
          AppButtonWidget(
            text: _buttonText(context, controller),
            radius: 12,
            fontWeight: FontWeight.w700,
            textColor: AppColors.whiteColor,
            padding: const EdgeInsets.symmetric(vertical: 13).r,
            onTap: controller.canContinue ? controller.onContinue : null,
          ),
        ],
      ),
    );
  }
}
