// Project imports:
import '../components/tnc_content.dart';
import '../imports.dart';
import '../models/faq_model.dart';
import '../models/page_banner_model.dart';

/// 幫助中心: the banner, then the questions by category, each opened on its
/// own.
class HelpCenterPage extends StatefulWidget {
  const HelpCenterPage({super.key});

  static const double _headerAspectRatio = 1600 / 795;

  @override
  State<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _HelpCenterPageState extends State<HelpCenterPage> {
  bool _isLoading = true;
  List<FaqCategoryModel> _categories = [];
  final Set<FaqModel> _expanded = {};

  /// The "faq" page banner; null till it loads, or if there's none.
  PageBannerModel? _banner;

  static double get _sidePadding => 10.r;
  static double get _sheetRadius => 14.r;

  @override
  void initState() {
    super.initState();
    _loadFaqs();
    _loadBanner();
  }

  Future<void> _loadFaqs() async {
    await ApiService.api.getFaqs(
      onSuccess: (response) {
        _categories = FaqCategoryModel.listFromJson(response.data);
      },
    );
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (_categories.isNotEmpty) _expanded.add(_categories.first.faqs.first);
    });
  }

  Future<void> _loadBanner() async {
    await ApiService.api.getPageBanners(
      onSuccess: (response) {
        _banner = PageBannerModel.listFromJson(response.data)
            .where((element) => element.image != null && element.isFaq)
            .firstOrNull;
      },
    );
    if (mounted) setState(() {});
  }

  void _toggle(FaqModel faq) => setState(() {
    if (!_expanded.remove(faq)) _expanded.add(faq);
  });

  @override
  Widget build(BuildContext context) {
    return AppScaffold.basic(
      backgroundColor: AppColors.backgroundColor,
      forceOverlayStyle: AppColors.headerOverlayStyle,
      headerWidgets: [_header(context)],
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    if (!_isLoading && _categories.isEmpty) return const NoDataWidget();

    final List<FaqCategoryModel> categories = _isLoading
        ? [FaqCategoryModel.placeholder()]
        : _categories;

    return AppSkeletonizer(
      enabled: _isLoading,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          _sidePadding,
          0,
          _sidePadding,
          20.r + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final (int i, FaqCategoryModel category)
              in categories.indexed) ...[
            if (category.name.isNotEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(4.r, i > 0 ? 12.r : 0, 4.r, 10.r),
                child: AppText(
                  category.name,
                  fontSize: kFont15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            for (final FaqModel faq in category.faqs) ...[
              _faqCard(faq),
              10.heightSpace,
            ],
          ],
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final PageBannerModel? banner = _banner;

    return AspectRatio(
      aspectRatio: HelpCenterPage._headerAspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // dark without the banner, so the title stays readable
          const ColoredBox(color: AppColors.blackColor),
          if (banner != null)
            AppImage(
              name: banner.image,
              fit: BoxFit.cover,
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              placeholder: const SizedBox(),
              fallbackEnabled: false,
            ),
          // dims the banner's own small print under the title
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.45, 0.8],
                colors: [
                  AppColors.blackColor.wOpacity(0),
                  AppColors.blackColor.wOpacity(0.85),
                ],
              ),
            ),
          ),
          // the banner runs up behind the status bar; the button stays below it
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4.r,
            left: 10.r,
            child: _backButton(context),
          ),
          Positioned(
            left: _sidePadding + 4.r,
            right: _sidePadding,
            bottom: _sheetRadius + 6.r,
            child: AppText(
              context.tr(AppStrings.faqTitle),
              fontSize: kFont22,
              fontWeight: FontWeight.w800,
              color: AppColors.whiteColor,
            ),
          ),
          // the page's rounded top, over the banner's bottom edge
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _sheetRadius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.backgroundColor,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(_sheetRadius),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // on a backdrop: the banner's busy right where it sits
  Widget _backButton(BuildContext context) {
    return InkWellWrapper(
      onTap: () => AppNavigator.pop(context),
      child: Container(
        padding: const EdgeInsets.all(7).r,
        decoration: BoxDecoration(
          color: AppColors.blackColor.wOpacity(0.4),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Iconsax.arrow_left_copy,
          size: 20.r,
          color: AppColors.whiteColor,
        ),
      ),
    );
  }

  Widget _faqCard(FaqModel faq) {
    final bool expanded = _expanded.contains(faq);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14).r,
      child: ColoredBox(
        color: AppColors.greyBackgroundColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWellWrapper(
              onTap: _isLoading ? null : () => _toggle(faq),
              child: Container(
                color: AppColors.greyLightColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ).r,
                child: Row(
                  children: [
                    Expanded(
                      child: AppText(
                        faq.question,
                        fontSize: kFont13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    10.widthSpace,
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Iconsax.arrow_down_1_copy, size: 16.r),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: expanded
                  ? _answer(faq)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _answer(FaqModel faq) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14).r,
      child: TncContent(
        faq.answer,
        textStyle: TextStyle(
          fontSize: kFont13.sp,
          color: AppColors.textLightColor,
          height: 1.6,
        ),
      ),
    );
  }
}
