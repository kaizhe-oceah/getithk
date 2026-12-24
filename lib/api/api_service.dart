// Package imports:
import "package:flutter_secure_storage/flutter_secure_storage.dart";

// Project imports:
import "../imports.dart";
import "api.dart";

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static late Api _api;
  static Api get api => _api;
  static const _flutterSecureStorage = FlutterSecureStorage();

  static const String prodConfig = "assets/cfg/config_prod.json";
  static const String stagingConfig = "assets/cfg/config_staging.json";

  static bool isTrial = false;

  static const Duration _settingsTimeout = Duration(seconds: 5);

  static Future<void> init() async {
    updateApiBaseUrl();
    if (AppPreferences.instance.getBool(SP_FIRST_RUN) ?? true) {
      FlutterSecureStorage storage = const FlutterSecureStorage();
      await storage.deleteAll();
      AppPreferences.instance.setBool(SP_FIRST_RUN, false);
    }
  }

  static void updateApiBaseUrl({
    UserRole? role,
    bool useSharedPrefs = true,
    String? username,
    bool isDemoMode = false,
  }) {
    final String apiUrl = GlobalConfigs().get("api_url");

    printLog("API URL : $apiUrl");

    _api = Api(apiUrl: apiUrl);
  }

  /// Asks the live API for this platform's version under store review: this
  /// build, if it's that version or newer, switches to [stagingConfig]; older
  /// builds, an empty version or no answer in time stay live.
  static Future<void> loadApiMode() async {
    final String key = !kIsWeb && Platform.isAndroid
        ? "app_version_android"
        : "app_version";
    String reviewVersion = "";

    try {
      await Api(apiUrl: GlobalConfigs().get("api_url"))
          .getAppSettings(
            onSuccess: (response) {
              final dynamic data = response.data;
              if (data is Map) {
                reviewVersion = "${data[key] ?? ""}".trim();
              }
            },
            onError: (_) {},
          )
          .timeout(_settingsTimeout);
    } catch (e) {
      printLog("--- loadApiMode error: $e");
    }

    final String appVersion = (await PackageInfo.fromPlatform()).version;
    isTrial =
        reviewVersion.isNotEmpty &&
        compareVersions(appVersion, reviewVersion) >= 0;
    printLog("App $appVersion, review $reviewVersion, staging: $isTrial");

    if (isTrial) await GlobalConfigs().loadJsonFromdir(stagingConfig);
    updateApiBaseUrl();
  }

  static Future<void> updateApiToken(String token) async {
    try {
      printLog("--- updateApiToken");
      return await _flutterSecureStorage.write(key: "apiToken", value: token);
    } catch (e) {
      printLog("--- updateApiToken error: $e");
      return;
    }
  }

  static Future<void> deleteApiToken() async {
    try {
      return await _flutterSecureStorage.delete(key: "apiToken");
    } catch (e) {
      return;
    }
  }

  static Future<String?> getApiToken() async {
    try {
      return await _flutterSecureStorage.read(key: "apiToken");
    } catch (e) {
      return null;
    }
  }
}
