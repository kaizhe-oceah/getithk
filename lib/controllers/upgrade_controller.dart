// Project imports:
import '../components/upgrade/upgrade_result_dialog.dart';
import '../components/upgrade/upgrade_sheets.dart';
import '../imports.dart';
import '../models/backpack_model.dart';
import '../models/category_model.dart';
import '../models/upgrade_config_model.dart';
import '../models/upgrade_record_model.dart';
import '../models/upgrade_target_model.dart';
import '../utils/upgrade_math.dart';

enum UpgradeTab {
  backpack(AppStrings.upgradeMyBackpack),
  targets(AppStrings.upgradeTargets);

  const UpgradeTab(this.label);
  final String label;
}

enum UpgradeSort {
  amountDesc('amount_desc', AppStrings.upgradeSortValueDesc),
  amountAsc('amount_asc', AppStrings.upgradeSortValueAsc),
  nameAsc('name_asc', AppStrings.upgradeSortName),
  newest('newest', AppStrings.upgradeSortNewest),
  grade('grade', AppStrings.upgradeSortGrade);

  const UpgradeSort(this.value, this.label);
  final String value;
  final String label;

  static const List<UpgradeSort> forStocks = values;
  static const List<UpgradeSort> forTargets = [amountAsc, amountDesc, nameAsc];
}

/// Where the player is on the way to an upgrade: what the button and the
/// line above it say.
enum UpgradeStep {
  loading,

  /// The settings didn't load, or an upgrade got no answer.
  reload,
  disabled,
  pickCards,
  pickTarget,
  tooMany,
  tooLow,
  tooHigh,
  ready,
}

/// A backpack row and how many of its copies to use.
class UpgradePick {
  BackpackModel stock;
  int count;

  UpgradePick(this.stock, this.count);
}

class UpgradeController extends ChangeNotifier {
  BuildContext context = NavigationService.context;
  bool _isDisposed = false;

  final RefreshController refreshController = RefreshController();
  final Map<UpgradeTab, TextEditingController> searchControllers = {
    for (final UpgradeTab tab in UpgradeTab.values)
      tab: TextEditingController(),
  };

  // a multiple of the grid's 3 columns
  static const int _perPage = 30;
  static const Duration _searchDelay = Duration(milliseconds: 400);

  UpgradeConfigModel? config;
  bool isLoadingConfig = true;

  UpgradeTab tab = UpgradeTab.backpack;

  List<BackpackModel> stocks = [];
  bool isLoadingStocks = true;
  int? stockTotal;
  UpgradeSort stockSort = UpgradeSort.amountDesc;
  CategoryModel? stockCategory;
  int _stockPage = 1;
  bool _hasMoreStocks = false;

  List<UpgradeTargetModel> targets = [];
  bool isLoadingTargets = true;
  int? targetTotal;
  List<UpgradeTargetCategoryModel> targetCategories = [];
  int? targetCategoryId;
  UpgradeSort targetSort = UpgradeSort.amountAsc;
  int _targetPage = 1;
  bool _hasMoreTargets = false;

  /// Bumped by each load that starts over, so an older one's late answer is
  /// dropped.
  int _stockLoad = 0;
  int _targetLoad = 0;

  final Map<UpgradeTab, String> _keywords = {};
  Timer? _searchTimer;

  /// The cards to use, by their row's first stock id, in the order picked.
  final Map<String, UpgradePick> picks = {};

  UpgradeTargetModel? target;

  bool isUpgrading = false;

  /// The seeds of an upgrade that got no answer: it may have gone through,
  /// which the nonce moving on tells.
  UpgradeSeedModel? _unconfirmed;

  UpgradeController() {
    for (final UpgradeTab tab in UpgradeTab.values) {
      searchControllers[tab]!.addListener(() => _onSearchChanged(tab));
    }
    _loadAll();
  }

  static String _key(BackpackModel stock) =>
      stock.stockIds.firstOrNull ?? 'sub_${stock.subProductId}';

