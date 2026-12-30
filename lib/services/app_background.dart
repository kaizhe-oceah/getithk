// Project imports:
import '../imports.dart';

/// Whether the app is, or just was, in the background: the system freezes it
/// there and drops its connections, so calls made around then fail through no
/// fault of the network's.
class AppBackground {
  /// How long after coming back the connection may still be settling.
  static const Duration _settling = Duration(seconds: 10);

  static Completer<void>? _away;
  static DateTime? _resumedAt;

  static void enter() => _away ??= Completer<void>();

  static void leave() {
    if (_away == null) return;
    _resumedAt = DateTime.now();
    _away?.complete();
    _away = null;
  }

  /// Once the app's in front; at once if it is already.
  static Future<void> untilResumed() async => _away?.future;

  /// Whether a call made at [start] and over now was caught by it.
  static bool interrupted(DateTime start) {
    final DateTime? resumedAt = _resumedAt;
    return _away != null ||
        (resumedAt != null && start.isBefore(resumedAt.add(_settling)));
  }
}
