/// The app shell: the tab branches with the [SteadyTabBar] over their
/// bottom edge (issue #66). Routing lives in `app_router.dart`; this file only
/// lays the bar out and turns a tap into a branch switch.
library;

import 'dart:math' as math;

import 'package:analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/tab_swipe.dart';
import 'package:ui_kit/ui_kit.dart';

/// Every tab, in branch order (`AppShellRoute`'s branches): Today, Week,
/// Groups, Settings. Which show is [visibleBranches]': on the iPhone, with
/// the + in the bar, three (Today, Week, Groups). The coach has no tab
/// since 1.4.0: it's Talk to Charles, opened from the + sheet (#433).
const appShellTabs = <SteadyTabItem>[
  SteadyTabItem(icon: SteadyTabIcon.stack, label: 'Today'),
  SteadyTabItem(icon: SteadyTabIcon.bars, label: 'Week'),
  SteadyTabItem(icon: SteadyTabIcon.stacks, label: 'Groups'),
  SteadyTabItem(icon: SteadyTabIcon.gear, label: 'Settings'),
];

/// The button each tab records when tapped (usage sharing), in branch
/// order like [appShellTabs].
const appShellTabButtons = <AnalyticsButton>[
  AnalyticsButton.tabToday,
  AnalyticsButton.tabWeek,
  AnalyticsButton.tabGroups,
  AnalyticsButton.tabSettings,
];

/// The Groups branch's index in [appShellTabs].
const groupsBranchIndex = 2;

/// The Settings branch's index in [appShellTabs].
const settingsBranchIndex = 3;

/// The branch indexes the bar shows, in order.
///
/// **No Settings tab where the + sheet exists** ([addSheet], the iPhone,
/// #229): Settings is the gear in the other tabs' headers. Its branch
/// stays, so `/settings` keeps its own stack, its nested routes and cold
/// starts, with the bar showing and no tab lit. The Mac, with no +, keeps
/// its Settings tab. **No Groups tab where Groups aren't bound** ([groups],
/// #431): the Mac.
List<int> visibleBranches({required bool addSheet, required bool groups}) => [
  for (var i = 0; i < appShellTabs.length; i++)
    if ((!addSheet || i != settingsBranchIndex) &&
        (groups || i != groupsBranchIndex))
      i,
];

/// Lays [navigationShell] (the current branch's navigator) out full-screen
/// with the [SteadyTabBar] over its bottom edge, and lets a sideways swipe
/// move between the tabs ([TabSwipe]).
///
/// **The content reaches the screen's bottom edge,** behind the bar. The
/// shell raises `MediaQuery.padding.bottom` (and `viewPadding.bottom`) to
/// [bottomInset]: the bar's height plus the [contentGap] above it. Same
/// contract as a Material
/// `Scaffold` with `extendBody`: a screen that wraps itself in `SafeArea`
/// keeps its last card's buttons above the bar, and a scroll view that
/// pads its end by `MediaQuery.paddingOf(context).bottom` scrolls under it
/// and still stops with its last item clear of it.
///
/// **The + in the bar** ([onAddRequested], #229) opens the + sheet. `null`
/// where there's no sheet (the Mac): no +, and the Settings tab stays.
class AppShell extends ConsumerWidget {
  /// Creates the shell around [navigationShell].
  const AppShell({
    required this.navigationShell,
    this.showGroups = false,
    this.onAddRequested,
    super.key,
  });

  /// The branch navigators, from `StatefulShellRoute`.
  final StatefulNavigationShell navigationShell;

  /// Whether there's a Groups tab.
  final bool showGroups;

  /// Opens the + sheet, or `null` for no +.
  final VoidCallback? onAddRequested;

  /// Breathing room between the bar's top and the end of the content.
  static const double contentGap = 16;

  /// The bottom padding the shell hands its content on a screen whose system
  /// bottom inset (the home indicator) is [systemBottom]: the space the bar
  /// takes up from the bottom, plus [contentGap] above it.
  static double bottomInset(double systemBottom) =>
      SteadyTabBar.heightFor(systemBottom) + contentGap;

  /// Whether the current branch shows its tab's own page, with nothing
  /// opened over it. A swipe on a check-in opened from Today isn't about the
  /// tabs, and from the left edge it goes back.
  bool get _atTabRoot =>
      navigationShell
          .route
          .branches[navigationShell.currentIndex]
          .navigatorKey
          .currentState
          ?.canPop() ==
      false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = visibleBranches(
      addSheet: onAddRequested != null,
      groups: showGroups,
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
            child: TabSwipe(
              // From Settings, reached from a gear, there's no tab beside.
              canSwipe: () => selected >= 0 && _atTabRoot,
              hasTab: (step) =>
                  selected + step >= 0 && selected + step < branches.length,
              onSwiped: (step) =>
                  navigationShell.goBranch(branches[selected + step]),
              child: navigationShell,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SteadyTabBar(
            key: const Key('appTabBar'),
            items: [for (final i in branches) appShellTabs[i]],
            // Settings, reached from a gear, has no tab: none is lit.
            selectedIndex: selected < 0 ? null : selected,
            onAdd: onAddRequested,
            bottomInset: systemBottom,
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
