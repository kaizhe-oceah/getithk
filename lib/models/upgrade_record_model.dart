// Project imports:
import '../utils/parser.dart';
import 'upgrade_config_model.dart';

/// A card of an upgrade: one used, the target, or the one won.
class UpgradeCardModel {
  int? userStockId;
  int? upgradeTargetId;
  int? subProductId;
  String? name;
  String? image;

  /// As the API sends it ("5000.000000").
  String amount = '0';

  UpgradeCardModel.fromJson(Map<String, dynamic> json) {
    userStockId = int.tryParse('${json['user_stock_id']}');
    upgradeTargetId = int.tryParse('${json['upgrade_target_id']}');
    subProductId = int.tryParse('${json['sub_product_id']}');
    name = json['name']?.toString();
    image = json['image']?.toString();
    amount = '${json['amount'] ?? 0}';
  }

  static UpgradeCardModel? tryParse(dynamic json) => json is Map
      ? UpgradeCardModel.fromJson(Map<String, dynamic>.from(json))
      : null;
}

/// One upgrade: what /upgrade answers, a history row, or its detail.
class UpgradeRecordModel {
  String orderNo = '';
  bool isSuccess = false;
  String successPercentage = '0';
  int inputNum = 0;
  String inputAmount = '0';
  UpgradeCardModel? target;
  int? roll;
  int? threshold;
  String clientSeed = '';
  int nonce = 0;
  DateTime? createdAt;

  /// From /upgrade and the detail only.
  List<UpgradeCardModel> inputs = [];

  /// From /upgrade only.
  List<String> usedStockIds = [];
  UpgradeCardModel? grantedStock;
  UpgradeSeedModel? nextSeed;
  String? message;

  /// From the detail only; [serverSeed] once the seed was rotated.
  String? serverSeedHash;
  String? serverSeed;

  UpgradeRecordModel.fromJson(Map<String, dynamic> json, {this.message}) {
    orderNo = '${json['order_no'] ?? ''}';
    // data.status: 1 success, 2 failed
    isSuccess = parseFlag(json['is_success']) ?? '${json['status']}' == '1';
    successPercentage = '${json['success_percentage'] ?? 0}';
    inputNum = int.tryParse('${json['input_num']}') ?? 0;
    inputAmount = '${json['input_amount'] ?? 0}';
    target = UpgradeCardModel.tryParse(json['target']);
    roll = int.tryParse('${json['roll']}');
    threshold = int.tryParse('${json['threshold']}');
    clientSeed = '${json['client_seed'] ?? ''}';
    nonce = int.tryParse('${json['nonce']}') ?? 0;
    createdAt = DateTime.tryParse('${json['created_at']}');
    inputs = _cards(json['inputs']);
    usedStockIds = json['used_stock_ids'] is List
        ? [for (final id in json['used_stock_ids']) '$id']
        : [];
    grantedStock = UpgradeCardModel.tryParse(json['granted_stock']);
    nextSeed = UpgradeSeedModel.tryParse(json['next_seed']);

    final dynamic seed = json['seed'];
    if (seed is Map) {
      serverSeedHash = seed['server_seed_hash']?.toString();
      serverSeed = seed['server_seed']?.toString();
    }
  }

  /// Stand-in values for the loading skeleton.
  UpgradeRecordModel.placeholder() {
    orderNo = 'UP0000000000000000';
    successPercentage = '50';
    inputAmount = '8000';
    createdAt = DateTime(2026);
  }

  static List<UpgradeCardModel> _cards(dynamic data) => data is List
      ? [
          for (final item in data)
            if (item is Map)
              UpgradeCardModel.fromJson(Map<String, dynamic>.from(item)),
        ]
      : [];

  static List<UpgradeRecordModel> listFromJson(dynamic data) => data is List
      ? [
          for (final item in data)
            if (item is Map)
              UpgradeRecordModel.fromJson(Map<String, dynamic>.from(item)),
        ]
      : [];
}
