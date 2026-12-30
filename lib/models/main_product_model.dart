// Flutter imports:
import 'package:flutter/painting.dart';
import '../utils/parser.dart';

/// What keeps a product from being drawn.
enum MainProductBlock { soldOut, upcoming, unavailable, topup }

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

  /// The player's draw limit: [maxEntries] a day, or in all when
  /// [maxEntriesReset] is false.
  int? maxEntries;
  bool? maxEntriesReset;
  int? remainingEntries;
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
    id = parseIntOrNull(json['id']);
    name = json['name'];
    image = json['image'];
    description = json['description'];
    categoryId = parseIntOrNull(json['category_id']);
    categoryName = json['category_name'];
    modeId = parseIntOrNull(json['mode_id']);
    modeName = json['mode_name'];
    sorting = parseIntOrNull(json['sorting']);
    status = parseIntOrNull(json['status']);
    drawAmountType = parseIntOrNull(json['draw_amount_type']);
    drawAmount = double.tryParse(json['draw_amount'].toString()) ?? 0;
    totalDraws = parseIntOrNull(json['total_draws']) ?? 0;
    remainingDraws = parseIntOrNull(json['remaining_draws']) ?? 0;
    totalSold = parseIntOrNull(json['total_sold']) ?? 0;
    userRemainingDraws = parseIntOrNull(json['user_remaining_draws']);
    maxEntries = parseIntOrNull(json['max_entries']);
    maxEntriesReset = parseFlag(json['max_entries_reset']);
    remainingEntries = parseIntOrNull(json['remaining_entries']);
    isTrialDraw = parseFlag(json['is_trial_draw']) ?? true;
    isNewUsersOnly = parseFlag(json['is_new_users_only']) ?? false;
    isAvailable = parseFlag(json['is_available']) ?? true;
    isSoldOut = parseFlag(json['is_sold_out']) ?? false;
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
    unlockedDraws = parseIntOrNull(json['unlocked_draws']);
    availableDraws = parseIntOrNull(json['available_draws']);
    maxUnlockTimes = parseIntOrNull(json['max_unlock_times']);
    remainingUnlockedDraws = parseIntOrNull(json['remaining_unlocked_draws']);
    tags = json['tags'] != null
        ? List.from(
            json['tags'],
          ).map((element) => MainProductTagModel.fromJson(element)).toList()
        : [];
    videoCategoryId = parseIntOrNull(json['video_category_id']);
    gradeVideos = json['grade_videos'] != null
        ? List.from(json['grade_videos'])
              .map((element) => MainProductGradeVideoModel.fromJson(element))
              .toList()
        : [];
  }

  /// A live update (the socket's main-product.update): what it has of what
  /// everyone sees. The player's own (user_remaining_draws,
  /// remaining_entries, is_available, the top-up unlock progress) isn't in a
  /// public update, so it stays.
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
    if (has('max_entries')) maxEntries = live.maxEntries;
    if (has('max_entries_reset')) maxEntriesReset = live.maxEntriesReset;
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
    if (has('remaining_entries')) remainingEntries = live.remainingEntries;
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
  bool get hasTopupUnlock => (topupPerDraw ?? 0) > 0;

  /// Till draws open; null once they have.
  Duration? get timeToStart => _until(startsAt);

  /// Till draws close; null if they don't, or have.
  Duration? get timeToEnd => _until(endsAt);

  /// How long before the end its countdown shows.
  static const Duration endCountdownFrom = Duration(hours: 24);

  /// [timeToEnd] once it's time to show it; null before, and till it starts.
  Duration? get endCountdown {
    final Duration? left = isUpcoming ? null : timeToEnd;
    return left != null && left <= endCountdownFrom ? left : null;
  }

  bool get isUpcoming => timeToStart != null;
  bool get hasEnded => endsAt != null && timeToEnd == null;

  /// The first thing keeping it from being drawn; null if nothing does.
  MainProductBlock? block({required bool isLoggedIn}) {
    if (isSoldOut) return MainProductBlock.soldOut;
    if (isUpcoming) return MainProductBlock.upcoming;
    if (!isAvailable) return MainProductBlock.unavailable;
    if (isLoggedIn && hasTopupUnlock && (availableDraws ?? 0) <= 0) {
      return MainProductBlock.topup;
    }
    return null;
  }

  /// Whether [count] draws are left, of it and for this player.
  bool hasDrawsLeft(int count) =>
      count <= remainingDraws &&
      count <= (userRemainingDraws ?? count) &&
      (!hasTopupUnlock || count <= (availableDraws ?? count));

  /// Whether to show the player's draw limit, once nothing [block]s it.
  bool get hasDrawLimit =>
      (maxEntries ?? 0) > 0 && remainingEntries != 0 && userRemainingDraws != 0;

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
