// Package imports:
import 'package:connectivity_plus/connectivity_plus.dart';

// Project imports:
import '../imports.dart';

/// Watches for the phone losing its connection: no Wi-Fi and no mobile data.
class NetworkService {
  /// Switching from Wi-Fi to mobile data, or coming back from the background,
  /// looks like no connection for a moment.
  static const Duration _settling = Duration(seconds: 2);

  static final ValueNotifier<bool> isBannerShown = ValueNotifier(false);

  static bool _isOffline = false;
  static bool get isOffline => _isOffline;

  static StreamSubscription<List<ConnectivityResult>>? _subscription;
  static Timer? _timer;

  static void start() {
    if (kIsWeb || _subscription != null) return;

    _subscription = Connectivity().onConnectivityChanged.listen(_onChanged);
    check();
  }

  /// Asks again; for changes missed while in the background.
  static Future<void> check() async {
    if (_subscription == null) return;
    _onChanged(await Connectivity().checkConnectivity());
  }

  static void _onChanged(List<ConnectivityResult> results) {
    _timer?.cancel();
    if (_isConnected(results)) {
      _update(isOffline: false);
    } else if (!_isOffline) {
      _timer = Timer(_settling, () async {
        final results = await Connectivity().checkConnectivity();
        if (!_isConnected(results)) _update(isOffline: true);
      });
    }
  }

  static bool _isConnected(List<ConnectivityResult> results) =>
      results.any((element) => element != ConnectivityResult.none);

  static void _update({required bool isOffline}) {
    if (isOffline == _isOffline) return;

    _isOffline = isOffline;
    isBannerShown.value = isOffline;
    if (!isOffline) {
      ToastHelper.success(NavigationService.context.tr(AppStrings.backOnline));
    }
  }
}
