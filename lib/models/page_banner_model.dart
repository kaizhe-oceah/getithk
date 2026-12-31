// Project imports:
import '../routes/route_name.dart';
import '../utils/parser.dart';

/// A promo banner under the carousel, from the page-banner API.
class PageBannerModel {
  /// Which promo it is, e.g. "invite_point", "accumulate_box", "voucher".
  String? key;
  String? image;

  /// Text for the page it's about, e.g. how the top-up rewards work.
  String? content;

  /// Whether the home and activity pages show it.
  bool showOnEvent = false;

  /// Which app page it opens, e.g. "invite_friends"; empty: coming soon.
  String? appLink;

  PageBannerModel.fromJson(Map<String, dynamic> json) {
    key = json['key']?.toString();
    image = json['image']?.toString();
    content = json['content']?.toString();

    // an API without show_on_event and app_link: the key tells
    showOnEvent = parseFlag(json['show_on_event']) ?? !(isVoucher || isFaq);
    appLink = json.containsKey('app_link')
        ? json['app_link']?.toString().trim()
        : switch (key) {
            'invite_point' => 'invite_friends',
            'accumulate_box' => 'topup_reward',
            _ => null,
          };
  }

  /// Stand-in for the activity page's loading skeleton.
  PageBannerModel.placeholder();

  bool get isAccumulateBox => key == 'accumulate_box';
  bool get isVoucher => key == 'voucher';
  bool get isFaq => key == 'faq';

  /// The [RouteName] for [appLink]; null (coming soon) if there's none, or
  /// this version has no such page.
  String? get route => switch (appLink) {
    'invite_friends' => RouteName.inviteFriendsPage,
    'topup_reward' => RouteName.topupRewardPage,
    _ => null,
  };

  /// The banners in an API `data` list; anything that isn't one is skipped.
  static List<PageBannerModel> listFromJson(dynamic data) => data is List
      ? [
          for (final item in data)
            if (item is Map)
              PageBannerModel.fromJson(Map<String, dynamic>.from(item)),
        ]
      : [];
}
