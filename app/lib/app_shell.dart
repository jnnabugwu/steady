/// The app shell: the tab branches with the floating [GlassTabBar] over
/// them (issue #66). Routing lives in `app_router.dart`; this file only
/// lays the bar out and turns a tap into a branch switch.
library;

import 'dart:math' as math;

import 'package:analytics/analytics.dart';
import 'package:coach_presentation/coach_presentation.dart'
    show coachSupportAvailableProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Every tab, in branch order (`AppShellRoute`'s branches): Today, Week,
/// Coach, Settings. Which show is [visibleBranches]': on the iPhone, with
/// the + beside the bar, three (Today, Week, Coach; #229).
const appShellTabs = <GlassTabItem>[
  GlassTabItem(icon: LucideIcons.sun, label: 'Today'),
  GlassTabItem(icon: LucideIcons.chartColumn, label: 'Week'),
  GlassTabItem(icon: LucideIcons.messageCircle, label: 'Coach'),
  GlassTabItem(icon: LucideIcons.settings, label: 'Settings'),
];

/// The button each tab records when tapped (usage sharing), in branch
/// order like [appShellTabs].
const appShellTabButtons = <AnalyticsButton>[
  AnalyticsButton.tabToday,
  AnalyticsButton.tabWeek,
  AnalyticsButton.tabCoach,
  AnalyticsButton.tabSettings,
];

/// The Coach tab's branch index in [appShellTabs].
const coachBranchIndex = 2;

/// The Settings branch's index in [appShellTabs].
const settingsBranchIndex = 3;

/// The branch indexes the bar shows, in order.
///
/// - The Coach tab only where the coach exists (the iPhone, [coach]); the
///   Mac's Coach branch is never visited (its route redirects home there,
///   CLAUDE.md §11).
/// - **No Settings tab where the + sheet exists** ([addSheet], the iPhone,
///   #229): Settings is the gear in Today's and Week's headers. Its branch
///   stays, so `/settings` keeps its own stack, its nested routes and cold
///   starts, with the bar showing and no tab lit. The Mac, with no +,
///   keeps its Settings tab.
List<int> visibleBranches({required bool coach, bool addSheet = false}) => [
  for (var i = 0; i < appShellTabs.length; i++)
    if ((coach || i != coachBranchIndex) &&
        (!addSheet || i != settingsBranchIndex))
      i,
];

/// Lays [navigationShell] (the current branch's navigator) out full-screen
/// and floats the [GlassTabBar] over its bottom edge.
///
/// **Content scrolls under the bar.** The branch fills the whole screen, so
/// the bar's backdrop blur has the content behind it. Below the bar, the
/// shell raises `MediaQuery.padding.bottom` (and `viewPadding.bottom`) to
/// [bottomInset]: the bar's footprint plus the [contentGap] above it. Same
/// contract as a Material
/// `Scaffold` with `extendBody`: a screen that wraps itself in `SafeArea`
/// keeps its last card's buttons above the bar, and a scroll view that
/// pads its end by `MediaQuery.paddingOf(context).bottom` scrolls under it
/// and still stops with its last item clear of it.
///
/// **The + beside the bar** ([onAddRequested], #229) opens the + sheet; the
/// bar narrows for it, and [bottomInset] still clears both (the + is the
/// bar's height, on the same line). `null` where there's no sheet (the
/// Mac): no +, and the Settings tab stays.
class AppShell extends ConsumerWidget {
  /// Creates the shell around [navigationShell].
  const AppShell({
    required this.navigationShell,
    this.onAddRequested,
    super.key,
  });

  /// The branch navigators, from `StatefulShellRoute`.
  final StatefulNavigationShell navigationShell;

  /// Opens the + sheet, or `null` for no +.
  final VoidCallback? onAddRequested;

  /// The bar's gap from the screen's sides and bottom (the artboard's 18px).
  static const double barMargin = 18;

  /// Breathing room between the bar's top and the end of the content.
  static const double contentGap = 16;

  /// The bottom padding the shell hands its content on a screen whose system
  /// bottom inset (the home indicator) is [systemBottom]: the space the bar
  /// takes up from the bottom, plus [contentGap] above it.
  static double bottomInset(double systemBottom) =>
      _barBottom(systemBottom) + GlassTabBar.height + contentGap;

  /// The bar sits [barMargin] above the screen's bottom edge, or on the
  /// home indicator's inset where that's larger.
  static double _barBottom(double systemBottom) =>
      math.max(barMargin, systemBottom);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = visibleBranches(
      coach: ref.watch(coachSupportAvailableProvider),
      addSheet: onAddRequested != null,
    );
    final selected = branches.indexOf(navigationShell.currentIndex);
    final media = MediaQuery.of(context);
    final systemBottom = media.padding.bottom;
    final inset = bottomInset(systemBottom);
    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: inset),
              viewPadding: media.viewPadding.copyWith(
                bottom: math.max(media.viewPadding.bottom, inset),
              ),
            ),
            child: navigationShell,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassTabBar(
            key: const Key('appTabBar'),
            items: [for (final i in branches) appShellTabs[i]],
            // Settings, reached from a gear, has no tab: none is lit.
            selectedIndex: selected < 0 ? null : selected,
            onAdd: onAddRequested,
            margin: EdgeInsets.fromLTRB(
              barMargin,
              0,
              barMargin,
              _barBottom(systemBottom),
            ),
            // Re-tapping the current tab pops its stack back to the tab's
            // root (e.g. from a check-in back to Today).
            onSelected: (tab) {
              ref
                  .read(analyticsProvider)
                  .record(
                    AnalyticsEvent.buttonTapped(
                      appShellTabButtons[branches[tab]],
                    ),
                  );
              navigationShell.goBranch(
                branches[tab],
                initialLocation: branches[tab] == navigationShell.currentIndex,
              );
            },
          ),
        ),
      ],
    );
  }
}
