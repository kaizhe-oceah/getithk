// Package imports:
import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';

// Dart imports:
import 'dart:convert';

/// A value or percentage ("12000.500000") in millionths, so nothing is
/// rounded right at a limit.
BigInt upgradeMicro(Object? value) {
  final Match? match = RegExp(
    r'^(\d+)(?:\.(\d*))?$',
  ).firstMatch('${value ?? ''}'.trim());
  if (match == null) return BigInt.zero;

  final String fraction = (match.group(2) ?? '')
      .padRight(6, '0')
      .substring(0, 6);
  return BigInt.parse('${match.group(1)}$fraction');
}

double upgradeAmount(Object? value) => upgradeMicro(value).toDouble() / 1e6;

/// "47.5", "0.02", "<0.01": a percentage with two decimals at most.
String formatUpgradePercent(double percent) => percent > 0 && percent < 0.01
    ? '<0.01'
    : NumberFormat('0.##').format(percent);

/// The chance the app shows: cards' value × (100 − edge) ÷ target's value.
class UpgradeChance {
  /// In millionths of a percent: 47500000 is 47.5%.
  final BigInt value;
  final bool isTooLow;
  final bool isTooHigh;
  final String _min;
  final String _max;

  const UpgradeChance._(
    this.value,
    this.isTooLow,
    this.isTooHigh,
    this._min,
    this._max,
  );

  bool get isInRange => !isTooLow && !isTooHigh;

  double get percent => (value.toDouble() / 1e6).clamp(0, 100).toDouble();

  String get text => '${formatUpgradePercent(percent)}%';

  /// For a list: the chance, or the limit it's past.
  String get label {
    if (isTooLow) return '<${formatUpgradePercent(upgradeAmount(_min))}%';
    if (isTooHigh) return '>${formatUpgradePercent(upgradeAmount(_max))}%';
    return text;
  }

  /// Null without cards or a target.
  static UpgradeChance? of({
    required BigInt input,
    required BigInt target,
    required String edge,
    required String min,
    required String max,
  }) {
    if (input <= BigInt.zero || target <= BigInt.zero) return null;

    final BigInt weighted =
        input * (BigInt.from(100000000) - upgradeMicro(edge));
    return UpgradeChance._(
      weighted ~/ target,
      weighted < upgradeMicro(min) * target,
      weighted > upgradeMicro(max) * target,
      min,
      max,
    );
  }
}

/// The roll both seeds and the nonce give: an upgrade won if it's under
/// its threshold. The seeds are plain text, not hex to decode.
int upgradeRoll(String serverSeed, String clientSeed, int nonce) {
  final List<int> bytes = Hmac(
    sha256,
    utf8.encode(serverSeed),
  ).convert(utf8.encode('$clientSeed:$nonce:0')).bytes;
  return (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];
}

bool upgradeSeedMatches(String serverSeed, String serverSeedHash) =>
    sha256.convert(utf8.encode(serverSeed)).toString() == serverSeedHash;
