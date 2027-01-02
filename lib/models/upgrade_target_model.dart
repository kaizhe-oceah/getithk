// Project imports:
import '../utils/enums.dart';

class UpgradeTargetCategoryModel {
  int? id;
  String? name;
  int total = 0;

  UpgradeTargetCategoryModel.fromJson(Map<String, dynamic> json) {
    id = int.tryParse('${json['product_category_id']}');
    name = json['category_name']?.toString();
    total = int.tryParse('${json['total']}') ?? 0;
  }

  static List<UpgradeTargetCategoryModel> listFromJson(dynamic data) =>
      data is List
      ? [
          for (final item in data)
            if (item is Map)
              UpgradeTargetCategoryModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
        ]
      : [];
}

/// A card the player can try to win.
class UpgradeTargetModel {
  int? upgradeTargetId;
  int? subProductId;
  String? name;
  String? image;
  String? backgroundImage;

  /// As the API sends it ("24000.000000").
  String amount = '0';
  String? gradeName;
  bool isPsa10 = false;

  /// Null: unlimited.
  int? remainingQuantity;

  UpgradeTargetModel.fromJson(Map<String, dynamic> json) {
    upgradeTargetId = int.tryParse('${json['upgrade_target_id']}');
    subProductId = int.tryParse('${json['sub_product_id']}');
    name = json['name']?.toString();
    image = json['image']?.toString();
    backgroundImage = json['background_image']?.toString();
    amount = '${json['amount'] ?? 0}';
    gradeName = json['grade_name']?.toString();
    // 1: yes, 2: no
    isPsa10 = '${json['is_psa_10']}' == '1';
    remainingQuantity = int.tryParse('${json['remaining_quantity']}');
  }

  /// Stand-in values for the loading skeleton.
  UpgradeTargetModel.placeholder() {
    name = 'Card name for the loading skeleton';
    amount = '8000';
  }

  ProductGrade? get grade => ProductGrade.fromName(gradeName);

  static List<UpgradeTargetModel> listFromJson(dynamic data) => data is List
      ? [
          for (final item in data)
            if (item is Map)
              UpgradeTargetModel.fromJson(Map<String, dynamic>.from(item)),
        ]
      : [];
}
