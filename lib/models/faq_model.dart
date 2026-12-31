/// A group of questions, from the faq API.
class FaqCategoryModel {
  String name = '';
  List<FaqModel> faqs = [];

  FaqCategoryModel.fromJson(Map<String, dynamic> json) {
    name = '${json['name'] ?? ''}'.trim();
    final dynamic list = json['faqs'];
    faqs = [
      if (list is List)
        for (final item in list)
          if (item is Map) FaqModel.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  /// Stand-in for the loading skeleton.
  FaqCategoryModel.placeholder()
    : name = 'Category',
      faqs = List.generate(5, (_) => FaqModel.placeholder());

  /// The groups in an API `data` list; those without questions are skipped.
  static List<FaqCategoryModel> listFromJson(dynamic data) => [
    if (data is List)
      for (final item in data)
        if (item is Map)
          FaqCategoryModel.fromJson(Map<String, dynamic>.from(item)),
  ].where((category) => category.faqs.isNotEmpty).toList();
}

class FaqModel {
  String question = '';

  /// HTML.
  String answer = '';

  FaqModel.fromJson(Map<String, dynamic> json) {
    question = '${json['question'] ?? ''}'.trim();
    answer = '${json['answer'] ?? ''}'.trim();
  }

  FaqModel.placeholder() : question = 'How does the question look';
}
