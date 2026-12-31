// Project imports:
import '../imports.dart';
import '../models/page_banner_model.dart';

class ActivityController extends ChangeNotifier {
  BuildContext context = NavigationService.context;
  bool _isDisposed = false;

  final RefreshController refreshController = RefreshController();

  bool isLoading = true;

  List<PageBannerModel> banners = [];

  ActivityController() {
    _load();
  }

  Future<void> _load() async {
    isLoading = true;
    update();

    await ApiService.api.getPageBanners(
      onSuccess: (response) {
        banners = PageBannerModel.listFromJson(response.data)
            .where((element) => element.image != null && element.showOnEvent)
            .toList();
      },
    );

    isLoading = false;
    update();
  }

  Future<void> onRefresh() async {
    await Future.wait([
      _load(),
      context.read<AppController>().getWalletBalance(),
    ]);
    refreshController.refreshCompleted();
  }

  void onTapBanner(PageBannerModel banner) {
    final String? route = banner.route;
    if (route == null) {
      ToastHelper.showToast(context.tr(AppStrings.comingSoon));
      return;
    }
    AppNavigator.pushNamed(context, route);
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
