// Project imports:
import '../imports.dart';

class CompanyFooter extends StatelessWidget {
  /// Kept clear under the text, for whatever floats over the band's bottom.
  final double bottomInset;

  const CompanyFooter({this.bottomInset = 0, super.key});

  static const String _nameZh = '比萃國際有限公司';
  static const String _nameEn = 'BC INTERNATIONAL LIMITED';
  static const String _rights = '© 2026 All rights reserved';

  @override
  Widget build(BuildContext context) {
    final Color secondary = AppColors.whiteColor.wOpacity(0.65);

    return Container(
      color: AppColors.darkSurfaceColor,
      padding: EdgeInsets.fromLTRB(
        kHorizontalPadding.r,
        24.r,
        kHorizontalPadding.r,
        24.r + bottomInset,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppLogo(height: 26.r, onDark: true),
          Container(
            width: 1,
            height: 44.r,
            margin: EdgeInsets.symmetric(horizontal: 16.r),
            color: AppColors.whiteColor.wOpacity(0.15),
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  _nameZh,
                  fontSize: kFont13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.whiteColor,
                ),
                4.heightSpace,
                AppText(_nameEn, fontSize: kFont10, color: secondary),
                2.heightSpace,
                AppText(_rights, fontSize: kFont10, color: secondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
