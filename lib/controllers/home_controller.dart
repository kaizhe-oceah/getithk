// Dart imports:
import 'dart:math' as math;

// Project imports:
import '../imports.dart';
import '../models/banner_model.dart';
import '../models/category_model.dart';
import '../models/main_product_model.dart';
import '../models/page_banner_model.dart';
import '../models/product_tag_model.dart';
import '../services/draw_video_service.dart';
import '../services/socket_service.dart';
import '../utils/draw_helper.dart';

class HomeController extends ChangeNotifier {
  bool _isDisposed = false;

  final RefreshController refreshController = RefreshController();

  bool isLoading = true;

  List<BannerModel> banners = [];
  List<PageBannerModel> pageBanners = [];
  List<CategoryModel> categories = [];

  /// Behind the products, already loaded; null shows the plain colour.
  ImageProvider? productsBackground;
  String? _productsBackgroundUrl;

  final ValueNotifier<int> bannerIndex = ValueNotifier(0);

  int categoryIndex = 0;

  final ScrollController categoryScrollController = ScrollController();

  final ValueNotifier<ProductSort> sort = ValueNotifier(
    ProductSort.recommended,
  );

  List<ProductTagModel> filterTags = [];

  List<int> get tagIds => [
    for (final ProductTagModel tag in filterTags) tag.id!,
  ];

  List<MainProductModel> products = [];

  bool isLoadingProducts = false;

  /// Bumped by each products load that starts over (another category, sort,
  /// filter, a refresh), so an older one's late response is dropped.
  int _productsLoad = 0;

  int page = 1;

  bool hasMoreProducts = false;

  final Map<int, List<MainProductModel>> _cachedProducts = {};

  static const int _perPage = 10;

  static const int _drawAmountType = 1;

  late final Future<void> ready;

  late final StreamSubscription<Map<String, dynamic>> _liveUpdates;
  late final StreamSubscription<int> _draws;

  /// live.{id}.product-remaining, for each product of the category on show.
  final Map<int, StreamSubscription<Map<String, dynamic>>> _remainingUpdates =
      {};

  /// The products being fetched again, back in stock.
  final Set<int> _refetching = {};

  /// Till the next product on show or cached ends.
  Timer? _endTimer;

  HomeController() {
    sort.addListener(onSortChanged);
    _liveUpdates = SocketService.mainProductUpdates.listen(_onLiveUpdate);
    _draws = DrawHelper.drawn.listen(_refetchProduct);
    ready = setInit();
  }

  /// main-product.update: {"products": [the changed ones, in full]}; their
  /// cards, on show or cached for a swipe, catch up.
  void _onLiveUpdate(Map<String, dynamic> data) {
    final dynamic list = data['products'];
    final Map<int, Map<String, dynamic>> updates = {
      if (list is List)
        for (final dynamic item in list)
          if (item is Map && int.tryParse('${item['id']}') != null)
            int.parse('${item['id']}'): Map<String, dynamic>.from(item),
    };

    // a product not on show (ended, or never fetched) may be back, and the
    // update needn't say all that brings it back: its category is fetched
    // again, and the API says
    final Set<int?> refetch = {if (updates.isEmpty) null};
    final Set<int?> listed = {};
    for (final MainProductModel product in _allProducts) {
      final Map<String, dynamic>? live = updates[product.id];
      if (live == null) continue;
      product.applyLiveUpdate(live);
      listed.add(product.id);
      if (product.hasEnded) refetch.add(product.categoryId);
    }
    if (listed.isNotEmpty) update();

    for (final MapEntry<int, Map<String, dynamic>> entry in updates.entries) {
      if (listed.contains(entry.key)) continue;
      refetch.add(int.tryParse('${entry.value['category_id']}'));
    }
    for (final int? categoryId in refetch) {
      _refetchCategory(categoryId);
    }
  }

  /// [categoryId]'s products fetched again: the one on show (or, unknown,
  /// whichever is) in place; one cached for a swipe, in the background.
  void _refetchCategory(int? categoryId) {
    if (categoryId == null || categoryId == selectedCategoryId) {
      _reloadProducts();
    } else if (_cachedProducts.containsKey(categoryId)) {
      prefetchCategory(
        categories.indexWhere((category) => category.id == categoryId),
        again: true,
      );
    }
  }

  /// The category on show from its first page again, its cards staying till
  /// the new ones are in; left to a load already under way.
  Future<void> _reloadProducts() async {
    if (isLoading || isLoadingProducts) return;

    final int load = ++_productsLoad;
    page = 1;
    await getProductListing();
    if (load == _productsLoad) update();
  }

  /// product-remaining.update for [id]'s channel; many channels share the
  /// event, so one without [id] in it isn't applied.
  void _onRemainingUpdate(int id, Map<String, dynamic> data) {
    if ('${data['main_product_id']}' != '$id') return;

    bool changed = false;
    bool restocked = false;
    for (final MainProductModel product in _allProducts) {
      if (product.id != id) continue;
      if (product.applyRemainingUpdate(data)) restocked = true;
      changed = true;
    }
    if (changed) update();
    if (restocked) _refetchProduct(id);
  }