  int countOf(BackpackModel stock) => picks[_key(stock)]?.count ?? 0;

  int get pickedCount =>
      picks.values.fold(0, (int sum, UpgradePick pick) => sum + pick.count);

  BigInt get _pickedMicro => picks.values.fold(
    BigInt.zero,
    (BigInt sum, UpgradePick pick) =>
        sum + upgradeMicro(pick.stock.amountText) * BigInt.from(pick.count),
  );

  double get pickedAmount => _pickedMicro.toDouble() / 1e6;

  bool isSameAsTarget(BackpackModel stock) =>
      stock.subProductId != null && stock.subProductId == target?.subProductId;

  bool isTarget(UpgradeTargetModel value) =>
      target != null && target!.upgradeTargetId == value.upgradeTargetId;

  /// The chance of winning [target] with the picked cards; null without
  /// either.
  UpgradeChance? chanceFor(UpgradeTargetModel? target) {
    final UpgradeConfigModel? config = this.config;
    if (config == null || target == null) return null;

    return UpgradeChance.of(
      input: _pickedMicro,
      target: upgradeMicro(target.amount),
      edge: config.edgePercentage,
      min: config.minSuccessPercentage,
      max: config.maxSuccessPercentage,
    );
  }

  UpgradeChance? get chance => chanceFor(target);

  bool get isUnconfirmed => _unconfirmed != null && !isUpgrading;

  UpgradeStep get step {
    final UpgradeConfigModel? config = this.config;
    if (isLoadingConfig) return UpgradeStep.loading;
    if (isUnconfirmed || config == null) return UpgradeStep.reload;
    if (!config.isEnabled) return UpgradeStep.disabled;
    if (picks.isEmpty) return UpgradeStep.pickCards;
    if (target == null) return UpgradeStep.pickTarget;
    if (pickedCount > config.maxInputNum) return UpgradeStep.tooMany;

    final UpgradeChance? chance = this.chance;
    if (chance == null || chance.isTooLow) return UpgradeStep.tooLow;
    if (chance.isTooHigh) return UpgradeStep.tooHigh;
    return UpgradeStep.ready;
  }

  /// Whether the button does anything now: refreshes, leads to the other
  /// list, or upgrades.
  bool get canContinue => switch (step) {
    UpgradeStep.reload || UpgradeStep.ready => !isUpgrading,
    UpgradeStep.pickCards => tab != UpgradeTab.backpack,
    UpgradeStep.pickTarget => tab != UpgradeTab.targets,
    _ => false,
  };

  bool get canLoadMore => tab == UpgradeTab.backpack
      ? _hasMoreStocks && !isLoadingStocks
      : _hasMoreTargets && !isLoadingTargets;

  Future<bool> _loadAll({bool silent = false}) async {
    final List<Object?> loaded = await Future.wait([
      _loadConfig(),
      _loadStocks(reset: true, silent: silent),
      _loadTargets(reset: true, silent: silent),
    ]);
    return loaded.first == true;
  }

  Future<bool> _loadConfig() async {
    bool isLoaded = false;
    await ApiService.api.getUpgradeConfig(
      onSuccess: (response) {
        if (response.data is! Map) return;

        config = UpgradeConfigModel.fromJson(
          Map<String, dynamic>.from(response.data),
        );
        isLoaded = true;
      },
    );

    isLoadingConfig = false;
    update();
    return isLoaded;
  }

