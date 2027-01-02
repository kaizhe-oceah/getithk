// Project imports:
import '../components/default/tab_bar_widget.dart';
import '../components/sub_product/sub_product_parts.dart';
import '../components/upgrade/upgrade_parts.dart';
import '../components/upgrade/upgrade_sheets.dart';
import '../controllers/upgrade_history_controller.dart';
import '../imports.dart';
import '../models/upgrade_record_model.dart';
import '../utils/upgrade_math.dart';

BoxDecoration get _cardDecoration => BoxDecoration(
  color: AppColors.surfaceColor,
  borderRadius: BorderRadius.circular(14).r,
  border: Border.all(color: AppColors.greyLight2Color),
);

Widget _statusChip(BuildContext context, bool isSuccess) {
  final Color color = isSuccess
      ? AppColors.toastSuccessColor
      : AppColors.loginHintColor;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3).r,
    decoration: BoxDecoration(
      color: color.wOpacity(0.12),
      borderRadius: BorderRadius.circular(100),
    ),
    child: AppText(
      context.tr(
        isSuccess
            ? AppStrings.upgradeStatusSuccess
            : AppStrings.upgradeStatusFailed,
      ),
      fontSize: kFont11,
      fontWeight: FontWeight.w600,
      color: color,
    ),
  );
}

Widget _cardImage(String? image, {double width = 44}) {
  return SizedBox(
    width: width.r,
    child: AspectRatio(
      aspectRatio: SubProductTile.imageAspectRatio,
      child: AppImage(
        name: image,
        fit: BoxFit.contain,
        borderRadius: BorderRadius.circular(4).r,
      ),
    ),
  );
}

String _percent(String value) =>
    '${formatUpgradePercent(upgradeAmount(value))}%';

class UpgradeHistoryPage extends StatefulWidget {
  const UpgradeHistoryPage({super.key});

  @override
  State<UpgradeHistoryPage> createState() => _UpgradeHistoryPageState();
}

