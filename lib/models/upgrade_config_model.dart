// Project imports:
import '../utils/parser.dart';

/// The seeds the next upgrade rolls with; the server's own stays hashed
/// till it's rotated.
class UpgradeSeedModel {
  String serverSeedHash = '';
  String clientSeed = '';
  int nonce = 0;

  UpgradeSeedModel.fromJson(Map<String, dynamic> json) {
    serverSeedHash = '${json['server_seed_hash'] ?? ''}';
    clientSeed = '${json['client_seed'] ?? ''}';
    nonce = int.tryParse('${json['nonce']}') ?? 0;
  }

  static UpgradeSeedModel? tryParse(dynamic json) => json is Map
      ? UpgradeSeedModel.fromJson(Map<String, dynamic>.from(json))
      : null;
}

/// The admin's upgrade settings; any of them can change at any time.
class UpgradeConfigModel {
  bool isEnabled = false;
  String edgePercentage = '0';
  String minSuccessPercentage = '0';
  String maxSuccessPercentage = '100';
  int maxInputNum = 1;
  UpgradeSeedModel? seed;

  UpgradeConfigModel.fromJson(Map<String, dynamic> json) {
    isEnabled = parseFlag(json['is_enabled']) ?? false;
    edgePercentage = '${json['edge_percentage'] ?? 0}';
    minSuccessPercentage = '${json['min_success_percentage'] ?? 0}';
    maxSuccessPercentage = '${json['max_success_percentage'] ?? 100}';
    maxInputNum = int.tryParse('${json['max_input_num']}') ?? 1;
    seed = UpgradeSeedModel.tryParse(json['seed']);
  }
}