  Future<void> _loadStocks({bool reset = false, bool silent = false}) async {
    final int load = reset ? ++_stockLoad : _stockLoad;
    final String keyword = _keywords[UpgradeTab.backpack] ?? '';
    if (reset && !silent) {
      isLoadingStocks = true;
      update();
    }

    await ApiService.api.getPlayerStockListing(
      page: reset ? 1 : _stockPage,
      perPage: _perPage,
      status: StockStatus.active,
      productCategoryId: stockCategory?.id,
      keyword: keyword.isEmpty ? null : keyword,
      sort: stockSort.value,
      onSuccess: (response) {
        final dynamic data = response.data;
        if (load != _stockLoad || data is! Map) return;

        final List<BackpackModel> listing = [
          if (data['listing'] is List)
            for (final item in data['listing'])
              if (item is Map)
                BackpackModel.fromJson(Map<String, dynamic>.from(item)),
        ];
        stocks = reset ? listing : [...stocks, ...listing];
        listing.forEach(_refreshPick);

        final int page = int.tryParse('${data['current_page']}') ?? 1;
        _hasMoreStocks = page < (int.tryParse('${data['total_pages']}') ?? 1);
        _stockPage = page + 1;
        stockTotal = int.tryParse('${data['total']}');
      },
    );

    if (load != _stockLoad || _isDisposed) return;
    isLoadingStocks = false;
    refreshController.loadComplete();
    update();
  }

  // a picked row as the backpack holds it now: it may have fewer copies
  void _refreshPick(BackpackModel stock) {
    final UpgradePick? pick = picks[_key(stock)];
    if (pick == null) return;

    pick.stock = stock;
    if (pick.count > stock.quantity) pick.count = stock.quantity;
    if (pick.count <= 0) picks.remove(_key(stock));
  }

  Future<void> _loadTargets({bool reset = false, bool silent = false}) async {
    final int load = reset ? ++_targetLoad : _targetLoad;
    final String keyword = _keywords[UpgradeTab.targets] ?? '';
    if (reset && !silent) {
      isLoadingTargets = true;
      update();
    }

    await ApiService.api.getUpgradeTargetListing(
      page: reset ? 1 : _targetPage,
      perPage: _perPage,
      keyword: keyword.isEmpty ? null : keyword,
      productCategoryId: targetCategoryId,
      sort: targetSort.value,
      onSuccess: (response) {
        final dynamic data = response.data;
        if (load != _targetLoad || data is! Map) return;

        final List<UpgradeTargetModel> listing =
            UpgradeTargetModel.listFromJson(data['data']);
        targets = reset ? listing : [...targets, ...listing];
        // its value may have changed
        target = listing.where(isTarget).firstOrNull ?? target;
        targetCategories = UpgradeTargetCategoryModel.listFromJson(
          data['categories'],
        );

        final int page = int.tryParse('${data['current_page']}') ?? 1;
        _hasMoreTargets = page < (int.tryParse('${data['total_pages']}') ?? 1);
        _targetPage = page + 1;
        targetTotal = int.tryParse('${data['total']}');
      },
    );

    if (load != _targetLoad || _isDisposed) return;
    isLoadingTargets = false;
    refreshController.loadComplete();
    update();
  }

  Future<void> onRefresh() async {
    final bool isLoaded = await _loadAll(silent: true);
    final UpgradeRecordModel? record = isLoaded
        ? await _takeUnconfirmed()
        : null;
    if (_isDisposed) return;

    refreshController.refreshCompleted();
    update();
    if (record != null) _showResult(Future.value(record), record.target?.image);
  }

  Future<void> onLoading() =>
      tab == UpgradeTab.backpack ? _loadStocks() : _loadTargets();

  void _onSearchChanged(UpgradeTab tab) {
    final String text = searchControllers[tab]!.text.trim();
    _searchTimer?.cancel();
    if (text == (_keywords[tab] ?? '')) return;

    _searchTimer = Timer(_searchDelay, () {
      _keywords[tab] = text;
      tab == UpgradeTab.backpack
          ? _loadStocks(reset: true)
          : _loadTargets(reset: true);
    });
  }

  void onSelectTab(UpgradeTab value) {
    if (value == tab) return;

    FocusManager.instance.primaryFocus?.unfocus();
    tab = value;
    update();
  }

