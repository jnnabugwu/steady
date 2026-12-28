/// Asking for an App Store review, iPhone only: Apple's own prompt,
/// after a few stones, and Settings → "Rate Steady" ([RateSteadyCard]).
///
/// Apple decides whether its prompt really appears (at most three times a
/// year), and never says whether it did or what the person answered. App
/// Review allows no prompt of our own (5.6.1), so nothing asks "Do you like
/// Steady?" first.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:announcements_presentation/announcements_presentation.dart'
    show currentAnnouncementProvider;
import 'package:checkin_presentation/checkin_presentation.dart'
    show checkInTodayProvider;
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_presentation/groups_presentation.dart'
    show groupsSupportAvailableProvider, stickerUnlocksProvider;
import 'package:metrics_presentation/metrics_presentation.dart'
    show metricsRepositoryProvider;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/providers.dart';
import 'package:subscription_presentation/subscription_presentation.dart'
    show testBuildProvider;
import 'package:ui_kit/ui_kit.dart';

part 'review_prompt.g.dart';

/// The stones it takes before the first ask.
const int firstReviewStones = 3;

/// The stones after the first ask before the second, which is the last: at 30
/// for someone first asked at 3.
const int stonesBetweenReviews = 27;

/// Whether to ask at [stones], given how many there were at each earlier ask
/// ([askedAt]).
bool isReviewDue({required int stones, required List<int> askedAt}) =>
    switch (askedAt) {
      [] => stones >= firstReviewStones,
      [final first] => stones >= first + stonesBetweenReviews,
      _ => false,
    };

/// Shows Apple's review prompt.
abstract interface class ReviewRequester {
  /// Asks iOS to show it. iOS may show nothing.
  Future<void> requestReview();
}

/// The real one, over `steady/review`
/// (`app/ios/Runner/ReviewChannel.swift`).
class MethodChannelReviewRequester implements ReviewRequester {
  /// Creates it over [channel] (tests pass a mocked one).
  const MethodChannelReviewRequester([
    this.channel = const MethodChannel('steady/review'),
  ]);

  /// The channel.
  final MethodChannel channel;

  @override
  Future<void> requestReview() async {
    try {
      await channel.invokeMethod<void>('requestReview');
    } on PlatformException catch (error) {
      _log('Asking for', error);
    } on MissingPluginException catch (error) {
      _log('Asking for', error);
    }
  }
}

/// How Steady asks for a review: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it. With none, nothing asks
/// and there's no [RateSteadyCard].
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
ReviewRequester? reviewRequester(Ref ref) => null;

/// Decides when to ask.
///
/// `keepAlive`: it waits for a stone to land, across Today's rebuilds.
@Riverpod(keepAlive: true)
class ReviewPrompt extends _$ReviewPrompt {
  int _latest = 0;

  @override
  void build() {}

  /// Domain event: StoneSaved, on Today. Asks once it has landed ([takes]),
  /// if it's time ([isReviewDue]) and a good moment:
  ///
  /// - never after "Not today", though that day counts as a stone;
  /// - never over something else ([todayIsOnTop]), a new sticker or an
  ///   announcement;
  /// - never on a test build, where Apple shows nothing and the ask would be
  ///   used up.
  ///
  /// Whatever stops it, the next check-in looks again.
  Future<void> stoneSaved({
    required Duration takes,
    required bool Function() todayIsOnTop,
  }) async {
    final requester = ref.read(reviewRequesterProvider);
    if (requester == null) return;
    // Only the last answer counts when it's changed right away.
    final mine = ++_latest;
    await Future<void>.delayed(takes);
    if (!ref.mounted || mine != _latest) return;
    if (await ref.read(testBuildProvider.future)) return;
    final store = ref.read(reviewAskedStoreProvider);
    final askedAt = await store.read();
    if (askedAt == null || askedAt.length >= 2 || !ref.mounted) return;

    final today = ref.read(checkInTodayProvider);
    final days = await ref
        .read(metricsRepositoryProvider)
        .getRange(DateTime(2020), today);
    if (days case Ok(:final value) when ref.mounted) {
      final answered = [
        for (final day in value)
          if (day.loggingStatus != null) day,
      ];
      final tonight = answered
          .where(
            (day) =>
                DateTime(day.date.year, day.date.month, day.date.day) == today,
          )
          .firstOrNull
          ?.loggingStatus;
      if (tonight == null ||
          tonight == LoggingStatus.skipped ||
          !isReviewDue(stones: answered.length, askedAt: askedAt)) {
        return;
      }
      if (mine != _latest || !_isQuiet || !todayIsOnTop()) return;
      // Written first: an ask that can't be remembered would come back every
      // night.
      if (!await store.write([...askedAt, answered.length])) return;
      await requester.requestReview();
    }
  }

