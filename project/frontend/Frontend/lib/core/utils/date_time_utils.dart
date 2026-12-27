import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

/// Central date & time utility for the entire application.
///
/// Rules:
/// - Backend sends dates as `YYYY-MM-DD` and timestamps as ISO 8601 UTC.
/// - All business deadlines (Sadhana week lock, daily card submission, Seva
///   offering notification windows) operate strictly in IST (`Asia/Kolkata`,
///   fixed UTC+05:30 with no daylight saving time).
/// - Weekly cycles always run Monday to Sunday.
/// - Never format dates or times ad hoc inside screens or widgets.
abstract final class AppDateTimeUtils {
  /// Fixed UTC offset for IST (`Asia/Kolkata`).
  static const Duration istOffset = Duration(hours: 5, minutes: 30);

  static const String istLabel = 'IST';

  static final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _apiMonthFormat = DateFormat('yyyy-MM');
  static final DateFormat _friendlyDateFormat = DateFormat('d MMM yyyy');
  static final DateFormat _shortDateFormat = DateFormat('d MMM');
  static final DateFormat _dayAndShortDateFormat = DateFormat('EEE, d MMM');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');
  static final DateFormat _time12Format = DateFormat('h:mm a');
  static final DateFormat _time24Format = DateFormat('HH:mm');
  static final DateFormat _dayDateTimeFormat =
      DateFormat('EEE, d MMM, h:mm a');

  /// Parses an ISO 8601 timestamp string from the API into UTC [DateTime].
  static DateTime parseUtcTimestamp(String isoString) {
    return DateTime.parse(isoString).toUtc();
  }

