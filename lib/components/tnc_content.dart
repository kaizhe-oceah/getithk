// Package imports:
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

// Project imports:
import '../imports.dart';
import '../models/tnc_model.dart';

/// The HTML of a [TncModel].
class TncContent extends StatelessWidget {
  final String html;

  const TncContent(this.html, {super.key});

  @override
  Widget build(BuildContext context) {
    return HtmlWidget(
      html,
      factoryBuilder: _PageColorWidgetFactory.new,
      textStyle: TextStyle(fontSize: kFont14.sp, color: AppColors.textColor),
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
