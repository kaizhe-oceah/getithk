// Package imports:
import 'package:dio/dio.dart';

// Project imports:
import '../../imports.dart';
import '../../utils/api_path_signer.dart';
import '../app_background.dart';
import '../network_service.dart';
import 'http_logger_custom.dart';
import 'http_service_custom.dart';

class HttpClientCustom {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      contentType: "application/json; charset=UTF-8",
      responseType: ResponseType.json,
    ),
  )..interceptors.add(HttpLoggerCustom());

  /// The app's current language as the API expects it: the full locale tag,
  /// "zh_TW" (the default), "en" or "ms" — not just the language code "zh".
  static String get _language => NavigationService.context.locale.toString();

  /// Headers sent with every request. The player's token goes with every one
  /// while they're logged in (there's a token), not only the calls that need
  /// it, so the public ones (products, banners, …) are made as them too.
  static Map<String, String> _headers(String? token) => {
    "Accept": "application/json",
    "Accept-Language": _language,
    "Accept-Timezone": kApiTimezone,
    if (_hasToken(token)) "Authorization": "Bearer $token",
  };

  static bool _hasToken(String? token) => token != null && token.isNotEmpty;

  // signed per request: the /player key changes every minute
  static String _url(String? apiUrl, String? endPoint) =>
      "$apiUrl${signEndPoint(endPoint ?? "")}";

  static const int _maxRetries = 2;

  /// [send]'s response. With [canRetry] (calls that only read: a draw or an
  /// order sent twice would count twice), it's sent again if the app being in
  /// the background is what cut it off.
  static Future<Response> _send(
    Future<Response> Function() send, {
    required bool canRetry,
  }) async {
    for (int retries = 0; ; retries++) {
      final DateTime start = DateTime.now();
      try {
        return await send();
      } on DioException {
        if (!canRetry ||
            retries == _maxRetries ||
            !AppBackground.interrupted(start)) {
          rethrow;
        }
        await AppBackground.untilResumed();
        await 1.delay();
      }
    }
  }

  static void _onFailed(DioException error, {bool canRetry = false}) {
    // the no-connection banner says so already
    if (canRetry && NetworkService.isOffline) {
      Loader.hide();
      return;
    }
    HttpServiceCustom.catchErrorHandler(
      error: error,
      onError: ToastHelper.error,
    );
  }

  /// Get method
  static Future<void> httpGet({
    required String? apiUrl,
    required String? endPoint,
    Map<String, dynamic>? params,
    required Function(ApiResponseModel) onSuccess,
    String? customUrl,
    bool withBearer = false,
    String? tempToken,
    bool isRethrowRequired = false,
    Function(String)? onError,
    bool showLoader = false,
    bool canRetry = false,
  }) async {
    if (showLoader) Loader.show();

    try {
      String? token = tempToken ?? await ApiService.getApiToken();

      final queryParams = <String, dynamic>{
        "language": _language,
        "timezone": kApiTimezone,
        if (params != null) ...params,
      };

      final response = await _send(
        canRetry: canRetry,
        () => _dio.get(
          customUrl ?? _url(apiUrl, endPoint),
          queryParameters: queryParams,
          options: Options(
            headers: _headers(token),
            validateStatus: (status) {
              return true;
            },
          ),
        ),
      );

      HttpServiceCustom.responseHandler(
        response: response,
        onSuccess: onSuccess,
        onError: onError,
        hideLoader: showLoader,
        // sent with the token: a 401 means it's expired, whichever call
        withBearer: withBearer || _hasToken(token),
      );
    } on DioException catch (e) {
      if (isRethrowRequired) {
        rethrow;
      } else {
        _onFailed(e, canRetry: canRetry);
      }
    } catch (e) {
      Loader.hide();
      ToastHelper.error("$e");
    }
  }

  /// Post method
  static Future<void> httpPost({
    required String? apiUrl,
    required String? endPoint,
    required Map<String, dynamic> params,
    required Function(ApiResponseModel) onSuccess,
    String? customUrl,
    bool withBearer = false,
    String? tempToken,
    bool isRethrowRequired = false,
    Function(dynamic)? onEmpty,
    Function(String)? onError,
    bool showLoader = false,
    bool canRetry = false,
  }) async {
    if (showLoader) Loader.show();

    try {
      String? token = tempToken ?? await ApiService.getApiToken();

      params["language"] = _language;
      params["timezone"] = kApiTimezone;

      final response = await _send(
        canRetry: canRetry,
        () => _dio.post(
          customUrl ?? _url(apiUrl, endPoint),
          data: params,
          options: Options(
            headers: _headers(token),
            validateStatus: (status) {
              return true;
            },
          ),
        ),
      );

      HttpServiceCustom.responseHandler(
        response: response,
        onSuccess: onSuccess,
        onError: onError,
        hideLoader: showLoader,
        // sent with the token: a 401 means it's expired, whichever call
        withBearer: withBearer || _hasToken(token),
      );
    } on DioException catch (e) {
      if (isRethrowRequired) {
        rethrow;
      } else {
        _onFailed(e, canRetry: canRetry);
      }
    } catch (e) {
      Loader.hide();
      ToastHelper.error("$e");
    }
  }

  /// Multipart POST method
  static Future<void> multipartPost({
    required String? apiUrl,
    required String? endPoint,
    required Function(ApiResponseModel) onSuccess,
    Map<String, dynamic>? params,
    Map<String, List<File>?>? files,
    String? customUrl,
    bool withBearer = false,
    String? tempToken,
    bool isRethrowRequired = false,
    Function(dynamic)? onEmpty,
    Function(String)? onError,
    bool showLoader = false,
  }) async {
    if (showLoader) Loader.show();

    try {
      String? token = tempToken ?? await ApiService.getApiToken();
      final String url = customUrl ?? _url(apiUrl, endPoint);

      final Map<String, dynamic> formMap = {
        "language": _language,
        "timezone": kApiTimezone,
        ...?params,
      };

      final formData = FormData.fromMap(formMap);

      if (files != null) {
        for (var entry in files.entries) {
          final key = entry.key;
          final fileList = entry.value;
          if (fileList != null) {
            for (int i = 0; i < fileList.length; i++) {
              final file = fileList[i];
              final filePath = file.path;

              if (filePath.startsWith('http://') ||
                  filePath.startsWith('https://')) {
                final response = await _dio.get<List<int>>(
                  filePath,
                  options: Options(responseType: ResponseType.bytes),
                );
                final bytes = response.data!;
                final fileName =
                    "${Uri.parse(filePath).pathSegments.last}_${DateTime.now().microsecondsSinceEpoch}";
                formData.files.add(
                  MapEntry(
                    "$key[$i]",
                    MultipartFile.fromBytes(bytes, filename: fileName),
                  ),
                );
              } else {
                formData.files.add(
                  MapEntry(
                    "$key[$i]",
                    await MultipartFile.fromFile(
                      filePath,
                      filename:
                          "${filePath}_${DateTime.now().microsecondsSinceEpoch}",
                    ),
                  ),
                );
              }
            }
          }
        }
      }

      final response = await _dio.post(
        url,
        data: formData,
        options: Options(
          headers: _headers(token),
          validateStatus: (status) {
            return true;
          },
        ),
      );

      HttpServiceCustom.responseHandler(
        response: response,
        onSuccess: onSuccess,
        onError: onError,
        hideLoader: showLoader,
        // sent with the token: a 401 means it's expired, whichever call
        withBearer: withBearer || _hasToken(token),
      );
    } on DioException catch (e) {
      if (isRethrowRequired) {
        rethrow;
      } else {
        _onFailed(e);
      }
    } catch (e) {
      Loader.hide();
      ToastHelper.error("$e");
    }
  }
}
