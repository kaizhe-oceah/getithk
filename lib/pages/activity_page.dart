// Project imports:
import '../components/default/bottom_nav_bar_widget.dart';
import '../components/points_pill.dart';
import '../controllers/activity_controller.dart';
import '../imports.dart';
import '../models/page_banner_model.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  static const double _bannerAspectRatio = 1120 / 496;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage>
    with AutomaticKeepAliveClientMixin<ActivityPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bool isLoggedIn = context.watch<AppController>().user != null;

    return ChangeNotifierProvider(
      create: (_) => ActivityController(),
      child: AppScaffold.basic(
        backgroundColor: AppColors.backgroundColor,
        forceOverlayStyle: AppColors.pageOverlayStyle,
        headerWidgets: [
          AppBarWidget(
            centerTitle: false,
            backgroundColor: AppColors.backgroundColor,
            title: AppLogo(height: 28.r),
            actions: [
              if (isLoggedIn)
                Padding(
                  padding: const EdgeInsets.only(right: 8).r,
                  child: const Center(child: PointsPill()),
                ),
            ],
          ),
        ],
        child: Consumer<ActivityController>(
          builder: (context, controller, _) => SmartRefresherWrapper(
            controller: controller.refreshController,
            onRefresh: controller.onRefresh,
            child: _banners(context, controller),
          ),
        ),
      ),
    );
  }

  Widget _banners(BuildContext context, ActivityController controller) {
    final EdgeInsets padding = EdgeInsets.fromLTRB(
      kHorizontalPadding.r,
      12.r,
      kHorizontalPadding.r,
      BottomNavigationWidget.contentBottomInset(context),
    );
    final bool placeholder = controller.isLoading && controller.banners.isEmpty;

    if (!placeholder && controller.banners.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: padding,
            sliver: const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: NoDataWidget()),
            ),
          ),
        ],
      );
    }

    final List<PageBannerModel> banners = placeholder
        ? List.generate(2, (_) => PageBannerModel.placeholder())
        : controller.banners;

    return ListView.separated(
      padding: padding,
      itemCount: banners.length,
      separatorBuilder: (_, _) => 12.heightSpace,
      itemBuilder: (context, index) => AppSkeletonizer(
        enabled: placeholder,
        child: _bannerCard(
          context,
          controller,
          banners[index],
          isLoading: placeholder,
          // on staging (the build under review), the first one does nothing
          tappable: !(index == 0 && ApiService.isTrial),
        ),
      ),
    );
  }

  Widget _bannerCard(
    BuildContext context,
    ActivityController controller,
    PageBannerModel banner, {
    bool isLoading = false,
    bool tappable = true,
  }) {
    final VoidCallback? onTap = isLoading || !tappable
        ? null
        : () => controller.onTapBanner(banner);
    final bool comingSoon = !isLoading && banner.route == null;

    return InkWellWrapper(
      checkLogin: tappable && !comingSoon,
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(12).r,
          boxShadow: [
            BoxShadow(
              color: AppColors.blackColor.wOpacity(0.08),
              blurRadius: 8.r,
              offset: Offset(0, 2.r),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: ActivityPage._bannerAspectRatio,
              child: isLoading
                  ? const Bone()
                  : AppImage(
                      name: banner.image,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.contain,
                    ),
            ),
            if (tappable)
              Padding(
                padding: const EdgeInsets.all(10).r,
                child: comingSoon
                    ? AppButtonWidget(
                        text: context.tr(AppStrings.comingSoon),
                        icon: Icon(
                          Iconsax.clock,
                          size: 16.r,
                          color: AppColors.textLightColor,
                        ),
                        radius: 10,
                        fontWeight: FontWeight.w600,
                        buttonColor: AppColors.greyBackgroundColor,
                        textColor: AppColors.textLightColor,
                        onTap: onTap,
                      )
                    : AppButtonWidget(
                        text: context.tr(AppStrings.clickForDetails),
                        checkLogin: true,
                        radius: 10,
                        fontWeight: FontWeight.w600,
                        textColor: AppColors.whiteColor,
                        onTap: onTap,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
