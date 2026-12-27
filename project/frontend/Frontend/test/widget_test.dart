import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/api_response.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/network/problem_detail.dart';
import 'package:sadhna_tracker/core/router/adaptive_shell.dart';
import 'package:sadhna_tracker/core/router/app_router.dart';
import 'package:sadhna_tracker/core/router/app_routes.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/core/utils/date_time_utils.dart';
import 'package:sadhna_tracker/core/utils/responsive.dart';
import 'package:sadhna_tracker/main.dart';
import 'package:sadhna_tracker/shared/widgets/widgets.dart';

void main() {
  group('AppDateTimeUtils', () {
    test('converts UTC timestamp to IST accurately', () {
      final utc = AppDateTimeUtils.parseUtcTimestamp('2026-12-19T18:30:00Z');
      final ist = AppDateTimeUtils.toIstWallClock(utc);

      expect(ist.year, 2026);
      expect(ist.month, 12);
      expect(ist.day, 20);
      expect(ist.hour, 0);
      expect(ist.minute, 0);
      expect(AppDateTimeUtils.formatTimeIst(utc), '12:00 AM IST');
    });

    test('computes Monday-Sunday week range correctly', () {
      final sunday = DateTime(2026, 12, 20);
      final monday = AppDateTimeUtils.weekStartMonday(sunday);
      final endSunday = AppDateTimeUtils.weekEndSunday(sunday);

      expect(monday, DateTime(2026, 12, 14));
      expect(endSunday, DateTime(2026, 12, 20));
      expect(
        AppDateTimeUtils.formatWeekRange(sunday),
        '14 Dec – 20 Dec 2026',
      );
    });

    test('computes exclusive Tuesday 00:00:00 IST Sadhana lock deadline', () {
      final weekStart = DateTime(2026, 12, 14);
      final lockUtc = AppDateTimeUtils.sadhanaLockDeadlineUtc(weekStart);

      // Tuesday 2026-12-22 00:00:00 IST == Monday 2026-12-21 18:30:00 UTC.
      expect(lockUtc, DateTime.utc(2026, 12, 21, 18, 30, 0));
      expect(
        AppDateTimeUtils.isPastSadhanaLock(
          DateTime.utc(2026, 12, 21, 18, 29, 59),
          weekStart,
        ),
        isFalse,
      );
      expect(
        AppDateTimeUtils.isPastSadhanaLock(
          DateTime.utc(2026, 12, 21, 18, 30, 0),
          weekStart,
        ),
        isTrue,
      );
    });

    test('formats API TimeOfDay as 24-hour HH:mm', () {
      expect(
        AppDateTimeUtils.formatTimeOfDayForApi(
          const TimeOfDay(hour: 4, minute: 5),
        ),
        '04:05',
      );
    });
  });

  group('API envelope & RFC 9457 error mapping', () {
    test('parses paginated ApiResponse<List<String>>', () {
      final response = ApiResponse<List<String>>.fromJson(
        <String, dynamic>{
          'success': true,
          'message': 'Records retrieved successfully',
          'data': <String>['a', 'b'],
          'meta': <String, dynamic>{
            'page': 0,
            'size': 20,
            'totalElements': 42,
            'totalPages': 3,
          },
        },
        (raw) => (raw! as List<dynamic>).cast<String>(),
      );

      expect(response.success, isTrue);
      expect(response.data, <String>['a', 'b']);
      expect(response.meta?.hasNextPage, isTrue);
      expect(response.meta?.totalPages, 3);
    });

    test('maps RFC 9457 ProblemDetail to typed AppFailure with field errors',
        () {
      final problem = ProblemDetail.fromJson(<String, dynamic>{
        'type': 'about:blank',
        'title': 'Validation Failed',
        'status': 400,
        'detail': 'The submitted request contains invalid data.',
        'instance': '/api/v1/sadhana/me/entries',
        'code': 'VALIDATION_ERROR',
        'errors': <Map<String, dynamic>>[
          <String, dynamic>{
            'field': 'entryDate',
            'message': 'Entry date is required',
          },
        ],
      });

      final failure = AppFailure.fromProblemDetail(problem);
      expect(failure, isA<ValidationFailure>());
      expect(failure.fieldErrors['entryDate'], 'Entry date is required');
      expect(failure.code, 'VALIDATION_ERROR');
    });

    test('maps 403 and 500 safely without exposing internals', () {
      final forbidden = AppFailure.fromProblemDetail(
        ProblemDetail.fromJson(<String, dynamic>{
          'type': 'about:blank',
          'title': 'Forbidden',
          'status': 403,
          'detail': 'You do not have permission to perform this action.',
        }),
      );
      final server = AppFailure.fromProblemDetail(
        ProblemDetail.fromJson(<String, dynamic>{
          'type': 'about:blank',
          'title': 'Internal Server Error',
          'status': 500,
          'detail': 'NullPointerException at Foo.java:42',
        }),
      );

      expect(forbidden, isA<ForbiddenFailure>());
      expect(server, isA<ServerFailure>());
      expect(server.message, isNot(contains('NullPointerException')));
    });
  });

  group('Responsive breakpoints & role destinations', () {
    test('maps compact, medium, and expanded widths correctly', () {
      expect(windowSizeForWidth(320), AppWindowSize.compact);
      expect(windowSizeForWidth(599), AppWindowSize.compact);
      expect(windowSizeForWidth(600), AppWindowSize.medium);
      expect(windowSizeForWidth(840), AppWindowSize.medium);
      expect(windowSizeForWidth(841), AppWindowSize.expanded);
    });

    test('exposes <= 5 destinations per role with proper access', () {
      final devotee = destinationsForRole(UserRole.devotee);
      final preacher = destinationsForRole(UserRole.preacher);
      final im = destinationsForRole(UserRole.devotee, isIm: true);

      expect(devotee.length, 4);
      expect(devotee.any((d) => d.branchIndex == AppRoutes.branchPreacher), isFalse);
      expect(devotee.any((d) => d.branchIndex == AppRoutes.branchIm), isFalse);

      expect(preacher.length, 5);
      expect(preacher.any((d) => d.branchIndex == AppRoutes.branchPreacher), isTrue);
      expect(preacher.any((d) => d.branchIndex == AppRoutes.branchIm), isFalse);

      expect(im.length, 5);
      expect(im.any((d) => d.branchIndex == AppRoutes.branchIm), isTrue);
      expect(im.any((d) => d.branchIndex == AppRoutes.branchPreacher), isFalse);
    });
  });

  group('Route guards (computeAppRedirect)', () {
    SessionUser makeUser(
      UserRole role,
      AccountStatus status, {
      bool isIm = false,
    }) =>
        SessionUser(
          id: 'u1',
          uniqueId: 'GGD-00001',
          fullName: 'Test User',
          role: role,
          isIm: isIm,
          accountStatus: status,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Nakula',
        );

    test('redirects unauthenticated users to /login', () {
      expect(
        computeAppRedirect(
          session: const UnauthenticatedSession(),
          location: AppRoutes.sadhanaPath,
        ),
        AppRoutes.loginPath,
      );
      expect(
        computeAppRedirect(
          session: const UnauthenticatedSession(),
          location: AppRoutes.registerPath,
        ),
        isNull,
      );
    });

    test('redirects pending/rejected users to /account-status', () {
      final pending = AuthenticatedSession(
        makeUser(UserRole.devotee, AccountStatus.pendingApproval),
      );
      expect(
        computeAppRedirect(session: pending, location: AppRoutes.sadhanaPath),
        AppRoutes.accountStatusPath,
      );
      expect(
        computeAppRedirect(
          session: pending,
          location: AppRoutes.accountStatusPath,
        ),
        isNull,
      );
    });

    test('blocks direct access to forbidden role paths', () {
      final devotee = AuthenticatedSession(
        makeUser(UserRole.devotee, AccountStatus.active),
      );
      final preacher = AuthenticatedSession(
        makeUser(UserRole.preacher, AccountStatus.active),
      );
      final im = AuthenticatedSession(
        makeUser(UserRole.devotee, AccountStatus.active, isIm: true),
      );

      expect(
        computeAppRedirect(session: devotee, location: AppRoutes.preacherPath),
        AppRoutes.sadhanaPath,
      );
      expect(
        computeAppRedirect(session: devotee, location: AppRoutes.imPath),
        AppRoutes.sadhanaPath,
      );
      expect(
        computeAppRedirect(session: preacher, location: AppRoutes.preacherPath),
        isNull,
      );
      expect(
        computeAppRedirect(session: preacher, location: AppRoutes.imPath),
        AppRoutes.sadhanaPath,
      );
      expect(
        computeAppRedirect(session: im, location: AppRoutes.imPath),
        isNull,
      );
      expect(
        computeAppRedirect(session: im, location: AppRoutes.preacherPath),
        AppRoutes.sadhanaPath,
      );
    });
  });

  group('SadhnaTrackerApp adaptive shell checks', () {
    testWidgets('compact 320 dp uses bottom NavigationBar and preserves tab state',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockIm();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(2.0),
              size: Size(320, 740),
            ),
            child: SadhnaTrackerApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppFloatingNavBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      // Switch to Seva, select Roster sub-section, leave to Profile, return.
      final sevaTab = find.descendant(
        of: find.byType(AppFloatingNavBar),
        matching: find.byTooltip('Seva roster and requests'),
      );
      final profileTab = find.descendant(
        of: find.byType(AppFloatingNavBar),
        matching: find.byTooltip('Profile and settings'),
      );
      await tester.tap(sevaTab);
      await tester.pumpAndSettle();
      final rosterTab = find.text('Roster');
      await tester.ensureVisible(rosterTab);
      await tester.pumpAndSettle();
      await tester.tap(rosterTab);
      await tester.pumpAndSettle();
      expect(find.byType(AppMonthCalendar), findsOneWidget);

      await tester.tap(profileTab);
      await tester.pumpAndSettle();
      await tester.tap(sevaTab);
      await tester.pumpAndSettle();

      expect(find.byType(AppMonthCalendar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('expanded 1000 dp uses extended NavigationRail and updates by role',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockDevotee();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadhnaTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(AppFloatingNavBar), findsNothing);

      // Switch Devotee -> Preacher -> IM
      container.read(sessionControllerProvider.notifier).useMockPreacher();
      await tester.pumpAndSettle();
      expect(find.text('Preacher'), findsOneWidget);
      expect(find.text('IM'), findsNothing);

      container.read(sessionControllerProvider.notifier).useMockIm();
      await tester.pumpAndSettle();
      expect(find.text('IM'), findsOneWidget);
      expect(find.text('Preacher'), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });

  group('Base widgets regression checks', () {
    testWidgets('AppPrimaryButton disables taps while loading', (tester) async {
      var tapCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AppPrimaryButton(
              label: 'Submit',
              isLoading: true,
              onPressed: () => tapCount++,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pump();
      expect(tapCount, 0);
    });

    testWidgets('showAppConfirmationDialog returns true/false properly',
        (tester) async {
      bool? lastResult;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => AppPrimaryButton(
                label: 'Open',
                onPressed: () async {
                  lastResult = await showAppConfirmationDialog(
                    context: context,
                    title: 'Confirm?',
                    message: 'Proceed with test action.',
                    confirmLabel: 'Yes',
                    cancelLabel: 'No',
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(lastResult, isTrue);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(lastResult, isFalse);
    });
  });
}
