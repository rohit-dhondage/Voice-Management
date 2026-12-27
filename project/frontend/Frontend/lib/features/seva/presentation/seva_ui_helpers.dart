import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/seva_dtos.dart';
import '../domain/seva_models.dart';
import 'seva_controller.dart';

final DateFormat _cardDateFmt = DateFormat('EEE d MMM');
final DateFormat _dayTitleFmt = DateFormat('EEEE, d MMM');

/// Returns `"Mon 21 Dec"` for concise list cards.
String formatSevaCardDate(DateTime date) => _cardDateFmt.format(date);

/// Returns `"Monday, 21 Dec"` for Day Detail headers.
String formatSevaDayTitle(DateTime date) => _dayTitleFmt.format(date);

/// Checks whether [date] falls inside the currently loaded [roster] week.
bool isDateInLoadedRoster(DateTime date, WeeklySevaRosterData? roster) {
  if (roster == null) return false;
  final normDate = DateTime(date.year, date.month, date.day);
  final normStart = AppDateTimeUtils.weekStartMonday(roster.weekStartDate);
  final normEnd = normStart.add(const Duration(days: 6));
  return !normDate.isBefore(normStart) && !normDate.isAfter(normEnd);
}

/// Returns roster cells for [date] strictly from `WeeklySevaRosterData.cells`
/// (preserving server order and server-authoritative `vacantCount`).
/// Returns `null` when that date's roster week is not loaded.
List<WeeklySevaRosterCell>? cellsForDate({
  required DateTime date,
  required WeeklySevaRosterData? roster,
}) {
  if (!isDateInLoadedRoster(date, roster)) return null;
  return roster!.cells
      .where(
        (c) =>
            c.date.year == date.year &&
            c.date.month == date.month &&
            c.date.day == date.day,
      )
      .toList(growable: false);
}

/// Builds non-colour calendar markers strictly from `WeeklySevaRosterData.cells`
/// using the server-authoritative `cell.vacantCount` (never recomputed client-side).
Map<String, AppCalendarDayMarker> buildSevaCalendarMarkers({
  required BuildContext context,
  required WeeklySevaRosterData? roster,
}) {
  if (roster == null) return const <String, AppCalendarDayMarker>{};

  final accents = context.accentColors;
  final muted = context.colorScheme.onSurfaceVariant;
  final markers = <String, AppCalendarDayMarker>{};
  final start = AppDateTimeUtils.weekStartMonday(roster.weekStartDate);

  for (var i = 0; i < 7; i++) {
    final date = start.add(Duration(days: i));
    final key = AppDateTimeUtils.formatDateForApi(date);
    final dayCells = cellsForDate(date: date, roster: roster);
    if (dayCells == null) continue;

    if (dayCells.isEmpty) {
      markers[key] = AppCalendarDayMarker(
        icon: Icons.remove_rounded,
        color: muted,
        label: 'no Seva scheduled',
      );
      continue;
    }

    var totalOpen = 0;
    for (final cell in dayCells) {
      totalOpen += cell.vacantCount;
    }

    if (totalOpen > 0) {
      markers[key] = AppCalendarDayMarker(
        icon: Icons.add_circle_outline,
        color: accents.blue.foreground,
        label: '$totalOpen open slot${totalOpen == 1 ? '' : 's'}',
      );
    } else {
      markers[key] = AppCalendarDayMarker(
        icon: Icons.check_circle_outline,
        color: accents.green.foreground,
        label: 'fully filled',
      );
    }
  }
  return markers;
}

