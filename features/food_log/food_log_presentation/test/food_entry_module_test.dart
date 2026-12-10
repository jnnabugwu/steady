import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late int back;
  late int changed;
  late int deleted;
  late int settings;
  late FoodEntry latte;

  setUp(() async {
    fakes = FoodFakes()..log.access = FoodWriteAccess.allowed;
    back = 0;
    changed = 0;
    deleted = 0;
    settings = 0;
    final saved = await fakes.log.saveMeal(const [
      FoodItemDraft(
        name: 'Latte',
        amount: '12 oz',
        kcal: 190,
        proteinGrams: 10,
        estimated: true,
      ),
    ], eatenAt: DateTime(2026, 12, 9, 8, 10));
    latte = saved.fold((f) => throw f, (entries) => entries.single);
  });

  Future<void> pump(WidgetTester tester, String entryId) async {
    await pumpFood(
      tester,
      fakes,
      FoodEntryModule(
        entryId: entryId,
        onBack: () => back++,
        onChanged: () => changed++,
        onDeleted: () => deleted++,
        onOpenSettings: () => settings++,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows what it is, when, and that Steady saved it', (
    tester,
  ) async {
    await pump(tester, latte.entryId);
    expect(find.text('Latte'), findsOneWidget);
    expect(find.text('12 oz · about 190 cal'), findsOneWidget);
    expect(find.text('Protein 10 g'), findsOneWidget);
    expect(find.text('Today, 8:10 AM'), findsOneWidget);
    expect(find.text('Saved to Apple Health by Steady'), findsOneWidget);
    expect(find.text('Estimated, then checked by you.'), findsOneWidget);
    await tapKey(tester, 'foodEntryBack');
    expect(back, 1);
  });

  testWidgets('Edit rewrites it in Health with the same id', (tester) async {
    await pump(tester, latte.entryId);
    await tapKey(tester, 'foodEntryEdit');
    await tester.enterText(find.byKey(const Key('foodItemKcal')), '150');
    await tester.pump();
    await tapKey(tester, 'foodEntrySave');
    await tester.pumpAndSettle();
    expect(fakes.log.entries[latte.entryId]!.kcal, 150);
    expect(fakes.log.entries, hasLength(1));
    expect(changed, 1);
    expect(find.text('12 oz · about 150 cal'), findsOneWidget);
  });

  testWidgets('Delete asks first, then removes it from Health', (tester) async {
    await pump(tester, latte.entryId);
    await tapKey(tester, 'foodEntryDelete');
    expect(find.text('Delete this from Apple Health?'), findsOneWidget);
    await tapKey(tester, 'foodEntryDeleteNo');
    expect(fakes.log.entries, hasLength(1));

    await tapKey(tester, 'foodEntryDelete');
    await tapKey(tester, 'foodEntryDeleteYes');
    await tester.pumpAndSettle();
    expect(fakes.log.entries, isEmpty);
    expect(changed, 1);
    expect(deleted, 1);
  });

  testWidgets('Health write turned off: says where, with Open Settings', (
    tester,
  ) async {
    await pump(tester, latte.entryId);
    fakes.log.access = FoodWriteAccess.denied;
    await tapKey(tester, 'foodEntryDelete');
    await tapKey(tester, 'foodEntryDeleteYes');
    await tester.pumpAndSettle();
    expect(find.textContaining('Data Access & Devices'), findsOneWidget);
    await tapKey(tester, 'foodEntryOpenSettings');
    expect(settings, 1);
    expect(deleted, 0);
  });

  testWidgets('an entry that is gone says so', (tester) async {
    await pump(tester, 'not-there');
    expect(find.byKey(const Key('foodEntryGone')), findsOneWidget);
  });
}
