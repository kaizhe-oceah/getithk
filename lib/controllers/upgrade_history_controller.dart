// Project imports:
import '../imports.dart';
import '../models/upgrade_record_model.dart';

enum UpgradeHistoryTab {
  all(AppStrings.all, null),
  success(AppStrings.upgradeStatusSuccess, 1),
  failed(AppStrings.upgradeStatusFailed, 2);

  const UpgradeHistoryTab(this.label, this.status);
  final String label;
  final int? status;
}

class UpgradeHistoryController extends ChangeNotifier {
  BuildContext context = NavigationService.context;
  bool _isDisposed = false;

  late final TabController tabController;

  /// One per tab: each tab's page has its own refresher, and while swiping
  /// two are on screen at once.
  final Map<UpgradeHistoryTab, RefreshController> refreshControllers = {
    for (final UpgradeHistoryTab tab in UpgradeHistoryTab.values)
      tab: RefreshController(),
  };

  UpgradeHistoryTab tab = UpgradeHistoryTab.all;

  bool isLoading = true;

  List<UpgradeRecordModel> records = [];

  int _page = 1;

  static const int _perPage = 20;

  /// Bumped by each load that starts over, so an older one's late answer is
  /// dropped.
  int _load = 0;

  UpgradeHistoryController({required TickerProvider vsync}) {
    tabController = TabController(
      length: UpgradeHistoryTab.values.length,
      vsync: vsync,
    )..addListener(_onTabChanged);
    onRefresh();
  }

  void _onTabChanged() {
    if (tabController.indexIsChanging) return;

    final UpgradeHistoryTab value =
        UpgradeHistoryTab.values[tabController.index];
    if (value == tab) return;

    tab = value;
    onRefresh();
  }

  Future<void> onRefresh() async {
    final RefreshController refresher = refreshControllers[tab]!;
    _load++;
    isLoading = true;
    _page = 1;
    records = [];
    update();

    await _getHistory();
    refresher.refreshCompleted();
  }

  Future<void> onLoading() => _getHistory();

  Future<void> _getHistory() async {
    final int load = _load;
    final RefreshController refresher = refreshControllers[tab]!;

    await ApiService.api.getUpgradeHistory(
      page: _page,
      perPage: _perPage,
      status: tab.status,
      onSuccess: (response) {
        final dynamic data = response.data;
        if (load != _load || data is! Map) return;

        records.addAll(UpgradeRecordModel.listFromJson(data['data']));

        final int page = int.tryParse('${data['current_page']}') ?? _page;
        if (page < (int.tryParse('${data['total_pages']}') ?? 1)) {
          _page = page + 1;
          refresher.loadComplete();
        } else {
          refresher.loadNoData();
        }
      },
      onError: (_) => refresher.loadFailed(),
    );

    if (load != _load) return;
    isLoading = false;
    update();
  }

  void onOpen(UpgradeRecordModel record) => AppNavigator.pushNamed(
    context,
    RouteName.upgradeHistoryDetailPage,
    arguments: record.orderNo,
  );

  @override
  void dispose() {
    _isDisposed = true;
    tabController.dispose();
    for (final RefreshController controller in refreshControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void update() {
    if (!_isDisposed) notifyListeners();
  }
}

class UpgradeHistoryDetailController extends ChangeNotifier {
  bool _isDisposed = false;

  final String orderNo;
  final RefreshController refreshController = RefreshController();

  bool isLoading = true;

  UpgradeRecordModel? record;

  UpgradeHistoryDetailController({required this.orderNo}) {
    onRefresh();
  }

  Future<void> onRefresh() async {
    await ApiService.api.getUpgradeHistoryDetail(
      orderNo: orderNo,
      onSuccess: (response) {
        if (response.data is! Map) return;

        record = UpgradeRecordModel.fromJson(
          Map<String, dynamic>.from(response.data),
        );
      },
    );

    isLoading = false;
    refreshController.refreshCompleted();
    update();
  }

  @override
  void dispose() {
    _isDisposed = true;
    refreshController.dispose();
    super.dispose();
  }

  void update() {
    if (!_isDisposed) notifyListeners();
  }
}