  bool get _isQuiet {
    if (ref.read(currentAnnouncementProvider).value != null) return false;
    return !ref.read(groupsSupportAvailableProvider) ||
        (ref.read(stickerUnlocksProvider).value?.toShow.isEmpty ?? true);
  }
}

/// Where the asks are kept. In memory by default; `main.dart` binds a
/// [FileReviewAskedStore] on [reviewPromptFile].
///
/// `keepAlive`: cheap; the file is the state.
@Riverpod(keepAlive: true)
ReviewAskedStore reviewAskedStore(Ref ref) => InMemoryReviewAskedStore();

/// How many stones there were each time Steady asked, on this device only.
abstract interface class ReviewAskedStore {
  /// The asks, oldest first: none when it never asked, `null` when they can't
  /// be read, which asks nothing.
  Future<List<int>?> read();

  /// Replaces them. Whether they were saved.
  Future<bool> write(List<int> askedAt);
}

/// Keeps them in memory: the default, so tests touch no disk.
class InMemoryReviewAskedStore implements ReviewAskedStore {
  /// The asks.
  List<int>? askedAt = [];

  /// Whether a write works.
  bool saves = true;

  @override
  Future<List<int>?> read() async => askedAt;

  @override
  Future<bool> write(List<int> askedAt) async {
    if (saves) this.askedAt = askedAt;
    return saves;
  }
}

/// The device-only file: `review_prompt.json` in the application support
/// directory, next to `announcements.json`.
Future<File> reviewPromptFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/review_prompt.json');

/// `{"version": 1, "askedAt": [3, 30]}`, never in iCloud.
class FileReviewAskedStore implements ReviewAskedStore {
  /// Creates the store; [locate] finds the file.
  const FileReviewAskedStore(this.locate);

  /// Finds the file.
  final Future<File> Function() locate;

  @override
  Future<List<int>?> read() async {
    try {
      final file = await locate();
      if (!file.existsSync()) return [];
      if (jsonDecode(await file.readAsString()) case {
        'askedAt': final List<Object?> asked,
      }) {
        return [...asked.whereType<int>()];
      }
    } on Object catch (error) {
      _log('Reading the asks for', error);
    }
    return null;
  }

  @override
  Future<bool> write(List<int> askedAt) async {
    try {
      final file = await locate();
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({'version': 1, 'askedAt': askedAt}),
        flush: true,
      );
      await tmp.rename(file.path);
      return true;
    } on Object catch (error) {
      _log('Saving the ask for', error);
      return false;
    }
  }
}

void _log(String what, Object error) => developer.log(
  '$what a review failed: ${error.runtimeType}',
  name: 'steady',
);

/// Steady's App Store page, open at "Write a Review".
final Uri writeReviewUrl = Uri.parse(
  'https://apps.apple.com/app/id6826394186?action=write-review',
);

/// Settings → "Rate Steady": the App Store's own review page, whenever the
/// person likes. A button can't show Apple's prompt, since that may show
/// nothing. Renders nothing where [reviewRequesterProvider] isn't bound.
class RateSteadyCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const RateSteadyCard({super.key});

  @override
  ConsumerState<RateSteadyCard> createState() => _RateSteadyCardState();
}

class _RateSteadyCardState extends ConsumerState<RateSteadyCard> {
  var _failed = false;

  Future<void> _open() async {
    ref
        .read(analyticsProvider)
        .record(AnalyticsEvent.buttonTapped(AnalyticsButton.rateSteady));
    bool opened;
    try {
      opened = await ref.read(appLinkOpenerProvider)(writeReviewUrl);
    } on Object {
      opened = false;
    }
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(reviewRequesterProvider) == null) {
      return const SizedBox.shrink();
    }
    return SteadyCard(
      key: const Key('rateSteadyCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rate Steady', style: context.steadyType.cardTitle),
          const SizedBox(height: 8),
          Text(
            'A review on the App Store helps other people find Steady.',
            style: context.steadyType.body,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 44,
            child: OutlineButton(
              key: const Key('rateSteadyButton'),
              leading: const Icon(LucideIcons.star),
              onPressed: _open,
              child: const Text('Write a review'),
            ),
          ),
          if (_failed) ...[
            const SizedBox(height: 12),
            SelectableText(
              "Couldn't open the App Store. It's at $writeReviewUrl",
              key: const Key('rateSteadyFallback'),
              style: context.steadyType.body,
            ),
          ],
        ],
      ),
    );
  }
}
