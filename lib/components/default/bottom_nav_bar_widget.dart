// Dart imports:
import 'dart:ui' as ui;

// Package imports:
import 'package:liquid_glass_bottom_nav/liquid_glass_bottom_nav.dart';

// Project imports:
import '../../controllers/main_controller.dart';
import '../../imports.dart';

class BottomNavigationWidget extends StatelessWidget {
  const BottomNavigationWidget({super.key});

  /// iOS: closer to the home indicator. Android keeps clear of the system
  /// buttons.
  static double get _lowerBy => isAndroid() ? 0 : 20;

  static bool get glassSupported => ui.ImageFilter.isShaderFilterSupported;

  static double contentBottomInset(BuildContext context) {
    if (!glassSupported) return 12;
    return LiquidGlassNavBar.contentBottomInset +
        (isAndroid() ? MediaQuery.paddingOf(context).bottom : 20);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MainController>(
      builder: (context, mainController, _) {
        final navItems = mainController.navItems;
        final int selectedIndex = navItems
            .indexWhere((e) => e.id == mainController.currentTab)
            .clamp(0, navItems.length - 1);

        void onTap(int index) {
          HapticFeedback.lightImpact();

          final int tab = navItems[index].id;
          if (mainController.currentTab == tab) return;
          mainController.callbackSelectTab(tab);
        }

        final ThemeData theme = Theme.of(context);

        if (!glassSupported) {
          // No ripple or highlight when a tab is tapped
          return Theme(
            data: theme.copyWith(
              splashFactory: NoSplash.splashFactory,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: selectedIndex,
              backgroundColor: AppColors.surfaceColor,
              selectedItemColor: context.color.primary,
              unselectedItemColor: AppColors.textColor,
              iconSize: 26,
              selectedFontSize: kFont11,
              unselectedFontSize: kFont11,
              items: [
                for (final item in navItems)
                  BottomNavigationBarItem(
                    icon: item.isAccent
                        ? _AccentIcon(icon: item.iconOff)
                        : Icon(item.iconOff),
                    activeIcon: item.isAccent
                        ? _AccentIcon(icon: item.iconOn)
                        : Icon(item.iconOn),
                    label: context.tr(item.title ?? ''),
                  ),
              ],
              onTap: onTap,
            ),
          );
        }

        final MediaQueryData media = MediaQuery.of(context);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              brightness: AppColors.isDark ? Brightness.dark : Brightness.light,
            ),
          ),
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(
                bottom: (media.padding.bottom - _lowerBy).clamp(
                  0.0,
                  double.infinity,
                ),
              ),
            ),
            child: LiquidGlassNavBar(
              selectedIndex: selectedIndex,
              activeColor: context.color.primary,
              inactiveColor: AppColors.textColor,
              iconSize: 26,
              labelStyle: const TextStyle(fontSize: kFont11),
              showShadow: true,
              glassColor: AppColors.surfaceColor.wOpacity(0.90),
              items: [
                for (int i = 0; i < navItems.length; i++)
                  LiquidGlassNavItem(
                    id: navItems[i].id.toString(),
                    label: context.tr(navItems[i].title ?? ''),
                    icon: i == selectedIndex
                        ? navItems[i].iconOn
                        : navItems[i].iconOff,
                    iconWidget: navItems[i].isAccent
                        ? _AccentIcon(icon: navItems[i].iconOn)
                        : null,
                  ),
              ],
              onTap: onTap,
            ),
          ),
        );
      },
    );
  }
}

class _AccentIcon extends StatelessWidget {
  final IconData? icon;

  const _AccentIcon({required this.icon});

  static const double _size = 30;

  @override
  Widget build(BuildContext context) {
    // laid out as big as the other icons, so the labels stay in line
    return SizedBox.square(
      dimension: IconTheme.of(context).size,
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        maxWidth: _size,
        maxHeight: _size,
        child: Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: context.color.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 19, color: AppColors.whiteColor),
        ),
      ),
    );
  }
}