class _UpgradeHistoryPageState extends State<UpgradeHistoryPage>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UpgradeHistoryController(vsync: this),
      child: AppScaffold.basic(
        backgroundColor: AppColors.backgroundColor,
        forceOverlayStyle: AppColors.pageOverlayStyle,
        headerWidgets: [
          AppBarWidget(
            text: context.tr(AppStrings.upgradeHistory),
            backgroundColor: AppColors.backgroundColor,
            leading: const AppBarBackButton(),
            bottomWidget: Consumer<UpgradeHistoryController>(
              builder: (context, controller, _) => TabBarWidget(
                tabController: controller.tabController,
                labels: [
                  for (final UpgradeHistoryTab tab in UpgradeHistoryTab.values)
                    context.tr(tab.label),
                ],
                tabAlignment: TabAlignment.start,
              ),
            ),
          ),
        ],
        child: Consumer<UpgradeHistoryController>(
          builder: (context, controller, _) => TabBarView(
            controller: controller.tabController,
            children: [
              for (final UpgradeHistoryTab tab in UpgradeHistoryTab.values)
                _page(context, controller, tab),
            ],
          ),
        ),
      ),
    );
  }

  Widget _page(
    BuildContext context,
    UpgradeHistoryController controller,
    UpgradeHistoryTab tab,
  ) {
    final bool isCurrent = tab == controller.tab;
    final bool placeholder =
        !isCurrent || (controller.isLoading && controller.records.isEmpty);
    final EdgeInsets padding = const EdgeInsets.fromLTRB(
      kHorizontalPadding,
      12,
      kHorizontalPadding,
      kHorizontalPadding,
    ).r;
    final List<UpgradeRecordModel> records = placeholder
        ? List.generate(6, (_) => UpgradeRecordModel.placeholder())
        : controller.records;

    return SmartRefresherWrapper(
      controller: controller.refreshControllers[tab]!,
      onRefresh: controller.onRefresh,
      enablePullUp: !placeholder && records.isNotEmpty,
      onLoading: controller.onLoading,
      child: records.isEmpty
          ? CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: padding,
                  sliver: const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: NoDataWidget()),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: padding,
              itemCount: records.length,
              separatorBuilder: (_, _) => 10.heightSpace,
              itemBuilder: (context, index) => AppSkeletonizer(
                enabled: placeholder,
                child: _recordCard(context, controller, records[index]),
              ),
            ),
    );
  }

  Widget _recordCard(
    BuildContext context,
    UpgradeHistoryController controller,
    UpgradeRecordModel record,
  ) {
    return InkWellWrapper(
      onTap: () => controller.onOpen(record),
      child: Container(
        padding: const EdgeInsets.all(12).r,
        decoration: _cardDecoration,
        child: Row(
          children: [
            _cardImage(record.target?.image),
            12.widthSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    record.target?.name ?? record.orderNo,
                    fontSize: kFont13,
                    fontWeight: FontWeight.w600,
                    maxLines: 1,
                    isOverflow: true,
                  ),
                  4.heightSpace,
                  Row(
                    children: [
                      UpgradeAmount(amount: upgradeAmount(record.inputAmount)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4).r,
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 12.r,
                          color: AppColors.loginHintColor,
                        ),
                      ),
                      Flexible(
                        child: UpgradeAmount(
                          amount: upgradeAmount(record.target?.amount),
                        ),
                      ),
                    ],
                  ),
                  4.heightSpace,
                  AppText(
                    formatOrderDate(context, record.createdAt),
                    fontSize: kFont11,
                    color: AppColors.loginHintColor,
                  ),
                ],
              ),
            ),
            10.widthSpace,
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _statusChip(context, record.isSuccess),
                6.heightSpace,
                AppText(
                  _percent(record.successPercentage),
                  fontSize: kFont14,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One upgrade: its result, the cards used, and the seeds to check it with.
class UpgradeHistoryDetailPage extends StatelessWidget {
  final String orderNo;

  const UpgradeHistoryDetailPage({required this.orderNo, super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UpgradeHistoryDetailController(orderNo: orderNo),
      child: AppScaffold.basic(
        backgroundColor: AppColors.backgroundColor,
        forceOverlayStyle: AppColors.pageOverlayStyle,
        headerWidgets: [
          AppBarWidget(
            text: context.tr(AppStrings.upgradeDetailTitle),
            backgroundColor: AppColors.backgroundColor,
            leading: const AppBarBackButton(),
          ),
        ],
        child: Consumer<UpgradeHistoryDetailController>(
          builder: (context, controller, _) => SmartRefresherWrapper(
            controller: controller.refreshController,
            onRefresh: controller.onRefresh,
            child: _content(context, controller),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    UpgradeHistoryDetailController controller,
  ) {
    final UpgradeRecordModel? record = controller.record;
    if (record == null) {
      return Center(
        child: controller.isLoading
            ? const CircularProgressIndicatorWidget(size: 36, showText: false)
            : const NoDataWidget(),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        kHorizontalPadding.r,
        12.r,
        kHorizontalPadding.r,
        20.r + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _summary(context, record),
        if (record.inputs.isNotEmpty) ...[
          12.heightSpace,
          _inputs(context, record),
        ],
        12.heightSpace,
        _fairness(context, record),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(14).r,
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(title, fontSize: kFont14, fontWeight: FontWeight.w700),
          12.heightSpace,
          ...children,
        ],
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8).r,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(label, fontSize: kFont12, color: AppColors.loginHintColor),
          12.widthSpace,
          Expanded(
            child: AppText(
              value,
              fontSize: kFont12,
              fontWeight: FontWeight.w600,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(BuildContext context, UpgradeRecordModel record) {
    return Container(
      padding: const EdgeInsets.all(14).r,
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _cardImage(record.target?.image, width: 60),
              12.widthSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _statusChip(context, record.isSuccess),
                    6.heightSpace,
                    AppText(
                      record.target?.name ?? '',
                      fontSize: kFont14,
                      fontWeight: FontWeight.w700,
                      maxLines: 2,
                      isOverflow: true,
                    ),
                    4.heightSpace,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: UpgradeAmount(
                        amount: upgradeAmount(record.target?.amount),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          14.heightSpace,
          _line(
            context.tr(AppStrings.upgradeSuccessRate),
            _percent(record.successPercentage),
          ),
          _line(
            context.tr(AppStrings.upgradeInputValue),
            '${NumberFormat('#,##0.##').format(upgradeAmount(record.inputAmount))} pt'
            ' · ${context.tr(AppStrings.upgradeCardsCount, args: ['${record.inputNum}'])}',
          ),
          _line(
            context.tr(AppStrings.upgradeTime),
            formatOrderDate(context, record.createdAt),
          ),
          UpgradeCopyField(
            label: context.tr(AppStrings.orderNo),
            value: record.orderNo,
          ),
        ],
      ),
    );
  }

  Widget _inputs(BuildContext context, UpgradeRecordModel record) {
    return _section(context.tr(AppStrings.upgradeCardsUsed), [
      for (final (int index, UpgradeCardModel card) in record.inputs.indexed)
        Padding(
          padding: EdgeInsets.only(top: index == 0 ? 0 : 10.r),
          child: Row(
            children: [
              _cardImage(card.image, width: 34),
              10.widthSpace,
              Expanded(
                child: AppText(
                  card.name ?? '',
                  fontSize: kFont12,
                  fontWeight: FontWeight.w600,
                  maxLines: 2,
                  isOverflow: true,
                ),
              ),
              10.widthSpace,
              UpgradeAmount(amount: upgradeAmount(card.amount)),
            ],
          ),
        ),
    ]);
  }

  Widget _fairness(BuildContext context, UpgradeRecordModel record) {
    final String serverSeed = record.serverSeed ?? '';
    final String hash = record.serverSeedHash ?? '';
    final int? roll = record.roll;
    final int? threshold = record.threshold;

    // once the seed is out: it's the one promised, it gives this roll, and
    // the roll gives this result
    final bool? isVerified =
        serverSeed.isEmpty || roll == null || threshold == null
        ? null
        : upgradeSeedMatches(serverSeed, hash) &&
              upgradeRoll(serverSeed, record.clientSeed, record.nonce) ==
                  roll &&
              (roll < threshold) == record.isSuccess;

    return _section(context.tr(AppStrings.upgradeFairness), [
      if (isVerified != null) ...[
        Row(
          children: [
            Icon(
              isVerified ? Icons.verified_rounded : Icons.error_outline_rounded,
              size: 18.r,
              color: isVerified
                  ? AppColors.toastSuccessColor
                  : AppColors.toastErrorColor,
            ),
            6.widthSpace,
            Expanded(
              child: AppText(
                context.tr(
                  isVerified
                      ? AppStrings.upgradeVerified
                      : AppStrings.upgradeNotVerified,
                ),
                fontSize: kFont12,
                fontWeight: FontWeight.w600,
                color: isVerified
                    ? AppColors.toastSuccessColor
                    : AppColors.toastErrorColor,
              ),
            ),
          ],
        ),
        12.heightSpace,
      ],
      if (roll != null) _line(context.tr(AppStrings.upgradeRoll), '$roll'),
      if (threshold != null)
        _line(context.tr(AppStrings.upgradeThreshold), '$threshold'),
      _line(context.tr(AppStrings.upgradeNonce), '${record.nonce}'),
      _line(context.tr(AppStrings.upgradeClientSeed), record.clientSeed),
      if (hash.isNotEmpty) ...[
        4.heightSpace,
        UpgradeCopyField(
          label: context.tr(AppStrings.upgradeServerSeedHash),
          value: hash,
        ),
      ],
      10.heightSpace,
      if (serverSeed.isNotEmpty)
        UpgradeCopyField(
          label: context.tr(AppStrings.upgradeServerSeed),
          value: serverSeed,
        )
      else
        _line(
          context.tr(AppStrings.upgradeServerSeed),
          context.tr(AppStrings.upgradeSeedHidden),
        ),
    ]);
  }
}
