import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/counsellor/data/counsellor_repository.dart';
import 'package:sadhna_tracker/features/counsellor/domain/counsellor_models.dart';
import 'package:sadhna_tracker/features/counsellor/presentation/counsellor_change_pending_section.dart';
import 'package:sadhna_tracker/shared/models/decision_request.dart';

class _FakeCounsellorRepo implements CounsellorRepository {
  _FakeCounsellorRepo(this.pending);

  final List<ApiCounsellorChangeRequest> pending;

  @override
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>>
      fetchPendingForReview({int page = 0, int size = 20}) async =>
          CounsellorSuccess<List<ApiCounsellorChangeRequest>>(pending);

  @override
  Future<CounsellorResult<ApiCounsellorChangeRequest>> decideChangeRequest(
    String requestId,
    DecisionRequestDto decision,
  ) =>
      throw UnimplementedError();

  @override
  Future<CounsellorResult<ApiCounsellorChangeRequest>> createChangeRequest({
    required String requestedCounsellorId,
    String? reason,
  }) =>
      throw UnimplementedError();

  @override
  Future<CounsellorResult<List<CounsellorSummary>>> fetchAvailable({
    String? centreId,
    int page = 0,
    int size = 50,
  }) =>
      throw UnimplementedError();

  @override
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>> fetchMyRequests({
    int page = 0,
    int size = 20,
  }) =>
      throw UnimplementedError();

  @override
  Future<CounsellorResult<void>> withdrawChangeRequest(String requestId) =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
    'only current assigned counsellor sees Approve/Reject; other preacher sees read-only lock',
    (tester) async {
      final req = ApiCounsellorChangeRequest(
        id: 'ccr-1',
        devoteeId: 'dev-1',
        currentCounsellorId: 'preacher-assigned',
        requestedCounsellorId: 'preacher-other',
        requestedCounsellorName: 'HG Other Pr',
        status: 'PENDING',
        createdAt: DateTime.utc(2026, 12, 25),
      );

      // Case 1: Different preacher cannot approve/reject.
      final otherContainer = ProviderContainer(
        overrides: [
          counsellorRepositoryProvider
              .overrideWithValue(_FakeCounsellorRepo([req])),
        ],
      );
      addTearDown(otherContainer.dispose);
      otherContainer.read(sessionControllerProvider.notifier).completeSignIn(
            user: const SessionUser(
              id: 'preacher-different',
              uniqueId: 'GGD-00009',
              fullName: 'Other Preacher',
              role: UserRole.preacher,
              accountStatus: AccountStatus.active,
              residenceStatus: ResidenceStatus.activeResident,
              centreName: 'GGD VOICE',
              groupName: 'Yudhishtir',
            ),
            accessToken: 't',
            refreshToken: 'r',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: otherContainer,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: CounsellorChangePendingSection()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Only current assigned counsellor can decide'),
        findsOneWidget,
      );
      expect(find.text('Approve'), findsNothing);
      expect(find.text('Reject'), findsNothing);

      // Case 2: Current assigned counsellor sees Approve & Reject.
      final assignedContainer = ProviderContainer(
        overrides: [
          counsellorRepositoryProvider
              .overrideWithValue(_FakeCounsellorRepo([req])),
        ],
      );
      addTearDown(assignedContainer.dispose);
      assignedContainer.read(sessionControllerProvider.notifier).completeSignIn(
            user: const SessionUser(
              id: 'preacher-assigned',
              uniqueId: 'GGD-00003',
              fullName: 'Assigned Counsellor',
              role: UserRole.preacher,
              accountStatus: AccountStatus.active,
              residenceStatus: ResidenceStatus.activeResident,
              centreName: 'GGD VOICE',
              groupName: 'Yudhishtir',
            ),
            accessToken: 't',
            refreshToken: 'r',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: assignedContainer,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: CounsellorChangePendingSection()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Approve'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
