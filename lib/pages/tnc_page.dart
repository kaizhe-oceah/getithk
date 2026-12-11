// Package imports:
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

// Project imports:
import '../imports.dart';
import '../models/tnc_model.dart';

/// The terms of service or the privacy policy (by [type]), from the
/// term-condition API.
class TncPage extends StatefulWidget {
  final TncType type;

  const TncPage({this.type = TncType.terms, super.key});

  /// Opens it on [type]'s page.
  static void open(BuildContext context, TncType type) =>
      AppNavigator.pushNamed(context, RouteName.tncPage, arguments: type);

  @override
  State<TncPage> createState() => _TncPageState();
}

class _TncPageState extends State<TncPage> {
  bool _isLoading = true;
  TncModel? _tnc;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await ApiService.api.getTnc(
      type: widget.type,
      onSuccess: (response) {
        if (response.data is Map) {
          _tnc = TncModel.fromJson(Map<String, dynamic>.from(response.data));
        }
      },
    );

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold.basic(
      backgroundColor: AppColors.backgroundColor,
      forceOverlayStyle: AppColors.pageOverlayStyle,
      headerWidgets: [
        AppBarWidget(
          text: context.tr(switch (widget.type) {
            TncType.terms => AppStrings.termsOfService,
            TncType.privacy => AppStrings.privacyPolicy,
            TncType.rules => AppStrings.officialRules,
          }),
          backgroundColor: AppColors.backgroundColor,
          leading: const AppBarBackButton(),
        ),
      ],
      child: _content(),
    );
  }

  Widget _content() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicatorWidget());
    }

    final String content = _tnc?.content ?? '';
    if (content.isEmpty) return const NoDataWidget();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        kHorizontalPadding.r,
        kHorizontalPadding.r,
        kHorizontalPadding.r,
        kHorizontalPadding.r + MediaQuery.paddingOf(context).bottom,
      ),
      child: HtmlWidget(
        content,
        factoryBuilder: _PageColorWidgetFactory.new,
        textStyle: TextStyle(fontSize: kFont14.sp, color: AppColors.textColor),
      ),
    );
  }
}

/// Ignores the HTML's own text and background colours: the backend's editor
/// writes them inline (e.g. black), which would win over [HtmlWidget.textStyle].
class _PageColorWidgetFactory extends WidgetFactory {
  @override
  void parseStyle(BuildTree tree, style) {
    final String property = style.property;
    if (property == 'color' || property.startsWith('background')) return;

    super.parseStyle(tree, style);
  }
}