  /// Drawn, or back in stock: [id] fetched again for the player's own values,
  /// which the public update can't carry.
  Future<void> _refetchProduct(int id) async {
    if (!_allProducts.any((product) => product.id == id)) return;
    if (!_refetching.add(id)) return;

    await ApiService.api.getSubProductListing(
      mainProductId: id,
      onSuccess: (response) {
        final dynamic data = response.data;
        final dynamic json = data is Map ? data['main_product'] : null;
        if (json is! Map) return;

        final Map<String, dynamic> fetched = Map<String, dynamic>.from(json);
        for (final MainProductModel product in _allProducts) {
          if (product.id == id) product.applyFetched(fetched);
        }
      },
    );

    _refetching.remove(id);
    update();
  }

  /// [product]'s draws just opened: fetched again, for whether this
  /// player can draw it now.
  void onProductStarted(MainProductModel product) {
    final int? id = product.id;
    if (id != null) _refetchProduct(id);
  }

  /// Wakes up when the next product ends, to hide it.
  void _scheduleEnd() {
    Duration? next;
    for (final MainProductModel product in _allProducts) {
      final Duration? left = product.timeToEnd;
      if (left != null && (next == null || left < next)) next = left;
    }
    _endTimer?.cancel();
    _endTimer = next == null ? null : Timer(next, update);
  }

  /// On the channels of the products on show, and off the rest.
  void _syncRemainingUpdates() {
    final Set<int> ids = {
      for (final MainProductModel product in products) ?product.id,
    };

    _remainingUpdates.removeWhere((id, subscription) {
      if (ids.contains(id)) return false;
      subscription.cancel();
      return true;
    });
    for (final int id in ids) {
      _remainingUpdates[id] ??= SocketService.productRemainingUpdates(
        id,
      ).listen((data) => _onRemainingUpdate(id, data));
    }
  }

  Iterable<MainProductModel> get _allProducts => [
    ...products,
    for (final List<MainProductModel> cached in _cachedProducts.values)
      ...cached,
  ];

  static HomeController? _preloaded;

  static Future<void> preload() => (_preloaded = HomeController()).ready;

  static HomeController? takePreloaded() {
    final HomeController? controller = _preloaded;
    _preloaded = null;
    return controller;
  }

  int? get selectedCategoryId => _categoryIdAt(categoryIndex);

  int? _categoryIdAt(int index) =>
      index >= 0 && index < categories.length ? categories[index].id : null;

  /// The products to show: ended ones stay in [products], hidden, still on
  /// their channels, so an update that sets them going again brings them
  /// back.
  List<MainProductModel> get shownProducts => _shown(products);

  List<MainProductModel>? cachedProducts(int index) {
    final List<MainProductModel>? cached =
        _cachedProducts[_categoryIdAt(index)];
    return cached == null ? null : _shown(cached);
  }

  static List<MainProductModel> _shown(List<MainProductModel> products) => [
    for (final MainProductModel product in products)
      if (!product.hasEnded) product,
  ];

  /// Whether the category on show was fetched before: while it's fetched
  /// again, what it had (cards, or none) shows, not the skeleton.
  bool get hasCachedProducts => _cachedProducts.containsKey(selectedCategoryId);

  Future<void> setInit() async {
    await onRefresh();
    DrawVideoService.preload();
  }

  Future<void> onRefresh() async {
    isLoading = true;
    page = 1;
    products = [];
    _cachedProducts.clear();
    final int load = ++_productsLoad;

    // a big image: the page doesn't wait for it
    getProductsBackground().ignore();

    await Future.wait([
      getBanners(),
      getPageBanners(),
      // the products need only the categories, not the rest
      getCategories().then((_) => getProductListing()),
      NavigationService.context.read<AppController>().getWalletBalance(),
    ]);

    refreshController.refreshCompleted();
    isLoading = false;
    if (load == _productsLoad) isLoadingProducts = false;
    update();
  }

  Future<void> onLoading() async {
    await getProductListing();
    update();
  }

  Future<void> getBanners() async {
    await ApiService.api.getBanners(
      onSuccess: (response) {
        banners = List.from(response.data)
            .map((element) => BannerModel.fromJson(element))
            .where((element) => element.image != null)
            .toList();
        bannerIndex.value = 0;
      },
    );
  }

  Future<void> getPageBanners() async {
    await ApiService.api.getPageBanners(
      onSuccess: (response) {
        pageBanners = List.from(response.data)
            .map((element) => PageBannerModel.fromJson(element))
            .where((element) => element.image != null && element.showOnEvent)
            .toList();
      },
    );
  }

