// Flutter imports:
import 'package:flutter/painting.dart';
import '../utils/parser.dart';

class MainProductModel {
  int? id;
  String? name;
  String? image;
  String? description;
  int? categoryId;
  String? categoryName;
  int? modeId;
  String? modeName;
  int? sorting;
  int? status;
  int? drawAmountType;
  double drawAmount = 0;
  int totalDraws = 0;
  int remainingDraws = 0;
  int totalSold = 0;
  int? userRemainingDraws;
  bool isTrialDraw = false;
  bool isNewUsersOnly = false;
  bool isAvailable = false;
  bool isSoldOut = false;
  DateTime? startsAt;
  DateTime? endsAt;

  // quantity_display: 1 shown, 2 hidden, 3 unknown (不詳)
  int quantityDisplay = 1;
  double? topupPerDraw;
  double? currentTopupAmount;
  double? topupToNextUnlock;
  int? unlockedDraws;
  int? availableDraws;
  int? maxUnlockTimes;
  int? remainingUnlockedDraws;
  List<MainProductTagModel> tags = [];
  int? videoCategoryId;
  List<MainProductGradeVideoModel> gradeVideos = [];

  MainProductModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    image = json['image'];
    description = json['description'];
    categoryId = json['category_id'];
    categoryName = json['category_name'];
    modeId = json['mode_id'];
    modeName = json['mode_name'];
    sorting = json['sorting'];
    status = json['status'];
    drawAmountType = json['draw_amount_type'];
    drawAmount = double.tryParse(json['draw_amount'].toString()) ?? 0;
    totalDraws = json['total_draws'] ?? 0;
    remainingDraws = json['remaining_draws'] ?? 0;
    totalSold = int.tryParse(json['total_sold'].toString()) ?? 0;
    userRemainingDraws = json['user_remaining_draws'];
    isTrialDraw = json['is_trial_draw'] ?? false;
    isNewUsersOnly = json['is_new_users_only'] ?? false;
    isAvailable = json['is_available'] ?? false;
    isSoldOut = json['is_sold_out'] ?? false;
    startsAt = parseApiTime(json['starts_at']);
    endsAt = parseApiTime(json['ends_at']);
    quantityDisplay = parseInt(json['quantity_display'], 1);
    topupPerDraw = json['topup_per_draw'] != null
        ? double.tryParse(json['topup_per_draw'].toString())
        : null;
    currentTopupAmount = json['current_topup_amount'] != null
        ? double.tryParse(json['current_topup_amount'].toString())
        : null;
    topupToNextUnlock = json['topup_to_next_unlock'] != null
        ? double.tryParse(json['topup_to_next_unlock'].toString())
        : null;
    unlockedDraws = json['unlocked_draws'];
    availableDraws = json['available_draws'];
    maxUnlockTimes = json['max_unlock_times'];
    remainingUnlockedDraws = json['remaining_unlocked_draws'];
    tags = json['tags'] != null
        ? List.from(
            json['tags'],
          ).map((element) => MainProductTagModel.fromJson(element)).toList()
        : [];
    videoCategoryId = json['video_category_id'];
    gradeVideos = json['grade_videos'] != null
        ? List.from(json['grade_videos'])
              .map((element) => MainProductGradeVideoModel.fromJson(element))
              .toList()
        : [];
  }

  /// A live update (the socket's main-product.update): what it has of what
  /// everyone sees. The player's own (user_remaining_draws, is_available,
  /// the top-up unlock progress) isn't in a public update, so it stays.
  void applyLiveUpdate(Map<String, dynamic> json) {
    final MainProductModel live = MainProductModel.fromJson(json);
    bool has(String key) => json.containsKey(key);

    if (has('name')) name = live.name;
    if (has('image')) image = live.image;
    if (has('description')) description = live.description;
    if (has('category_id')) categoryId = live.categoryId;
    if (has('category_name')) categoryName = live.categoryName;
    if (has('mode_id')) modeId = live.modeId;
    if (has('mode_name')) modeName = live.modeName;
    if (has('sorting')) sorting = live.sorting;
    if (has('status')) status = live.status;
    if (has('draw_amount_type')) drawAmountType = live.drawAmountType;
    if (has('draw_amount')) drawAmount = live.drawAmount;
    if (has('total_draws')) totalDraws = live.totalDraws;
    if (has('remaining_draws')) remainingDraws = live.remainingDraws;
    if (has('total_sold')) totalSold = live.totalSold;
    if (has('is_trial_draw')) isTrialDraw = live.isTrialDraw;
    if (has('is_new_users_only')) isNewUsersOnly = live.isNewUsersOnly;
    if (has('is_sold_out')) isSoldOut = live.isSoldOut;
    if (has('starts_at')) startsAt = live.startsAt;
    if (has('ends_at')) endsAt = live.endsAt;
    if (has('quantity_display')) quantityDisplay = live.quantityDisplay;
    if (has('topup_per_draw')) topupPerDraw = live.topupPerDraw;
    if (has('max_unlock_times')) maxUnlockTimes = live.maxUnlockTimes;
    if (has('tags')) tags = live.tags;
    if (has('video_category_id')) videoCategoryId = live.videoCategoryId;
    if (has('grade_videos')) gradeVideos = live.gradeVideos;
  }

  /// The socket's product-remaining.update; sold out once none are left,
  /// unless it says otherwise. True when it brings the product back in
  /// stock: the player's own values (is_available, …) aren't in a public
  /// update, so the product needs fetching again.
  bool applyRemainingUpdate(Map<String, dynamic> json) {
    final bool wasSoldOut = isSoldOut || remainingDraws <= 0;

    applyLiveUpdate(json);
    if (json.containsKey('remaining_draws') &&
        !json.containsKey('is_sold_out')) {
      isSoldOut = remainingDraws <= 0;
    }

    return wasSoldOut && !isSoldOut && remainingDraws > 0;
  }

  /// The product fetched again in full: what everyone sees and the
  /// player's own.
  void applyFetched(Map<String, dynamic> json) {
    applyLiveUpdate(json);
    applyPlayerUpdate(json);
  }

  /// This player's own update (the socket's
  /// player-product-remaining.update): what [applyLiveUpdate] leaves.
  void applyPlayerUpdate(Map<String, dynamic> json) {
    final MainProductModel live = MainProductModel.fromJson(json);
    bool has(String key) => json.containsKey(key);

    if (has('user_remaining_draws')) {
      userRemainingDraws = live.userRemainingDraws;
    }
    if (has('is_available')) isAvailable = live.isAvailable;
    if (has('current_topup_amount')) {
      currentTopupAmount = live.currentTopupAmount;
    }
    if (has('topup_to_next_unlock')) {
      topupToNextUnlock = live.topupToNextUnlock;
    }
    if (has('unlocked_draws')) unlockedDraws = live.unlockedDraws;
    if (has('available_draws')) availableDraws = live.availableDraws;
    if (has('remaining_unlocked_draws')) {
      remainingUnlockedDraws = live.remainingUnlockedDraws;
    }
  }

  bool get isQuantityHidden => quantityDisplay == 2;
  bool get isQuantityUnknown => quantityDisplay == 3;
  bool get hasTopupUnlock => topupPerDraw != null;

  /// Till draws open; null once they have.
  Duration? get timeToStart => _until(startsAt);

  /// Till draws close; null if they don't, or have.
  Duration? get timeToEnd => _until(endsAt);

  bool get isUpcoming => timeToStart != null;
  bool get hasEnded => endsAt != null && timeToEnd == null;
  bool get canDraw => isAvailable && !isSoldOut && !isUpcoming;

  static Duration? _until(DateTime? time) {
    final Duration? left = time?.difference(DateTime.now());
    return left != null && left > Duration.zero ? left : null;
  }
}

class MainProductTagModel {
  String? name;
  String? color;

  MainProductTagModel.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    color = json['color'];
  }

  Color? get colorValue => parseHexColor(color);
}

class MainProductGradeVideoModel {
  int? gradeId;
  List<int> videoIds = [];

  MainProductGradeVideoModel.fromJson(Map<String, dynamic> json) {
    gradeId = json['grade_id'];
    videoIds = json['video_ids'] != null
        ? List<int>.from(json['video_ids'])
        : [];
  }
}

class MainProductGradeModel {
  int? id;
  int? productGradeId;
  String? gradeName;
  double displayPercentage = 0;
  int sortOrder = 0;
  List<int> videoIds = [];

  MainProductGradeModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    productGradeId = json['product_grade_id'];
    gradeName = json['grade_name'];
    displayPercentage =
        double.tryParse(json['display_percentage'].toString()) ?? 0;
    sortOrder = json['sort_order'] ?? 0;
    videoIds = json['video_ids'] != null
        ? List<int>.from(json['video_ids'])
        : [];
  }
}
