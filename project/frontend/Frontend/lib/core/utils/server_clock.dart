import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks the offset between `GET /app/config`'s `serverTimeUtc` and the
/// device clock so lock/deadline logic never trusts a skewed device clock.
class ServerClock {
  ServerClock({
    this._offset = Duration.zero,
    DateTime Function()? deviceNowUtc,
  }) : _deviceNowUtc = deviceNowUtc ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  final Duration _offset;
  final DateTime Function() _deviceNowUtc;

  /// Current estimated UTC time anchored to the server clock.
  DateTime nowUtc() => _deviceNowUtc().toUtc().add(_offset);

  /// Computes a new [ServerClock] calibrated to [serverTimeUtc].
  static ServerClock calibratedTo(
    DateTime serverTimeUtc, {
    DateTime Function()? deviceNowUtc,
  }) {
    final nowFn = deviceNowUtc ?? _defaultNowUtc;
    final offset = serverTimeUtc.toUtc().difference(nowFn().toUtc());
    return ServerClock(offset: offset, deviceNowUtc: nowFn);
  }
}

/// Riverpod notifier holding the active [ServerClock]. Updated whenever
/// `GET /app/config` succeeds.
class ServerClockController extends Notifier<ServerClock> {
  @override
  ServerClock build() => ServerClock();

  void syncFromServerUtc(DateTime serverTimeUtc) {
    state = ServerClock.calibratedTo(serverTimeUtc);
  }

  void setForTest(ServerClock clock) {
    state = clock;
  }
}

final serverClockProvider =
    NotifierProvider<ServerClockController, ServerClock>(
  ServerClockController.new,
);
