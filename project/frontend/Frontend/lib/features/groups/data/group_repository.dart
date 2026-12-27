import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/dio_client.dart';
import '../domain/group_models.dart';

/// Repository contract matching the Groups tag in `openapi.yaml` (v0.4.0).
abstract interface class GroupRepository {
  /// `GET /groups` (public)
  Future<GroupResult<List<GroupSummary>>> fetchGroups();
}

/// Deterministic mock implementation used when `USE_MOCK=true`.
class MockGroupRepository implements GroupRepository {
  MockGroupRepository({
    this.simulatedDelay = Duration.zero,
  });

  final Duration simulatedDelay;

  static const List<GroupSummary> _seed = <GroupSummary>[
    GroupSummary(id: 'grp-nakula', name: 'Nakula'),
    GroupSummary(id: 'grp-arjuna', name: 'Arjuna'),
    GroupSummary(id: 'grp-bhima', name: 'Bhima'),
    GroupSummary(id: 'grp-yudhishtir', name: 'Yudhishtir'),
  ];

  @override
  Future<GroupResult<List<GroupSummary>>> fetchGroups() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    return const GroupSuccess<List<GroupSummary>>(_seed);
  }
}

/// Real Dio implementation calling `/api/v1/groups`.
class DioGroupRepository implements GroupRepository {
  DioGroupRepository(this._dio);

  final Dio _dio;

  @override
  Future<GroupResult<List<GroupSummary>>> fetchGroups() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/groups');
      final body = response.data;
      if (body == null) {
        return const GroupError<List<GroupSummary>>(
          ServerFailure(message: 'Empty response from groups endpoint.'),
        );
      }
      final wrapped = ApiResponse<List<GroupSummary>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(GroupSummary.fromJson)
            .toList(growable: false),
      );
      return GroupSuccess<List<GroupSummary>>(wrapped.data);
    } on DioException catch (err) {
      return GroupError<List<GroupSummary>>(AppFailure.fromDioException(err));
    } catch (_) {
      return const GroupError<List<GroupSummary>>(UnexpectedFailure());
    }
  }
}

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  if (AppEnv.useMock) {
    return MockGroupRepository();
  }
  return DioGroupRepository(ref.watch(dioProvider));
});

/// Convenience provider for the Sadhana groups list.
final groupsListProvider = FutureProvider<List<GroupSummary>>((ref) async {
  final result = await ref.watch(groupRepositoryProvider).fetchGroups();
  return switch (result) {
    GroupSuccess(:final value) => value,
    GroupError(:final failure) => throw failure,
  };
});