  /// Parses a `YYYY-MM-DD` API date into a calendar-only [DateTime] (local midnight).
  static DateTime parseApiDate(String dateString) {
    final parts = dateString.split('-');
    if (parts.length != 3) {
      throw FormatException('Expected YYYY-MM-DD date string, got $dateString');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Serialises a [DateTime] as an ISO 8601 UTC timestamp string.
  static String toIsoUtc(DateTime dateTime) => dateTime.toUtc().toIso8601String();

  /// Formats a calendar date as `YYYY-MM-DD` for API requests.
  static String formatDateForApi(DateTime date) => _apiDateFormat.format(date);

  /// Formats a month as `YYYY-MM` for leaderboard API queries.
  static String formatMonthForApi(DateTime date) => _apiMonthFormat.format(date);

  /// Converts a [DateTime] instant to wall-clock components representing IST.
  ///
  /// The returned [DateTime] is marked UTC purely so its fields (`year`,
  /// `month`, `day`, `hour`, `minute`, `weekday`) hold exact IST wall-clock
  /// values regardless of the device's local timezone.
  static DateTime toIstWallClock(DateTime instant) {
    return instant.toUtc().add(istOffset);
  }

  /// Current wall-clock date/time in IST.
  static DateTime nowIstWallClock() => toIstWallClock(DateTime.now());

  /// Current calendar date in IST (time zeroed out).
  static DateTime todayIstDate() {
    final now = nowIstWallClock();
    return DateTime(now.year, now.month, now.day);
  }

  /// Constructs a true UTC [DateTime] from IST wall-clock components.
  static DateTime istComponentsToUtc({
    required int year,
    required int month,
    required int day,
    int hour = 0,
    int minute = 0,
    int second = 0,
  }) {
    final asUtc = DateTime.utc(year, month, day, hour, minute, second);
    return asUtc.subtract(istOffset);
  }

  /// Returns `19 Dec 2026`.
  static String formatDateFriendly(DateTime date) =>
      _friendlyDateFormat.format(date);

  /// Returns `19 Dec`.
  static String formatDateShort(DateTime date) => _shortDateFormat.format(date);

  /// Returns `Sat, 19 Dec`.
  static String formatDayAndShortDate(DateTime date) =>
      _dayAndShortDateFormat.format(date);

  /// Returns `December 2026`.
  static String formatMonthFriendly(DateTime date) =>
      _monthYearFormat.format(date);

  /// Returns `5:30 AM IST`.
  static String formatTimeIst(DateTime instant) {
    final ist = toIstWallClock(instant);
    return '${_time12Format.format(ist)} $istLabel';
  }

  /// Returns `19 Dec 2026, 5:30 AM IST`.
  static String formatDateTimeIst(DateTime instant) {
    final ist = toIstWallClock(instant);
    return '${_friendlyDateFormat.format(ist)}, '
        '${_time12Format.format(ist)} $istLabel';
  }

  /// Returns `Mon, 21 Dec, 11:59 PM IST` for deadlines.
  static String formatDeadlineIst(DateTime instant) {
    final ist = toIstWallClock(instant);
    return '${_dayDateTimeFormat.format(ist)} $istLabel';
  }

  /// Returns `HH:mm` (24-hour) for API `TIME` activity fields.
  static String formatTimeOfDayForApi(TimeOfDay time) {
    final dummy = DateTime(2000, 1, 1, time.hour, time.minute);
    return _time24Format.format(dummy);
  }

  /// Returns `5:00 AM` for displaying a [TimeOfDay].
  static String formatTimeOfDayFriendly(TimeOfDay time) {
    final dummy = DateTime(2000, 1, 1, time.hour, time.minute);
    return _time12Format.format(dummy);
  }

  /// Returns the Monday (start of week) for any calendar date.
  static DateTime weekStartMonday(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final daysFromMonday = normalized.weekday - DateTime.monday;
    return normalized.subtract(Duration(days: daysFromMonday));
  }

  /// Returns the Sunday (end of week) for any calendar date.
  static DateTime weekEndSunday(DateTime date) {
    final monday = weekStartMonday(date);
    return monday.add(const Duration(days: 6));
  }

  /// Returns `14 Dec – 20 Dec 2026` (or `28 Dec 2026 – 3 Jan 2027` across years).
  static String formatWeekRange(DateTime weekStartDate) {
    final start = weekStartMonday(weekStartDate);
    final end = start.add(const Duration(days: 6));
    if (start.year == end.year) {
      return '${_shortDateFormat.format(start)} – ${_friendlyDateFormat.format(end)}';
    }
    return '${_friendlyDateFormat.format(start)} – ${_friendlyDateFormat.format(end)}';
  }

  /// Returns the exclusive UTC instant when a Sadhana week permanently locks:
  /// **Tuesday 00:00:00 IST (exclusive)** immediately following that week's
  /// Sunday (`Monday 11:59:59 PM IST` is the last editable second).
  static DateTime sadhanaLockDeadlineUtc(DateTime weekStartDate) {
    final start = weekStartMonday(weekStartDate);
    final lockDay = start.add(const Duration(days: 8));
    return istComponentsToUtc(
      year: lockDay.year,
      month: lockDay.month,
      day: lockDay.day,
      hour: 0,
      minute: 0,
      second: 0,
    );
  }

  /// Checks whether [nowUtc] is at or past the exclusive Sadhana lock deadline
  /// (**Tuesday 00:00:00 IST**) for the week containing [weekStartDate].
  /// UI uses this for display only — the backend remains authoritative.
  static bool isPastSadhanaLock(DateTime nowUtc, DateTime weekStartDate) {
    return !nowUtc.toUtc().isBefore(sadhanaLockDeadlineUtc(weekStartDate));
  }

  /// Returns a concise remaining-time label until [deadlineUtc] (IST-based).
  /// Returns `'Closed'` if the deadline has passed.
  static String formatTimeRemaining(DateTime deadlineUtc, {DateTime? nowUtc}) {
    final now = (nowUtc ?? DateTime.now()).toUtc();
    final diff = deadlineUtc.toUtc().difference(now);
    if (diff.isNegative || diff == Duration.zero) {
      return 'Closed';
    }
    if (diff.inDays >= 1) {
      final hours = diff.inHours % 24;
      return '${diff.inDays}d ${hours}h left';
    }
    if (diff.inHours >= 1) {
      final minutes = diff.inMinutes % 60;
      return '${diff.inHours}h ${minutes}m left';
    }
    return '${diff.inMinutes.clamp(1, 59)}m left';
  }
}
