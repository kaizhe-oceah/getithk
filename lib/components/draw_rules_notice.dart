// Project imports:
import '../imports.dart';
import '../pages/tnc_page.dart';

/// By the draw buttons, for App Store guideline 5.3.2: Apple isn't a
/// sponsor, and a link to the official rules.
class DrawRulesNotice extends StatelessWidget {
  const DrawRulesNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4.r,
      children: [
        AppText(
          context.tr(AppStrings.appleDisclaimer),
          fontSize: kFont10,
          color: AppColors.textLightColor,
          textAlign: TextAlign.center,
        ),
        InkWellWrapper(
          onTap: () => TncPage.open(context, TncType.rules),
          child: AppText(
            context.tr(AppStrings.officialRules),
            fontSize: kFont10,
            fontWeight: FontWeight.w600,
            color: context.color.primary,
            decoration: TextDecoration.underline,
          ),
        ),
      ],
    );
  }
}
