import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => ShadcnApp(
  theme: steadyTheme,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: ColoredBox(
      color: SteadyColors.bgScreen,
      child: Center(child: SizedBox(width: 300, child: child)),
    ),
  ),
);

const _skeleton = SteadySkeleton.card(key: Key('skeleton'));
const _content = Text('Your week');

/// A [SteadyLoading] as a screen writes it: loading with no content yet,
/// or the content once it's arrived.
Widget _loading({
  required bool loading,
  Widget? child,
  Widget? skeleton = _skeleton,
  bool disableAnimations = false,
}) => _host(
  SteadyLoading(
    loading: loading,
    label: 'Loading your week',
    skeleton: skeleton,
    child: child,
  ),
  disableAnimations: disableAnimations,
);

/// Whether the skeleton is on screen: in the tree and not held invisibly
/// during the first 300 ms.
bool _skeletonVisible(WidgetTester tester) {
  final skeleton = find.byKey(const Key('skeleton'));
  if (skeleton.evaluate().isEmpty) return false;
  return find
      .ancestor(
        of: skeleton,
        matching: find.byWidgetPredicate((w) => w is Visibility && !w.visible),
      )
      .evaluate()
      .isEmpty;
}

Finder get _bar => find.byType(SteadyProgressBar);

void main() {
  group('SteadyLoading timing', () {
    testWidgets('content arriving before 300 ms shows no bar or skeleton', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true));
      expect(_bar, findsNothing);
      expect(_skeletonVisible(tester), isFalse);

      await tester.pump(const Duration(milliseconds: 250));
      expect(_bar, findsNothing);
      expect(_skeletonVisible(tester), isFalse);

      // The content arrives at 250 ms and just appears.
      await tester.pumpWidget(_loading(loading: false, child: _content));
      expect(find.text('Your week'), findsOneWidget);
      expect(_bar, findsNothing);
      expect(_skeletonVisible(tester), isFalse);

      // Past the 300 ms mark, nothing flashes in.
      await tester.pump(const Duration(milliseconds: 400));
      expect(_bar, findsNothing);
      expect(find.byKey(const Key('skeleton')), findsNothing);
      expect(find.text('Your week'), findsOneWidget);
    });

    testWidgets('holds the skeleton space invisibly for the first 300 ms', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true));
      // Hidden, the shimmer asks for no frames.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      final held = tester.getSize(find.byType(SteadyLoading));
      await tester.pump(SteadyLoading.delay);
      expect(_skeletonVisible(tester), isTrue);
      expect(tester.getSize(find.byType(SteadyLoading)), held);
    });

    testWidgets('a slow load shows the bar and skeleton at 300 ms', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true));
      await tester.pump(const Duration(milliseconds: 299));
      expect(_bar, findsNothing);

      await tester.pump(const Duration(milliseconds: 1));
      expect(_bar, findsOneWidget);
      expect(_skeletonVisible(tester), isTrue);
    });

    testWidgets('once shown, stays at least 500 ms before the content', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true));
      await tester.pump(SteadyLoading.delay); // shown at 300 ms

      // The content arrives 50 ms after the skeleton showed.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(_loading(loading: false, child: _content));
      expect(_skeletonVisible(tester), isTrue);
      expect(_bar, findsOneWidget);
      expect(find.text('Your week'), findsNothing);

      // Still held at 499 ms after showing.
      await tester.pump(const Duration(milliseconds: 449));
      expect(_skeletonVisible(tester), isTrue);
      expect(find.text('Your week'), findsNothing);

      // At 500 ms the content replaces it.
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Your week'), findsOneWidget);
      expect(_bar, findsNothing);
      expect(find.byKey(const Key('skeleton')), findsNothing);
    });

    testWidgets('a load longer than 500 ms ends as soon as content comes', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true));
      await tester.pump(SteadyLoading.delay);
      await tester.pump(const Duration(seconds: 2));
      expect(_skeletonVisible(tester), isTrue);

      await tester.pumpWidget(_loading(loading: false, child: _content));
      expect(find.text('Your week'), findsOneWidget);
      expect(_bar, findsNothing);
    });

    testWidgets('after the hold, content arriving while still loading '
        'replaces the skeleton', (tester) async {
      await tester.pumpWidget(_loading(loading: true));
      await tester.pump(SteadyLoading.delay);
      await tester.pump(SteadyLoading.minimumShown);
      expect(_skeletonVisible(tester), isTrue);

      // The content comes while the load is still running (a refresh
      // starting straight away, say): it shows, with the bar over it.
      await tester.pumpWidget(_loading(loading: true, child: _content));
      expect(find.text('Your week'), findsOneWidget);
      expect(find.byKey(const Key('skeleton')), findsNothing);
      expect(_bar, findsOneWidget);
    });

    testWidgets('loading again after the hold restarts the 300 ms delay', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(_loading(loading: false, child: _content));
      expect(_bar, findsNothing);

      await tester.pumpWidget(_loading(loading: true));
      expect(_bar, findsNothing);
      await tester.pump(SteadyLoading.delay);
      expect(_bar, findsOneWidget);
    });
  });

  group('SteadyLoading with content already on screen', () {
    testWidgets('a refresh keeps the content and shows only the bar', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true, child: _content));
      // Nothing changes for the first 300 ms.
      expect(find.text('Your week'), findsOneWidget);
      expect(_bar, findsNothing);

      await tester.pump(SteadyLoading.delay);
      expect(find.text('Your week'), findsOneWidget);
      expect(_bar, findsOneWidget);
      expect(find.byKey(const Key('skeleton')), findsNothing);

      // The bar stays its 500 ms, then goes.
      await tester.pumpWidget(_loading(loading: false, child: _content));
      expect(_bar, findsOneWidget);
      await tester.pump(SteadyLoading.minimumShown);
      expect(_bar, findsNothing);
      expect(find.text('Your week'), findsOneWidget);
    });

    testWidgets('the content keeps its state while the bar comes and goes', (
      tester,
    ) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      Widget list({required bool loading}) => _host(
        SizedBox(
          height: 200,
          child: SteadyLoading(
            loading: loading,
            label: 'Waiting for the coach',
            child: ListView(
              controller: scroll,
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 40, child: Text('Line $i')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(list(loading: false));
      scroll.jumpTo(600);
      await tester.pump();

      await tester.pumpWidget(list(loading: true));
      await tester.pump(SteadyLoading.delay);
      expect(_bar, findsOneWidget);
      expect(scroll.offset, 600);

      await tester.pumpWidget(list(loading: false));
      await tester.pump(SteadyLoading.minimumShown);
      expect(_bar, findsNothing);
      expect(scroll.offset, 600);
      expect(find.text('Line 15'), findsOneWidget);
    });

    testWidgets('an action with nothing new to show gets the bar alone', (
      tester,
    ) async {
      const button = SizedBox(
        key: Key('button'),
        height: 44,
        child: Text('Restore purchases'),
      );
      await tester.pumpWidget(
        _loading(loading: true, skeleton: null, child: button),
      );
      await tester.pump(SteadyLoading.delay);
      expect(_bar, findsOneWidget);
      expect(find.byType(SteadySkeleton), findsNothing);
      // The button keeps its place and size under the bar.
      expect(tester.getSize(find.byKey(const Key('button'))).height, 44);
      expect(tester.getSize(find.byType(SteadyLoading)).height, 44);
    });

    testWidgets('with no content and no skeleton, the bar alone', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true, skeleton: null));
      expect(tester.getSize(find.byType(SteadyLoading)).height, 0);
      await tester.pump(SteadyLoading.delay);
      expect(_bar, findsOneWidget);
      expect(
        tester.getSize(find.byType(SteadyLoading)).height,
        SteadyProgressBar.height,
      );
    });
  });

  group('SteadyLoading bar', () {
    testWidgets('is determinate with a value', (tester) async {
      await tester.pumpWidget(
        _host(
          const SteadyLoading(
            loading: true,
            label: 'Reading your PDF',
            value: 0.5,
            skeleton: _skeleton,
          ),
        ),
      );
      await tester.pump(SteadyLoading.delay);
      expect(tester.widget<SteadyProgressBar>(_bar).value, 0.5);
    });

    testWidgets('moves through stages', (tester) async {
      const stages = SteadyStagedProgress([0.2, 1]);
      Widget at(int stage) => _host(
        SteadyLoading(
          loading: true,
          label: 'Estimating your meal',
          stages: stages,
          stage: stage,
          skeleton: _skeleton,
        ),
      );
      await tester.pumpWidget(at(0));
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyStagedProgressBar), findsOneWidget);
      await tester.pumpWidget(at(1));
      expect(tester.widget<SteadyProgressBar>(_bar).value, 0.2);
    });

    testWidgets('sits barOffset above the area', (tester) async {
      await tester.pumpWidget(
        _host(
          const SteadyLoading(
            loading: true,
            label: 'Loading your week',
            barOffset: 9,
            child: SizedBox(height: 40),
          ),
        ),
      );
      await tester.pump(SteadyLoading.delay);
      final area = tester.getTopLeft(find.byType(SteadyLoading));
      expect(tester.getTopLeft(_bar).dy, area.dy - 9);
    });

    testWidgets('with nothing to show, still sits barOffset above the area', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SteadyLoading(loading: true, label: 'Saving', barOffset: 9),
        ),
      );
      await tester.pump(SteadyLoading.delay);
      final area = tester.getTopLeft(find.byType(SteadyLoading));
      expect(tester.getTopLeft(_bar).dy, area.dy - 9);
    });

    test('barOffsetInPadding centres the bar in the padding', () {
      // 18px of padding: 7.5 above the bar, 3 of bar, 7.5 below.
      expect(SteadyLoading.barOffsetInPadding(18), 10.5);
    });
  });

  group('SteadyLoading accessibility', () {
    testWidgets('reads the bar label, never the skeleton', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _loading(
          loading: true,
          skeleton: const SteadySkeleton.card(
            key: Key('skeleton'),
            child: Text('Placeholder'),
          ),
        ),
      );
      await tester.pump(SteadyLoading.delay);
      expect(find.bySemanticsLabel('Loading your week'), findsOneWidget);
      expect(find.bySemanticsLabel('Placeholder'), findsNothing);
      semantics.dispose();
    });

    testWidgets('Reduce Motion: a static skeleton, and the bar stays', (
      tester,
    ) async {
      await tester.pumpWidget(_loading(loading: true, disableAnimations: true));
      await tester.pump(SteadyLoading.delay);
      expect(_bar, findsOneWidget);
      expect(_skeletonVisible(tester), isTrue);

      // Swap the indeterminate bar's own animation out of the picture: with
      // the bar determinate, the only thing that could ask for frames is
      // the skeleton's shimmer, and it doesn't.
      await tester.pumpWidget(
        _host(
          const SteadyLoading(
            loading: true,
            label: 'Loading your week',
            value: 0.5,
            skeleton: _skeleton,
          ),
          disableAnimations: true,
        ),
      );
      // Let the bar's own value tween finish.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(_bar, findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('SteadyLoading golden', skip: goldenSkip, () {
    testWidgets('bar over a card skeleton', (tester) async {
      await loadGoldenFonts();
      await tester.pumpWidget(
        goldenFrame(
          size: const Size(320, 150),
          child: const SteadyLoading(
            loading: true,
            label: 'Loading your week',
            value: 0.4,
            skeleton: SteadySkeleton.card(lines: 3),
          ),
        ),
      );
      await tester.pump(SteadyLoading.delay);
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byKey(goldenKey),
        matchesGoldenFile(goldenPath('steady_loading')),
      );
    }, variant: goldenLooks);
  });
}
