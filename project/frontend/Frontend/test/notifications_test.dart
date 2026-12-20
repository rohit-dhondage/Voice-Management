import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/notifications/data/mock_notification_repository.dart';
import 'package:sadhna_tracker/features/notifications/data/notification_dtos.dart';
import 'package:sadhna_tracker/features/notifications/data/notification_repository.dart';
import 'package:sadhna_tracker/features/notifications/domain/notification_models.dart';
import 'package:sadhna_tracker/features/notifications/presentation/notifications_screen.dart';

void main() {
  group('MockNotificationRepository rules', () {
    late MockNotificationRepository repo;

    setUp(() {
      repo = MockNotificationRepository(simulatedDelay: Duration.zero);
    });

    test('paginates, tracks unread count, marks read/all, handles FCM token',
        () async {
      final page0 = await repo.fetchNotifications(page: 0, size: 2);
      expect(page0, isA<NotificationSuccess<NotificationPage>>());
      final p0 = (page0 as NotificationSuccess<NotificationPage>).value;
      expect(p0.items.length, 2);
      expect(p0.meta.hasNextPage, isTrue);

      final count0 = await repo.fetchUnreadCount();
      expect((count0 as NotificationSuccess<int>).value, 3);

      final readOne = await repo.markAsRead('notif-1');
      expect((readOne as NotificationSuccess<NotificationItem>).value.read, isTrue);
      final count1 = await repo.fetchUnreadCount();
      expect((count1 as NotificationSuccess<int>).value, 2);

      await repo.markAllAsRead();
      final count2 = await repo.fetchUnreadCount();
      expect((count2 as NotificationSuccess<int>).value, 0);

      final reg = await repo.registerFcmToken(
        const FcmTokenRequestDto(
          token: 'fcm-abc',
          platform: DevicePlatform.android,
        ),
      );
      expect(reg, isA<NotificationSuccess<void>>());

      final del = await repo.deleteFcmToken(
        const FcmTokenDeleteRequestDto(token: 'fcm-abc'),
      );
      expect(del, isA<NotificationSuccess<void>>());
    });
  });

  group('NotificationsScreen widget checks', () {
    testWidgets(
      'syncs live unread badge on tap and Mark all with zero overflow on 320 dp',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(
              MockNotificationRepository(simulatedDelay: Duration.zero),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(sessionControllerProvider.notifier).useMockDevotee();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(320, 740),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: NotificationsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('3 unread notifications'), findsOneWidget);
        expect(container.read(unreadNotificationsCountProvider), 3);

        // Tap first unread notification -> badge drops to 2
        await tester.tap(find.text('Sadhana Week Lock Reminder'));
        await tester.pumpAndSettle();
        expect(find.text('2 unread notifications'), findsOneWidget);
        expect(container.read(unreadNotificationsCountProvider), 2);

        // Tap Mark all -> badge drops to 0
        await tester.tap(find.text('Mark all'));
        await tester.pumpAndSettle();
        expect(container.read(unreadNotificationsCountProvider), 0);
        expect(find.text('Mark all'), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
