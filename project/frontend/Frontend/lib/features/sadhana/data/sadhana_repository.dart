import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_response.dart';
import '../domain/sadhana_models.dart';
import 'mock_sadhna_repository.dart';
import 'sadhana_dtos.dart';

/// Paginated wrapper for Sadhana history.
class SadhanaHistoryPage {
  const SadhanaHistoryPage({
    required this.entries,
    required this.meta,
  });

  final List<SadhanaEntry> entries;
  final PaginationMeta meta;
}

/// Repository contract matching the Sadhana module in `openapi.yaml` (v0.2.0).
///
/// NOTE: There is intentionally NO delete method — historical Sadhana entries
/// can never be deleted.
abstract interface class SadhanaRepository {
  /// `GET /sadhana/activities`
  Future<SadhanaResult<List<SadhanaActivityDefinition>>> fetchActivities();

  /// `GET /sadhana/me/current-week`
  Future<SadhanaResult<SadhanaWeek>> fetchCurrentWeek();

  /// `GET /sadhana/me/weeks/{weekStartDate}`
  Future<SadhanaResult<SadhanaWeek>> fetchWeek(DateTime weekStartDate);

  /// `POST /sadhana/me/entries`
  Future<SadhanaResult<SadhanaEntry>> createEntry(
    SadhanaEntryCreateRequestDto request,
  );

  /// `PATCH /sadhana/me/entries/{id}`
  Future<SadhanaResult<SadhanaEntry>> correctEntry(
    String entryId,
    SadhanaEntryCorrectRequestDto request,
  );

  /// `GET /sadhana/me/history`
  Future<SadhanaResult<SadhanaHistoryPage>> fetchHistory({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  });

  /// `GET /sadhana/me/score-summary`
  Future<SadhanaResult<SadhanaScoreSummary>> fetchScoreSummary();

  /// `GET /sadhana/me/entries/{id}/audit-history`
  ///
  /// `x-proposed: true` in `openapi.yaml` v0.2.0 — read-only mock until team
  /// approves the endpoint.
  Future<SadhanaResult<List<SadhanaAuditItem>>> fetchEntryAuditHistory(
    String entryId,
  );
}

final sadhanaRepositoryProvider = Provider<SadhanaRepository>((ref) {
  return MockSadhanaRepository();
});
