// Package imports:
import 'package:upgrader/upgrader.dart';

// Project imports:
import '../imports.dart';

/// A store version newer than the installed one.
class AppUpdate {
  final String installedVersion;
  final String storeVersion;
  final String storeUrl;
  final String? releaseNotes;

  const AppUpdate({
    required this.installedVersion,
    required this.storeVersion,
    required this.storeUrl,
    this.releaseNotes,
  });
}

class AppUpdateService {
  static const Duration _timeout = Duration(seconds: 4);

  /// Null when the app is up to date, or the store can't be reached in time.
  static Future<AppUpdate?> check() async {
    final Upgrader upgrader = Upgrader(durationUntilAlertAgain: Duration.zero);
    try {
      await upgrader.initialize().timeout(_timeout);

      final String storeUrl = upgrader.currentAppStoreListingURL ?? '';
      if (storeUrl.isEmpty || !upgrader.isUpdateAvailable()) return null;

      return AppUpdate(
        installedVersion: upgrader.currentInstalledVersion ?? '',
        storeVersion: upgrader.currentAppStoreVersion ?? '',
        storeUrl: storeUrl,
        releaseNotes: upgrader.releaseNotes?.trim(),
      );
    } catch (_) {
      return null;
    } finally {
      upgrader.dispose();
    }
  }

  static Future<bool> openStore(AppUpdate update) async {
    try {
      return await launchUrl(
        Uri.parse(update.storeUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
