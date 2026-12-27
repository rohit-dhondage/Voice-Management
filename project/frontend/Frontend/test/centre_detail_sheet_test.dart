import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/centres/data/centre_repository.dart';
import 'package:sadhna_tracker/features/centres/presentation/centre_detail_sheet.dart';

void main() {
  testWidgets('showCentreDetailSheet renders centre name, city, and active status',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          centreRepositoryProvider.overrideWithValue(MockCentreRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => ElevatedButton(
                onPressed: () => showCentreDetailSheet(
                  context: context,
                  ref: ref,
                  centreId: 'c-ggd',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('GGD VOICE'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.textContaining('c-ggd'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
