// Package imports:
import 'package:permission_handler/permission_handler.dart';

// Project imports:
import '../../imports.dart';
import '../../services/network_service.dart';

/// 沒有網路連線 over whatever page is open, until the connection's back or
/// it's closed; not a route, so pages can still open and close under it.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  // iOS only allows opening the app's own settings
  void _openSettings() {
    if (isAndroid()) {
      const OpenSettingsPlusAndroid().wifi();
    } else {
      openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        // under the app bar, clear of its buttons and the nav bar's
        padding: const EdgeInsets.only(top: kToolbarHeight + 8),
        child: Align(
          alignment: Alignment.topCenter,
          child: ValueListenableBuilder<bool>(
            valueListenable: NetworkService.isBannerShown,
            builder: (context, isShown, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: isShown ? _card(context) : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16).r,
      padding: const EdgeInsets.only(left: 14).r,
      decoration: ToastHelper.cardDecoration,
      child: Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 20.r,
            color: AppColors.toastWarningColor,
          ),
          12.widthSpace,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10).r,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(
                    context.tr(AppStrings.noInternetConnection),
                    fontSize: kFont13,
                    fontWeight: FontWeight.w600,
                  ),
                  2.heightSpace,
                  AppText(
                    context.tr(AppStrings.noInternetConnectionDesc),
                    fontSize: kFont12,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          InkWellWrapper(
            onTap: _openSettings,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 12,
              ).r,
              child: AppText(
                context.tr(AppStrings.goToSettings),
                fontSize: kFont13,
                fontWeight: FontWeight.w600,
                color: context.color.primary,
              ),
            ),
          ),
          InkWellWrapper(
            onTap: () => NetworkService.isBannerShown.value = false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(4.r, 12.r, 14.r, 12.r),
              child: Icon(
                Icons.close_rounded,
                size: 18.r,
                color: AppColors.hintColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
