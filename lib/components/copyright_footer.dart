// Project imports:
import '../imports.dart';

class CopyrightFooter extends StatelessWidget {
  const CopyrightFooter({super.key});

  static const String _text =
      '© 2026 BC International Limited. All rights reserved';

  @override
  Widget build(BuildContext context) {
    final double logoSize = 18.r;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          AppAssets.appLogo,
          width: logoSize,
          height: logoSize,
          cacheWidth: (logoSize * MediaQuery.devicePixelRatioOf(context))
              .round(),
        ),
        6.widthSpace,
        Flexible(
          child: AppText(
            _text,
            fontSize: kFont11,
            color: AppColors.greyTextColor,
          ),
        ),
      ],
    );
  }
}
