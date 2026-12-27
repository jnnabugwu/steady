import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

const _items = [
  SteadyTabItem(icon: SteadyTabIcon.stack, label: 'Today'),
  SteadyTabItem(icon: SteadyTabIcon.bars, label: 'Week'),
  SteadyTabItem(icon: SteadyTabIcon.stacks, label: 'Groups'),
  SteadyTabItem(icon: SteadyTabIcon.gear, label: 'Settings'),
];

void main() {
  Widget bar({int selected = 0, ValueChanged<int>? onSelected}) => harness(
    SizedBox(
      width: 390,
      child: SteadyTabBar(
        items: _items,
        selectedIndex: selected,
        onSelected: onSelected ?? (_) {},
      ),
    ),
  );

  group('SteadyTabBar', () {
    testWidgets('is flat and edge to edge, over the home indicator', (
      tester,
    ) async {
      await tester.pumpWidget(bar());
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester.getSize(find.byType(SteadyTabBar)),
        Size(390, SteadyTabBar.heightFor(0)),
      );
      expect(SteadyTabBar.heightFor(0), 64);
      expect(SteadyTabBar.heightFor(34), 86);
    });

    testWidgets('the labels fit at the largest text size', (tester) async {
      await tester.pumpWidget(
        harness(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(3.1)),
            child: SizedBox(
              width: 320,
              child: SteadyTabBar(
                items: _items.sublist(0, 3),
                selectedIndex: 0,
                onSelected: _ignore,
                onAdd: () {},
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('each tab is a button with selected state', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bar(selected: 1));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Week')),
        isSemantics(
          label: 'Week',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      for (final label in ['Today', 'Groups', 'Settings']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            isButton: true,
            hasSelectedState: true,
            isSelected: false,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
      }
      expect(find.bySemanticsLabel('Main'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('tapping a tab reports its index', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(bar(onSelected: taps.add));
      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(taps, [2, 0]);
    });

    testWidgets('every tab meets the 44pt touch target', (tester) async {
      await tester.pumpWidget(bar());
      for (final item in _items) {
        final size = tester.getSize(
          find
              .ancestor(
                of: find.text(item.label),
                matching: find.byType(Clickable),
              )
              .first,
        );
        expect(size.height, greaterThanOrEqualTo(44));
        expect(size.width, greaterThanOrEqualTo(44));
      }
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    });

    testWidgets('only the selected tab is lit', (tester) async {
      await tester.pumpWidget(bar(selected: 2));
      expect(_lit(tester, _items), ['Groups']);
    });
  });

  group('the + in the bar (#229)', () {
    const three = [
      SteadyTabItem(icon: SteadyTabIcon.stack, label: 'Today'),
      SteadyTabItem(icon: SteadyTabIcon.bars, label: 'Week'),
      SteadyTabItem(icon: SteadyTabIcon.stacks, label: 'Groups'),
    ];

    testWidgets('is a pill as tall as a tab, and the tabs make room for it', (
      tester,
    ) async {
      var adds = 0;
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 390,
            child: SteadyTabBar(
              items: three,
              selectedIndex: 0,
              onSelected: _ignore,
              onAdd: () => adds++,
            ),
          ),
        ),
      );
      final add = tester.getSize(find.byKey(const Key('tabBarAdd')));
      expect(add, const Size(76, SteadyTabBar.tabHeight));
      final last = tester.getRect(_button('Groups'));
      expect(
        last.right,
        lessThan(tester.getRect(find.byKey(const Key('tabBarAdd'))).left),
      );
      await tester.tap(find.byKey(const Key('tabBarAdd')));
      expect(adds, 1);
      expect(find.bySemanticsLabel('Add'), findsOneWidget);
    });

    testWidgets('the + is a button a screen reader can activate', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var adds = 0;
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 390,
            child: SteadyTabBar(
              items: three,
              selectedIndex: 0,
              onSelected: _ignore,
              onAdd: () => adds++,
            ),
          ),
        ),
      );
      final add = find.bySemanticsLabel('Add');
      expect(
        tester.getSemantics(add),
        isSemantics(label: 'Add', isButton: true, hasTapAction: true),
      );
      tester.semantics.tap(find.semantics.byLabel('Add'));
      expect(adds, 1);
      handle.dispose();
    });

    testWidgets('without onAdd there is no +', (tester) async {
      await tester.pumpWidget(bar());
      expect(find.byKey(const Key('tabBarAdd')), findsNothing);
    });

    testWidgets('no tab selected (a place with no tab, like Settings)', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 390,
            child: SteadyTabBar(
              items: three,
              selectedIndex: null,
              onSelected: _ignore,
            ),
          ),
        ),
      );
      expect(_lit(tester, three), isEmpty);
    });
  });

  group('SteadyTabBar golden', skip: goldenSkip, () {
    testWidgets('three tabs and the +, Today selected', (tester) async {
      await loadGoldenFonts();
      await tester.pumpWidget(
        goldenFrame(
          size: const Size(390, 140),
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              const Positioned(
                left: 40,
                top: 30,
                child: SizedBox(
                  width: 120,
                  height: 90,
                  child: ColoredBox(color: SteadyColors.caloriesEaten),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SteadyTabBar(
                  items: _items.sublist(0, 3),
                  selectedIndex: 0,
                  onSelected: _ignore,
                  onAdd: () {},
                ),
              ),
            ],
          ),
        ),
      );
      await expectLater(
        find.byKey(goldenKey),
        matchesGoldenFile(goldenPath('tab_bar_add')),
      );
    }, variant: goldenLooks);

    testWidgets('over content, Today selected', (tester) async {
      await loadGoldenFonts();
      await tester.pumpWidget(
        goldenFrame(
          size: const Size(390, 140),
          padding: EdgeInsets.zero,
          child: const Stack(
            children: [
              // Something behind the bar for the blur to soften.
              Positioned(
                left: 40,
                top: 30,
                child: SizedBox(
                  width: 120,
                  height: 90,
                  child: ColoredBox(color: SteadyColors.caloriesEaten),
                ),
              ),
              Positioned(
                right: 50,
                top: 50,
                child: SizedBox(
                  width: 90,
                  height: 70,
                  child: ColoredBox(color: SteadyColors.steps),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SteadyTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: _ignore,
                ),
              ),
            ],
          ),
        ),
      );
      await expectLater(
        find.byKey(goldenKey),
        matchesGoldenFile(goldenPath('tab_bar')),
      );
    }, variant: goldenLooks);
  });
}

void _ignore(int _) {}

Finder _button(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(Clickable)).first;

/// The labels in the teal of the current tab.
List<String> _lit(WidgetTester tester, List<SteadyTabItem> items) => [
  for (final item in items)
    if (tester.widget<Text>(find.text(item.label)).style!.color ==
        SteadyColors.accentTealHover)
      item.label,
];