  Future<void> getProductsBackground() async {
    await ApiService.api.getHomepageBackground(
      onSuccess: (response) {
        final dynamic data = response.data;
        final dynamic url = data is Map ? data['homepage_bg_image'] : null;
        _loadProductsBackground('${url ?? ''}'.trim()).ignore();
      },
    );
  }

  Future<void> _loadProductsBackground(String url) async {
    if (url == _productsBackgroundUrl) return;

    ImageProvider? image;
    if (isNetworkUrl(url)) {
      final BuildContext context = NavigationService.context;
      image = AppImage.networkProvider(
        url,
        cacheWidth:
            (MediaQuery.sizeOf(context).width *
                    MediaQuery.devicePixelRatioOf(context))
                .round(),
      );
      bool failed = false;
      await precacheImage(image, context, onError: (_, _) => failed = true);
      if (failed) return;
    }

    _productsBackgroundUrl = url;
    productsBackground = image;
    update();
  }

  Future<void> getCategories() async {
    await ApiService.api.getProductCategories(
      onSuccess: (response) {
        categories = List.from(
          response.data,
        ).map((element) => CategoryModel.fromJson(element)).toList();
        categoryIndex = math.min(
          categoryIndex,
          math.max(0, categories.length - 1),
        );
      },
    );
  }

  Future<void> getProductListing() async {
    final int? categoryId = selectedCategoryId;
    if (categoryId == null) {
      hasMoreProducts = false;
      refreshController.loadNoData();
      return;
    }
    final int load = _productsLoad;

    await ApiService.api.getProductMainProductListing(
      page: page,
      perPage: _perPage,
      productCategoryId: categoryId,
      drawAmountType: _drawAmountType,
      sort: sort.value,
      tags: tagIds,
      onSuccess: (response) {
        if (load != _productsLoad) return;

        final List<MainProductModel> listing = List.from(
          response.data['data'],
        ).map((element) => MainProductModel.fromJson(element)).toList();

        if (page == 1) {
          products = listing;
          _cachedProducts[categoryId] = [...listing];
        } else {
          products.addAll(listing);
        }

        int totalPages = response.data['total_pages'];
        hasMoreProducts = page < totalPages;
        if (hasMoreProducts) {
          page += 1;
          refreshController.loadComplete();
        } else {
          refreshController.loadNoData();
        }
      },
      onError: (_) {
        // the list's footer stays, to say so and to try again
        if (load == _productsLoad) hasMoreProducts = true;
        refreshController.loadFailed();
      },
    );
  }

  Future<void> onRefreshProducts() async {
    final int load = ++_productsLoad;
    isLoadingProducts = true;
    page = 1;
    products = [...?_cachedProducts[selectedCategoryId]];
    update();

    await getProductListing();
    // a newer load (swiped on again) took over: it ends the loading, else
    // this one would show the empty text before that one's products are in
    if (load != _productsLoad) return;

    isLoadingProducts = false;
    update();
  }

  Future<void> prefetchCategory(int index, {bool again = false}) async {
    final int? categoryId = _categoryIdAt(index);
    if (categoryId == null) return;
    if (!again && _cachedProducts.containsKey(categoryId)) return;

    await ApiService.api.getProductMainProductListing(
      page: 1,
      perPage: _perPage,
      productCategoryId: categoryId,
      drawAmountType: _drawAmountType,
      sort: sort.value,
      tags: tagIds,
      onSuccess: (response) {
        _cachedProducts[categoryId] = List.from(
          response.data['data'],
        ).map((element) => MainProductModel.fromJson(element)).toList();
        update();
      },
    );
  }

  Future<void> onDraw(MainProductModel product, int count) async {
    await DrawHelper.drawProduct(product, count);
    update();
  }

  void onSelectCategory(int index) {
    if (index == categoryIndex) return;

    categoryIndex = index;
    onRefreshProducts();
  }

  void onFilterTags(List<ProductTagModel> tags) {
    if (setEquals({for (final tag in tags) tag.id}, tagIds.toSet())) return;

    filterTags = tags;
    _cachedProducts.clear();
    onRefreshProducts();
  }

  void onSortChanged() {
    _cachedProducts.clear();
    onRefreshProducts();
  }

  void onRemoveFilterTag(ProductTagModel tag) => onFilterTags([
    for (final ProductTagModel t in filterTags)
      if (t.id != tag.id) t,
  ]);

  @override
  void dispose() {
    _isDisposed = true;
    _endTimer?.cancel();
    _liveUpdates.cancel();
    _draws.cancel();
    for (final subscription in _remainingUpdates.values) {
      subscription.cancel();
    }
    _remainingUpdates.clear();
    refreshController.dispose();
    bannerIndex.dispose();
    categoryScrollController.dispose();
    sort.dispose();
    super.dispose();
  }

  // every change to the products comes through here
  void update() {
    if (_isDisposed) return;

    _scheduleEnd();
    _syncRemainingUpdates();
    notifyListeners();
  }
}
