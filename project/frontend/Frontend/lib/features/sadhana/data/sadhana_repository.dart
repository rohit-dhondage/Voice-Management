import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/dio_client.dart';
import '../domain/sadhana_models.dart';
import 'dio_sadhana_repository.dart';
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

/// Repository contract matching the Sadhana module in `openapi.yaml` (v0.4.0).
///
/// NOTE: There is intentionally NO delete method — historical Sadhana entries
/// can never be deleted.
abstract interface class SadhanaRepository {
  /// `GET /sadhana/activities`
  Future<SadhanaResult<List<SadhanaActivityDefinition>>> fetchActivities({
    String? groupId,
  });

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

  /// `GET /sadhana/me/stats` (`x-proposed: true` — gated by `FeatureFlags.sadhanaStats`).
  Future<SadhanaResult<SadhanaStats?>> fetchStats({String? month});

  /// `GET /sadhana/me/entries/{id}/audit-history`
  /// (`x-proposed: true` — gated by `FeatureFlags.sadhanaAuditHistory`).
  Future<SadhanaResult<List<SadhanaAuditItem>>> fetchEntryAuditHistory(
    String entryId,
  );
}

final sadhanaRepositoryProvider = Provider<SadhanaRepository>((ref) {
  if (AppEnv.useMock) {
    return MockSadhanaRepository();
  }
  return DioSadhanaRepository(ref.watch(dioProvider));
});
