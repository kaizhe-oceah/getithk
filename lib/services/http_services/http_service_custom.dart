// Package imports:
import 'package:dio/dio.dart';

// Project imports:
import '../../imports.dart';
import '../network_service.dart';

class HttpServiceCustom {
  static BuildContext context = NavigationService.context;
  static bool _isLoggedOutDueToSession = false;

  static void catchErrorHandler({
    required dynamic error,
    Function(String)? onError,
    bool hideLoader = true,
  }) {
    if (hideLoader) Loader.hide();

    String errorMessage = context.tr(AppStrings.somethingWentWrong);

    if (error is SocketException) {
      errorMessage = context.tr(AppStrings.noInternetConnection);
    } else if (error is HttpException) {
      errorMessage = context.tr(AppStrings.httpError);
    } else if (error is FormatException) {
      errorMessage = error.message.toString();
    } else if (error is TimeoutException) {
      errorMessage = context.tr(AppStrings.requestTimedOut);
    } else if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          errorMessage = context.tr(
            NetworkService.isOffline
                ? AppStrings.noInternetConnection
                : AppStrings.requestTimedOut,
          );
          break;
        case DioExceptionType.badResponse:
          errorMessage = _extractErrorMessage(error.response);
          break;
        default:
          errorMessage = context.tr(
            NetworkService.isOffline
                ? AppStrings.noInternetConnection
                : AppStrings.connectionFailed,
          );
      }
    }

    if (onError != null) {
      onError(errorMessage);
    } else {
      DialogHelper().showNormalDialog(
        title: context.tr(AppStrings.oops),
        description: errorMessage,
      );
    }
  }

  static void responseHandler({
    required Response response,
    required Function(ApiResponseModel) onSuccess,
    Function(String)? onError,
    bool hideLoader = true,
    bool withBearer = false,
  }) {
    if (hideLoader) Loader.hide();

    try {
      final responseModel = ApiResponseModel.fromJson(response.data);
      final errorMessage = responseModel.message ??
          context.tr(AppStrings.somethingWentWrong);

      switch (response.statusCode) {
        case 200:
        case 201:
        case 204:
          // `"status": false` is a failure even with a 2xx code
          if (responseModel.status == kFail) {
            _handleErrorResponse(errorMessage, onError);
          } else {
            onSuccess(responseModel);
          }
          break;
        case 401:
        case 403:
          // Only a signed-in request means the session expired. Without a
          // token (e.g. login) it's wrong credentials: show the message and
          // stay on the page.
          if (withBearer) {
            handleSessionExpired();
          } else {
            _handleErrorResponse(errorMessage, onError);
          }
          break;
        default:
          _handleErrorResponse(errorMessage, onError);
      }
    } catch (e) {
      _handleErrorResponse(context.tr(AppStrings.somethingWentWrong), onError);
    }
  }

  static String _extractErrorMessage(Response? response) {
    if (response == null) return context.tr(AppStrings.somethingWentWrong);

    try {
      final rawMessage = response.data["message"];
      if (rawMessage is List) {
        return rawMessage.join(", ");
      } else if (rawMessage is String) {
        return rawMessage;
      }
    } catch (_) {}
    return context.tr(AppStrings.somethingWentWrong);
  }

  static void _handleErrorResponse(
      String errorMessage, Function(String)? onError) {
    if (onError != null) {
      onError(errorMessage);
    } else {
      DialogHelper().showNormalDialog(
        title: context.tr(AppStrings.oops),
        description: errorMessage,
      );
    }
  }

  /// Logs out to Home with the session-expired toast, once per session:
  /// from a 401, or the socket saying this login was kicked.
  static void handleSessionExpired() {
    if (!_isLoggedOutDueToSession) {
      _isLoggedOutDueToSession = true;
      ToastHelper.warning(context.tr(AppStrings.sessionExpired));
      NavigationService.context.read<AppController>().logout(toHome: true);
    }
  }

  static void resetSessionFlag() {
    _isLoggedOutDueToSession = false;
  }
}