  void onSort() {
    final bool isBackpack = tab == UpgradeTab.backpack;

    UpgradeSortSheet.show(
      options: isBackpack ? UpgradeSort.forStocks : UpgradeSort.forTargets,
      selected: isBackpack ? stockSort : targetSort,
      onSelected: (sort) {
        if (isBackpack) {
          if (sort == stockSort) return;
          stockSort = sort;
          _loadStocks(reset: true);
        } else {
          if (sort == targetSort) return;
          targetSort = sort;
          _loadTargets(reset: true);
        }
      },
    );
  }

  void onFilterStockCategory(CategoryModel? category) {
    if (category?.id == stockCategory?.id) return;

    stockCategory = category;
    _loadStocks(reset: true);
  }

  void onSelectTargetCategory(int? id) {
    if (id == targetCategoryId) return;

    targetCategoryId = id;
    _loadTargets(reset: true);
  }

  void onTapStock(BackpackModel stock) {
    if (isUpgrading) return;

    if (picks.remove(_key(stock)) == null) {
      if (!_canAdd(stock)) return;
      picks[_key(stock)] = UpgradePick(stock, 1);
    }
    HapticFeedback.selectionClick();
    update();
  }

  void onChangeCount(BackpackModel stock, int by) {
    final UpgradePick? pick = picks[_key(stock)];
    if (pick == null || isUpgrading) return;

    final int count = pick.count + by;
    if (count <= 0) {
      picks.remove(_key(stock));
    } else {
      if (by > 0 && (count > stock.quantity || !_canAdd(stock))) return;
      pick.count = count;
    }
    HapticFeedback.selectionClick();
    update();
  }

  bool _canAdd(BackpackModel stock) {
    final int? max = config?.maxInputNum;

    if (isSameAsTarget(stock)) {
      ToastHelper.warning(context.tr(AppStrings.upgradeSameCard));
      return false;
    }
    if (max != null && pickedCount >= max) {
      ToastHelper.warning(
        context.tr(AppStrings.upgradeMaxCards, args: ['$max']),
      );
      return false;
    }
    return true;
  }

  void onTapTarget(UpgradeTargetModel value) {
    if (isUpgrading) return;

    if (isTarget(value)) {
      target = null;
    } else {
      final bool isPicked = picks.values.any(
        (pick) =>
            value.subProductId != null &&
            pick.stock.subProductId == value.subProductId,
      );
      if (isPicked) {
        ToastHelper.warning(context.tr(AppStrings.upgradeSameCard));
        return;
      }
      target = value;
    }
    HapticFeedback.selectionClick();
    update();
  }

  void onClearPicks() {
    if (isUpgrading) return;

    picks.clear();
    update();
  }

  void onClearTarget() {
    if (isUpgrading) return;

    target = null;
    update();
  }

  /// The button: what it does depends on the [step].
  void onContinue() {
    if (!canContinue) return;

    switch (step) {
      case UpgradeStep.reload:
        _reload();
      case UpgradeStep.pickCards:
        onSelectTab(UpgradeTab.backpack);
      case UpgradeStep.pickTarget:
        onSelectTab(UpgradeTab.targets);
      case UpgradeStep.ready:
        _confirm();
      default:
        break;
    }
  }

  Future<void> _reload() async {
    isLoadingConfig = true;
    update();
    await onRefresh();
  }

  Future<void> _confirm() async {
    final UpgradeTargetModel? target = this.target;
    final UpgradeChance? chance = this.chance;
    if (target == null || chance == null) return;

    final bool? isConfirmed = await UpgradeConfirmSheet.show(
      picks: picks.values.toList(),
      target: target,
      chance: chance,
      amount: pickedAmount,
      count: pickedCount,
    );
    if (isConfirmed != true || _isDisposed || !canContinue) return;
    if (step != UpgradeStep.ready) return;

    isUpgrading = true;
    update();
    await _showResult(_upgrade(target), target.image);
    if (_isDisposed) return;

    isUpgrading = false;
    update();
  }