/// Status chip styling for the merged 9-value `SevaAssignmentDataStatus`.
(AppStatusTone, IconData) sevaAssignmentDataChipStyle(
  SevaAssignmentDataStatus status,
) =>
    switch (status) {
      SevaAssignmentDataStatus.assigned => (
          AppStatusTone.info,
          Icons.event_available_outlined,
        ),
      SevaAssignmentDataStatus.notReported => (
          AppStatusTone.neutral,
          Icons.help_outline,
        ),
      SevaAssignmentDataStatus.awaitingVerification => (
          AppStatusTone.warning,
          Icons.hourglass_top_outlined,
        ),
      SevaAssignmentDataStatus.verified => (
          AppStatusTone.success,
          Icons.verified_outlined,
        ),
      SevaAssignmentDataStatus.rejected => (
          AppStatusTone.error,
          Icons.error_outline,
        ),
      SevaAssignmentDataStatus.lateAwaitingVerification => (
          AppStatusTone.warning,
          Icons.schedule_outlined,
        ),
      SevaAssignmentDataStatus.lateVerified => (
          AppStatusTone.success,
          Icons.verified_outlined,
        ),
      SevaAssignmentDataStatus.lateRejected => (
          AppStatusTone.error,
          Icons.error_outline,
        ),
      SevaAssignmentDataStatus.released => (
          AppStatusTone.neutral,
          Icons.swap_horiz_outlined,
        ),
    };

(AppStatusTone, IconData) sevaVerificationChipStyle(
  SevaVerificationStatus status,
) =>
    switch (status) {
      SevaVerificationStatus.notReported => (
          AppStatusTone.neutral,
          Icons.help_outline,
        ),
      SevaVerificationStatus.awaitingVerification => (
          AppStatusTone.warning,
          Icons.hourglass_top_outlined,
        ),
      SevaVerificationStatus.verified => (
          AppStatusTone.success,
          Icons.verified_outlined,
        ),
      SevaVerificationStatus.rejected => (
          AppStatusTone.error,
          Icons.error_outline,
        ),
      SevaVerificationStatus.lateAwaitingVerification => (
          AppStatusTone.warning,
          Icons.schedule_outlined,
        ),
      SevaVerificationStatus.lateVerified => (
          AppStatusTone.success,
          Icons.verified_outlined,
        ),
      SevaVerificationStatus.lateRejected => (
          AppStatusTone.error,
          Icons.error_outline,
        ),
    };

(AppStatusTone, IconData) sevaReplacementChipStyle(
  SevaReplacementStatus status,
) =>
    switch (status) {
      SevaReplacementStatus.pending => (
          AppStatusTone.warning,
          Icons.hourglass_top_outlined,
        ),
      SevaReplacementStatus.accepted => (
          AppStatusTone.success,
          Icons.check_circle_outline,
        ),
      SevaReplacementStatus.rejected => (
          AppStatusTone.error,
          Icons.cancel_outlined,
        ),
      SevaReplacementStatus.cancelled ||
      SevaReplacementStatus.closed ||
      SevaReplacementStatus.expired => (
          AppStatusTone.neutral,
          Icons.remove_circle_outline,
        ),
    };

/// Consistent status banner for IM / Temporarily Inactive / Non-resident / On Break.
class SevaStatusBanner extends StatelessWidget {
  const SevaStatusBanner({
    super.key,
    required this.chipLabel,
    required this.tone,
    required this.icon,
    required this.message,
  });

  final String chipLabel;
  final AppStatusTone tone;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;
    final accent = switch (tone) {
      AppStatusTone.warning => context.accentColors.orange,
      AppStatusTone.info => context.accentColors.blue,
      AppStatusTone.error => null,
      AppStatusTone.success => context.accentColors.green,
      AppStatusTone.neutral => null,
    };