  /// Plays [result] out; the lists catch up after an upgrade.
  Future<void> _showResult(
    Future<UpgradeRecordModel?> result,
    String? image,
  ) async {
    UpgradeRecordModel? record;
    final UpgradeResultAction? action = await UpgradeResultDialog.show(
      context,
      image: image,
      result: result.then((value) => record = value),
    );
    if (_isDisposed || record == null) return;

    _loadStocks(reset: true, silent: true);
    _loadTargets(reset: true, silent: true);
    if (action == UpgradeResultAction.details) {
      AppNavigator.pushNamed(
        context,
        RouteName.upgradeHistoryDetailPage,
        arguments: record!.orderNo,
      );
    }
  }

  /// The upgrade's result; null if it was refused, or nobody can tell yet.
  Future<UpgradeRecordModel?> _upgrade(UpgradeTargetModel target) async {
    final UpgradeSeedModel? seed = config?.seed;
    UpgradeRecordModel? record;

    await ApiService.api.upgrade(
      stockIds: [
        for (final UpgradePick pick in picks.values)
          for (final String id in pick.stock.stockIds.take(pick.count))
            int.tryParse(id) ?? id,
      ],
      upgradeTargetId: target.upgradeTargetId ?? 0,
      onSuccess: (response) {
        if (response.data is! Map) return;

        record = UpgradeRecordModel.fromJson(
          Map<String, dynamic>.from(response.data),
          message: response.message,
        );
      },
      onError: (_) {},
      onDropped: () {
        if (_isDisposed) return;
        ToastHelper.error(context.tr(AppStrings.upgradeHintUnconfirmed));
      },
    );
    if (_isDisposed) return record;

    if (record != null) {
      _onUpgraded(record!);
      return record;
    }

    // anything else: start over from what the server has now
    picks.clear();
    this.target = null;
    _unconfirmed = seed;
    update();
    return await _loadAll(silent: true) ? _takeUnconfirmed() : null;
  }

  void _onUpgraded(UpgradeRecordModel record) {
    final Set<String> used = record.usedStockIds.toSet();

    picks.clear();
    for (final BackpackModel stock in stocks) {
      final int before = stock.stockIds.length;
      stock.stockIds.removeWhere(used.contains);
      stock.quantity -= before - stock.stockIds.length;
    }
    stocks.removeWhere((stock) => stock.quantity <= 0);
    if (record.nextSeed != null) config?.seed = record.nextSeed;
    update();
  }

  /// With the settings just reloaded: the upgrade that got no answer, if it
  /// went through after all (the nonce has moved on).
  Future<UpgradeRecordModel?> _takeUnconfirmed() async {
    final UpgradeSeedModel? before = _unconfirmed;
    final UpgradeSeedModel? after = config?.seed;
    _unconfirmed = null;
    if (before == null ||
        after == null ||
        after.serverSeedHash != before.serverSeedHash ||
        after.nonce <= before.nonce) {
      return null;
    }

    UpgradeRecordModel? record;
    await ApiService.api.getUpgradeHistory(
      page: 1,
      perPage: 1,
      showError: false,
      onSuccess: (response) {
        final dynamic data = response.data;
        record = UpgradeRecordModel.listFromJson(
          data is Map ? data['data'] : null,
        ).firstOrNull;
      },
    );

    return record?.nonce == before.nonce &&
            record?.clientSeed == before.clientSeed
        ? record
        : null;
  }

  void onOpenHistory() =>
      AppNavigator.pushNamed(context, RouteName.upgradeHistoryPage);

  void onOpenFairness() => UpgradeFairnessSheet.show(
    seed: config?.seed,
    onChanged: (seed) {
      config?.seed = seed;
      update();
    },
  );

  void onOpenHelp() => UpgradeHelpSheet.show(config: config);

  @override
  void dispose() {
    _isDisposed = true;
    _searchTimer?.cancel();
    refreshController.dispose();
    for (final TextEditingController controller in searchControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void update() {
    if (!_isDisposed) notifyListeners();
  }
}