    return AppBentoCard(
      accent: accent,
      borderColor: tone == AppStatusTone.error
          ? context.colorScheme.error.withValues(alpha: 0.4)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppStatusChip(label: chipLabel, tone: tone, icon: icon),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: context.textTheme.bodyMedium?.copyWith(
              color: tone == AppStatusTone.warning
                  ? semanticColors.onWarningContainer
                  : context.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small icon + wrapped text row used on detail pages.
class SevaMetadataRow extends StatelessWidget {
  const SevaMetadataRow({
    super.key,
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: context.colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows the server-authoritative week status banner when `FeatureFlags.sevaWeekStatus`
/// is enabled and status data has loaded; otherwise renders nothing.
class SevaWeekStatusBanner extends StatelessWidget {
  const SevaWeekStatusBanner({
    super.key,
    required this.weekStatus,
  });

  final SevaWeekStatusData? weekStatus;

  @override
  Widget build(BuildContext context) {
    final status = weekStatus;
    if (status == null) return const SizedBox.shrink();

    final (tone, icon, message) = switch (status.status) {
      SevaWeekStatus.upcoming => (
          AppStatusTone.neutral,
          Icons.schedule_outlined,
          'Booking opens ${AppDateTimeUtils.formatDeadlineIst(status.opensAtUtc)}.',
        ),
      SevaWeekStatus.requestsOpen => (
          AppStatusTone.success,
          Icons.lock_open_outlined,
          'Direct booking open. Week closes ${AppDateTimeUtils.formatDeadlineIst(status.locksAtUtc)}.',
        ),
      SevaWeekStatus.ongoing => (
          AppStatusTone.info,
          Icons.event_available_outlined,
          'Week in progress. Locks ${AppDateTimeUtils.formatDeadlineIst(status.locksAtUtc)}.',
        ),
      SevaWeekStatus.locked => (
          AppStatusTone.warning,
          Icons.lock_outline,
          'Roster locked as of ${AppDateTimeUtils.formatDeadlineIst(status.locksAtUtc)}. Completion reporting stays open.',
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SevaStatusBanner(
        chipLabel: status.status.label,
        tone: tone,
        icon: icon,
        message: message,
      ),
    );
  }
}

/// Opens the Report Completion / Resubmit after Rejection bottom sheet.
Future<void> showSevaCompletionSheet({
  required BuildContext context,
  required SevaAssignmentData assignment,
  required bool isResubmission,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CompletionSheet(
      assignment: assignment,
      isResubmission: isResubmission,
    ),
  );
}

class _CompletionSheet extends ConsumerStatefulWidget {
  const _CompletionSheet({
    required this.assignment,
    required this.isResubmission,
  });

  final SevaAssignmentData assignment;
  final bool isResubmission;

  @override
  ConsumerState<_CompletionSheet> createState() => _CompletionSheetState();
}

class _CompletionSheetState extends ConsumerState<_CompletionSheet> {
  final TextEditingController _remarksController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await ref
        .read(sevaControllerProvider.notifier)
        .reportCompletion(
          widget.assignment.id,
          SevaCompletionReportRequestDto(
            completed: true,
            remarks: _remarksController.text.trim().isEmpty
                ? null
                : _remarksController.text.trim(),
          ),
        );

    if (!mounted) return;
    switch (result) {
      case SevaSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isResubmission
                  ? 'Completion report resubmitted for IM verification.'
                  : 'Seva completion reported for IM verification.',
            ),
          ),
        );
      case SevaError(:final failure):
        setState(() {
          _submitting = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final catItem = ref
        .watch(sevaControllerProvider)
        .catalogueItemById(widget.assignment.sevaId);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.isResubmission
                    ? 'Resubmit Seva Completion'
                    : 'Report Seva Completion',
                style: context.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${widget.assignment.sevaName} • ${formatSevaDayTitle(widget.assignment.assignmentDate)}',
                style: context.textTheme.bodySmall,
              ),
              if (catItem?.offeringWindow != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Reporting during ${catItem!.offeringWindow!.displayRangeIst} notifies all active residents immediately (at most once per assignment, even if resubmitted after rejection). Reports outside this window are saved without broadcasting.',
                  style: context.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _remarksController,
                label: 'Remarks (Optional)',
                hintText: 'Share a brief note about completing this Seva',
                maxLines: 3,
                maxLength: 500,
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _error!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: widget.isResubmission
                    ? 'Resubmit Completion'
                    : 'Confirm Completion',
                icon: Icons.check_circle_outline,
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
