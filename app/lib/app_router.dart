/// Typed `go_router` routes (CLAUDE.md §5). Features never import the
/// router or each other's routes: a feature's `presentation` Module exposes
/// typed callbacks, and this file wires those callbacks to real routes.
///
/// [CheckInRoute] (`/checkin/<date>`) is the typed, date-carrying link
/// into one day's check-in, and works from a cold start too.
///
/// There is no sign-in gate: iCloud is optional (CLAUDE.md §7). When it
/// isn't syncing, the Today screen shows the account feature's
/// [ICloudSyncBanner] under its header instead.
///
/// **The shell** ([AppShellRoute], issue #66) is a typed
/// `StatefulShellRoute` with one branch per tab of the floating
/// [SteadyTabBar] (`app_shell.dart`): Today (`/`, [HomeRoute]), Week
/// (`/week`, [WeekRoute]) and Settings (`/settings`, [SettingsRoute]). Each
/// branch keeps its own navigation stack.
///
/// **On the iPhone the bar has two tabs and a + beside it** (#229, #433):
/// Settings keeps its branch but has no tab. It's reached from the gear in
/// Today's and Week's headers, and stays a branch so `/settings` keeps its
/// own stack, About me nested under it with the bar up, and cold starts to
/// either, exactly as before; a top-level route would lose the bar and
/// re-plumb every Settings path for no gain. The + opens the + sheet
/// ([_openAddSheet]).
///
/// [CheckInRoute] (`/checkin/<date>`) is nested under [HomeRoute] in the
/// Today branch: a cold start from a deep link lands on Today with the
/// day's check-in on top and the tab bar still showing, and tapping Today
/// returns to it. [CravingRoute] (`/craving`) is nested under [HomeRoute]
/// too, so home is beneath it on a cold start, but it's a focused flow, so
/// it's presented on the root navigator, over the shell and its bar. So is
/// Talk to Charles ([CoachRoute], `/coach`, iPhone only, #433), opened from
/// the + sheet; on the Mac it redirects home (CLAUDE.md §11). [ImportRoute] (`/import`) stays top-level, on the root navigator over
/// the shell, pushed from the import actions.
///
/// [CoachConsentRoute] (`/coach-consent`, iPhone only) is the coach's
/// consent screen, top-level on the root navigator: every way into the
/// coach asks through it ([_askCoachConsent]) until consent is given.
///
/// [PaywallRoute] (`/subscribe`, iPhone only) is Steady's paywall (#183),
/// top-level on the root navigator too. **Every way into the coach goes
/// through [_unlockCoach]**: the paywall first while the store says this
/// Apple Account isn't subscribed, then the consent screen, so nobody
/// agrees to send data for a feature they haven't chosen.
///
/// [FoodEstimateConsentRoute] (`/food-consent`, iPhone only) is the
/// food-estimate consent screen (#203), top-level on the root navigator.
/// **Every way into a food estimate goes through [unlockFoodEstimate]**:
/// the same paywall step as the coach ([_unlockPaid]), then this consent,
/// its own answer, not the coach's.
///
/// [GroupsRoute] (`/groups`) and [GroupRoute] (`/groups/<groupId>`) are the
/// Groups tab (#431), iPhone only: one page, showing one group or another.
/// [StartGroupRoute], [JoinGroupRoute] and [GroupInviteRoute] (#410) present
/// over the shell. Starting and joining ask for the Groups consent first
/// ([GroupsConsentRoute]).
///
/// [OnboardingRoute] (`/onboarding`, iPhone only) is the first-launch
/// flow, top-level on the root navigator in place of the shell. The app
/// root goes there once per launch when it's due (`onboarding.dart`); no
/// redirect sends anyone there.
///
/// [SettingsRoute] (`/settings`) hosts "About me" (iPhone, opening
/// [AboutMeRoute] at `/settings/about-me`), Apple Health, "Cravings" and
/// "Charles, your AI coach" (iPhone), "Sample data" and the data export
/// (and, in debug builds, the Developer card). [CravingRoute] (`/craving`, iPhone only)
/// is the craving flow, pushed from the Today screen's "Having a craving?"
/// button.
library;

import 'dart:async';

import 'package:account_presentation/account_presentation.dart';
import 'package:analytics/analytics.dart';
import 'package:announcements_domain/announcements_domain.dart'
    show Announcement;
import 'package:announcements_presentation/announcements_presentation.dart'
    show AnnouncementBox, announcementCandidatesProvider, showAnnouncementSheet;
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_domain/coach_domain.dart' show CoachSessionKind;
import 'package:coach_presentation/coach_presentation.dart';
import 'package:cravings_presentation/cravings_presentation.dart';
import 'package:dance_video_presentation/dance_video_presentation.dart';
import 'package:data_export_presentation/data_export_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart'
    show FoodEstimateNotSubscribedFailure, FoodWriteAccess;
import 'package:food_log_presentation/food_log_presentation.dart'
    show
        AddSheet,
        AddSheetChoice,
        CreateMealModule,
        FoodEntryModule,
        FoodEstimateConsentModule,
        FoodEstimatesSettingsCard,
        FoodLogModule,
        FoodLogStart,
        FoodPhotoModule,
        FoodTodayCard,
        QuickLogged,
        SavedFoodsModule,
        SavedFoodsSection,
        SavedFoodsSettingsCard,
        askEstimateNotificationsOnce,
        foodEntriesForDayProvider,
        foodEstimateConsentGivenProvider,
        foodEstimateNotificationsProvider,
        foodLogSupportAvailableProvider,
        foodPhotosAvailableProvider,
        readFoodEstimateConsent,
        showAddSheet,
        showFoodLoggedBanner;
import 'package:go_router/go_router.dart';
import 'package:groups_presentation/groups_presentation.dart'
    show
        GroupInviteModule,
        GroupNotice,
        GroupNoticeKind,
        GroupRulesModule,
        GroupsConsentModule,
        GroupsHomeModule,
        GroupsSettingsCard,
        JoinGroupModule,
        ManageGroupModule,
        StartGroupModule,
        WaveNotificationsModule,
        WaveNotificationsSettings,
        groupsSupportAvailableProvider,
        groupsWeekSyncProvider,
        myGroupsProvider,
        waveNotificationsSyncProvider;
import 'package:health_sync_domain/health_sync_domain.dart'
    show HealthWriteStatus;
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:pdf_import_presentation/pdf_import_presentation.dart';
import 'package:reminder_presentation/reminder_presentation.dart'
    show CheckInReminderSettingsCard;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show LucideIcons;
import 'package:steady/about_card.dart';
import 'package:steady/announcements.dart';
import 'package:steady/app_shell.dart';
import 'package:steady/appearance_card.dart';
import 'package:steady/apple_health_card.dart';
import 'package:steady/cal_ai_import_card.dart';
import 'package:steady/developer_card.dart';
import 'package:steady/groups_links.dart';
import 'package:steady/groups_sync.dart';
import 'package:steady/health_access.dart';
import 'package:steady/new_stickers.dart';
import 'package:steady/notifications.dart';
import 'package:steady/notifications_page.dart';
import 'package:steady/onboarding.dart';
import 'package:steady/onboarding_promise.dart';
import 'package:steady/onboarding_workouts.dart';
import 'package:steady/privacy_card.dart';
import 'package:steady/providers.dart';
import 'package:steady/review_prompt.dart';
import 'package:steady/sample_data_card.dart';
import 'package:steady/story_share.dart';
import 'package:steady/story_video.dart';
import 'package:steady/today_screen.dart';
import 'package:steady/usage_sharing_card.dart';
import 'package:steady/weekly_recap_entry.dart';
import 'package:steady/weekly_recap_page.dart';
import 'package:steady/workout_reminders.dart';
import 'package:subscription_presentation/subscription_presentation.dart';
import 'package:ui_kit/ui_kit.dart' show GlassIconButton, SteadyTabBar;
import 'package:workouts_domain/workouts_domain.dart' show LoggedWorkout;
import 'package:workouts_presentation/workouts_presentation.dart';

part 'app_router.g.dart';

/// The root navigator, above the shell. Routes that present over the shell
/// and its tab bar ([CravingRoute]) name it as their `$parentNavigatorKey`.
final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// The app's single [GoRouter].
///
/// A provider rather than a global so redirects can read other providers
/// later without a second DI path (CLAUDE.md §5). `keepAlive`: rebuilding it
/// would reset navigation state.
///
/// `initialLocation` is only the fallback. On a cold start from a deep link
/// the platform's initial route (e.g. `/checkin/2026-10-19`) wins, because
/// `overridePlatformDefaultLocation` is left `false`.
///
/// The top-level `redirect`s are [redirectMalformedCheckIn] and
/// [redirectGroupInvite]. The iCloud
/// account status never redirects (CLAUDE.md §7: a banner, not a gate).
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    routes: $appRoutes,
    redirect: (_, state) =>
        redirectGroupInvite(state.uri) ?? redirectMalformedCheckIn(state.uri),
  );
  ref.onDispose(router.dispose);
  return router;
}

/// The app shell: the tab branches over the [SteadyTabBar]
/// ([AppShell]). Branch order is tab order ([appShellTabs]).
@TypedStatefulShellRoute<AppShellRoute>(
  branches: [
    TypedStatefulShellBranch<TodayBranch>(
      routes: [
        TypedGoRoute<HomeRoute>(
          path: '/',
          routes: [
            TypedGoRoute<CheckInRoute>(path: 'checkin/:date'),
            TypedGoRoute<CravingRoute>(path: 'craving'),
            TypedGoRoute<LogWeightRoute>(path: 'weight'),
            TypedGoRoute<FoodLogRoute>(path: 'food/log'),
            TypedGoRoute<FilmRoute>(path: 'film'),
            TypedGoRoute<FoodPhotoRoute>(path: 'food/photo'),
            TypedGoRoute<FoodReviewRoute>(path: 'food/review/:mealId'),
            TypedGoRoute<FoodEntryRoute>(path: 'food/entries/:entryId'),
            TypedGoRoute<SavedFoodsRoute>(path: 'food/saved'),
            TypedGoRoute<CreateMealRoute>(path: 'food/meals/new'),
            TypedGoRoute<EditMealRoute>(path: 'food/meals/:mealId'),
            TypedGoRoute<WorkoutPlanRoute>(path: 'workouts/plan'),
            TypedGoRoute<LogWorkoutRoute>(path: 'workouts/log'),
            TypedGoRoute<WorkoutLinksRoute>(path: 'workouts/links'),
            TypedGoRoute<WorkoutSetupRoute>(path: 'workouts/setup'),
            TypedGoRoute<CoachRoute>(
              path: 'coach',
              routes: [
                TypedGoRoute<CoachChatRoute>(path: 'chat'),
                TypedGoRoute<CoachTranscriptRoute>(path: 'sessions/:sessionId'),
              ],
            ),
          ],
        ),
      ],
    ),
    TypedStatefulShellBranch<WeekBranch>(
      routes: [
        TypedGoRoute<WeekRoute>(
          path: '/week',
          routes: [
            TypedGoRoute<EveryDayRoute>(path: 'days'),
            TypedGoRoute<CalorieCalculatorRoute>(path: 'calculator'),
          ],
        ),
      ],
    ),
    TypedStatefulShellBranch<GroupsBranch>(
      routes: [
        TypedGoRoute<GroupsRoute>(
          path: '/groups',
          routes: [
            TypedGoRoute<StartGroupRoute>(path: 'start'),
            TypedGoRoute<JoinGroupRoute>(path: 'join'),
          ],
        ),
        // Beside `/groups`, not under it: both are the same tab page, showing
        // another group.
        TypedGoRoute<GroupRoute>(
          path: '/groups/:groupId',
          routes: [
            TypedGoRoute<GroupInviteRoute>(path: 'invite'),
            TypedGoRoute<ManageGroupRoute>(path: 'manage'),
            TypedGoRoute<GroupRulesRoute>(path: 'rules'),
          ],
        ),
      ],
    ),
    TypedStatefulShellBranch<SettingsBranch>(
      routes: [
        TypedGoRoute<SettingsRoute>(
          path: '/settings',
          routes: [TypedGoRoute<AboutMeRoute>(path: 'about-me')],
        ),
      ],
    ),
  ],
)
class AppShellRoute extends StatefulShellRouteData {
  /// Creates the shell route.
  const AppShellRoute();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) => AppShell(
    navigationShell: navigationShell,
    showGroups: ProviderScope.containerOf(
      context,
      listen: false,
    ).read(groupsSupportAvailableProvider),
    // The + beside the bar, where food logging is bound (the iPhone, #229).
    onAddRequested:
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(foodLogSupportAvailableProvider)
        ? () {
            _tapped(context, AnalyticsButton.addSheet);
            unawaited(_openAddSheet(context));
          }
        : null,
  );
}

/// The + sheet ([AddSheet], #229), over the shell: Snap a photo (#230,
/// where photos are bound), Describe it, Search foods (#285), Scan a
/// barcode (#238), Read a label (#239) and Add by hand (Log food), then the
/// squares (#432): "Log a workout", "Create a meal", "Talk to Charles" and
/// "Having a craving?", each only where it's bound. Each choice closes the
/// sheet, then opens its screen from the shell.
///
/// Saved and recent foods (#237, [SavedFoodsSection]) log in one tap from
/// the sheet itself: it closes, Today's food and Health totals are read
/// again, and the undo banner shows above the tab bar
/// ([showFoodLoggedBanner]). Its "Edit" closes the sheet and opens
/// [SavedFoodsRoute].
Future<void> _openAddSheet(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  QuickLogged? logged;
  var editSavedFoods = false;
  final choice = await showAddSheet(
    context,
    builder: (context, choose) => Consumer(
      builder: (context, ref, _) => AddSheet(
        cairn: SmallWeekStack(today: ref.watch(checkInTodayProvider)),
        savedFoods: SavedFoodsSection(
          compact: true,
          onLogged: (food) {
            logged = food;
            choose(null);
          },
          onEditRequested: () {
            editSavedFoods = true;
            choose(null);
          },
          onHealthWriteRequested: () => _askFoodWrite(container),
          onOpenSettings: () => unawaited(_openAccountSettings(container)),
        ),
        needsSubscription: ref.watch(coachNeedsSubscriptionProvider),
        onPhotoRequested: ref.watch(foodPhotosAvailableProvider)
            ? () => choose(AddSheetChoice.photo)
            : null,
        onDescribeRequested: () => choose(AddSheetChoice.describe),
        onSearchRequested: () => choose(AddSheetChoice.search),
        onBarcodeRequested: () => choose(AddSheetChoice.barcode),
        onLabelRequested: () => choose(AddSheetChoice.label),
        onAddByHandRequested: () => choose(AddSheetChoice.byHand),
        onWorkoutRequested: ref.watch(workoutsSupportAvailableProvider)
            ? () => choose(AddSheetChoice.workout)
            : null,
        onCreateMealRequested: () => choose(AddSheetChoice.createMeal),
        onCoachRequested: ref.watch(coachSupportAvailableProvider)
            ? () => choose(AddSheetChoice.coach)
            : null,
        onCravingRequested: ref.watch(cravingSupportAvailableProvider)
            ? () => choose(AddSheetChoice.craving)
            : null,
        onClosed: () => choose(null),
      ),
    ),
  );
  if (!context.mounted) return;
  if (logged case final food?) {
    _refreshFoodReaders(container);
    showFoodLoggedBanner(
      context,
      food,
      bottom: AppShell.bottomInset(MediaQuery.paddingOf(context).bottom),
      onUndone: () => _refreshFoodReaders(container),
    );
    return;
  }
  if (editSavedFoods) {
    _tapped(context, AnalyticsButton.editSavedFoods);
    await const SavedFoodsRoute().push<void>(context);
    return;
  }
  switch (choice) {
    case AddSheetChoice.describe:
      _tapped(context, AnalyticsButton.addDescribe);
      await const FoodLogRoute().push<void>(context);
    case AddSheetChoice.search:
      _tapped(context, AnalyticsButton.addSearch);
      await const FoodLogRoute(start: FoodLogStart.search).push<void>(context);
    case AddSheetChoice.barcode:
      _tapped(context, AnalyticsButton.addBarcode);
      await const FoodLogRoute(start: FoodLogStart.barcode).push<void>(context);
    case AddSheetChoice.label:
      _tapped(context, AnalyticsButton.addLabel);
      await const FoodLogRoute(start: FoodLogStart.label).push<void>(context);
    case AddSheetChoice.byHand:
      _tapped(context, AnalyticsButton.addByHand);
      await const FoodLogRoute(start: FoodLogStart.byHand).push<void>(context);
    case AddSheetChoice.workout:
      _tapped(context, AnalyticsButton.addWorkout);
      final workout = await const LogWorkoutRoute().push<LoggedWorkout>(
        context,
      );
      if (workout != null && context.mounted) {
        showWorkoutLoggedBanner(
          context,
          workout,
          bottom: AppShell.bottomInset(MediaQuery.paddingOf(context).bottom),
        );
      }
    case AddSheetChoice.createMeal:
      _tapped(context, AnalyticsButton.addMeal);
      await const CreateMealRoute().push<void>(context);
    case AddSheetChoice.coach:
      _tapped(context, AnalyticsButton.addCoach);
      // The Coach screen itself has the paywall and then the consent (its
      // own cards), and keeps past conversations readable without either.
      await const CoachRoute().push<void>(context);
    case AddSheetChoice.craving:
      _tapped(context, AnalyticsButton.addCraving);
      await HomeRoute._craving(context, container);
    case AddSheetChoice.photo:
      _tapped(context, AnalyticsButton.addPhoto);
      // Paid, and needs consent, like Estimate: both before the camera.
      if (await unlockFoodEstimate(context, from: CoachEntry.foodEstimate) &&
          context.mounted) {
        await const FoodPhotoRoute().push<void>(context);
      }
    case null:
      break;
  }
}

/// The Today tab's branch: [HomeRoute] and what's pushed on it.
class TodayBranch extends StatefulShellBranchData {
  /// Creates the Today branch.
  const TodayBranch();
}

/// The Week tab's branch: [WeekRoute].
class WeekBranch extends StatefulShellBranchData {
  /// Creates the Week branch.
  const WeekBranch();
}

/// The Groups tab's branch (#431): [GroupsRoute], [GroupRoute] and what
/// opens over them. No tab on the Mac.
class GroupsBranch extends StatefulShellBranchData {
  /// Creates the Groups branch.
  const GroupsBranch();
}

/// The Settings branch: [SettingsRoute] and what's pushed on it
/// ([AboutMeRoute]). A tab on the Mac; on the iPhone a branch with no tab,
/// reached from the header gears (#229).
class SettingsBranch extends StatefulShellBranchData {
  /// Creates the Settings branch.
  const SettingsBranch();
}

/// `/`, the Today tab: the [TodayScreen] (issue #70). The app layer only
/// composes it from the features' cards (CLAUDE.md §2–3) and wires their
/// callbacks here: the header's gear goes to Settings
/// ([SettingsRoute]), the iCloud banner's "Open Settings" goes through the
/// account repository's platform channel, and "Having a craving?" (iPhone
/// only) opens [CravingRoute].
///
/// The coach nudge slot holds coach's [CoachNudgeCard]: on an iPhone, from
/// Friday to Sunday, when last week's weekly check-in is ready. Its "Talk
/// now" opens [CoachWeeklyRoute].
///
/// "Log weight" on Today's weight card (iPhone only) opens [LogWeightRoute].
///
/// Today's food card (iPhone only, #202) opens each entry
/// ([FoodEntryRoute]), a waiting meal's review ([FoodReviewRoute], #231)
/// and Add by hand in place of one; Log food ([FoodLogRoute]) opens from
/// the + beside the tab bar ([_openAddSheet], #229).
///
/// "Connect Apple Health" under the metric tiles (offered only before
/// Health's permission sheet has been shown) asks for Health
/// (`requestHealthAccess`, `health_access.dart`).
class HomeRoute extends GoRouteData with $HomeRoute {
  /// Creates the home route.
  const HomeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    // A new sticker (#474) shows over Today, and "Choose a friend" goes to a
    // group.
    return NewStickers(
      onFriendRequested: (id) => GroupRoute(groupId: id).go(context),
      child: TodayScreen(
        onCheckInCompleted: () {
          final takes = MediaQuery.disableAnimationsOf(context)
              ? TodayCheckIn.stillReaction
              : TodayCheckIn.reaction;
          // Maybe Apple's review prompt, once the stone has landed.
          unawaited(
            container
                .read(reviewPromptProvider.notifier)
                .stoneSaved(
                  takes: takes,
                  todayIsOnTop: () =>
                      context.mounted &&
                      container.read(routerProvider).state.matchedLocation ==
                          const HomeRoute().location &&
                      !Navigator.of(context, rootNavigator: true).canPop(),
                ),
          );
          if (!container.read(groupsSupportAvailableProvider)) return;
          container
              .read(stoneLandingProvider.notifier)
              .stoneSaved(takes: takes);
        },
        onSettingsRequested: () {
          _tapped(context, AnalyticsButton.todaySettings);
          const SettingsRoute().go(context);
        },
        onOpenAccountSettings: () {
          _tapped(context, AnalyticsButton.openICloudSettings);
          unawaited(_openAccountSettings(container));
        },
        onCravingRequested: () {
          _tapped(context, AnalyticsButton.startCraving);
          unawaited(_craving(context, container));
        },
        onShareWeekRequested: (day) {
          _tapped(context, AnalyticsButton.shareStory);
          unawaited(
            showStoryShareDialog(
              context,
              day: day,
              onDanceWithCharles: _danceWithCharles(
                context,
                AnalyticsButton.danceFromShare,
              ),
            ),
          );
        },
        // Last week's recap (#456), on Friday and Saturday.
        onWeeklyRecapRequested: () =>
            _openWeeklyRecap(context, AnalyticsButton.recapFromToday),
        onLogWeightRequested: () =>
            unawaited(const LogWeightRoute().push<void>(context)),
        onOpenMetric: (metric) => _openMetric(context, metric),
        // The workout week (#294): renders nothing where it isn't bound (the
        // Mac) and until there's a plan or a workout this week. "Plan" opens
        // the plan screen (#292); each answer to its question is a usage
        // event (which one, never which workout).
        workouts: (day) => TodayWorkoutsCard(
          day: day,
          onOpenPlan: () =>
              unawaited(const WorkoutPlanRoute().push<void>(context)),
          onAnswered: ({required yes}) => container
              .read(analyticsProvider)
              .record(AnalyticsEvent.workoutAnswered(yes: yes)),
        ),
        // Today's food (#202): renders nothing where food logging isn't
        // bound (the Mac). Its form follows screen 2's answer, and the day's
        // macros come from the same Health read as the tiles (#232).
        foodLog: (day) => Consumer(
          builder: (context, ref, _) {
            final window = healthHistoryWindow(day);
            final health = ref.watch(
              healthDayTotalsProvider(window.start, window.end),
            );
            return FoodTodayCard(
              day: day,
              compact: ref.watch(todayFoodCardCompactProvider),
              macrosEaten: macrosEatenOn(day, health.value),
              photosAvailable: ref.watch(foodPhotosAvailableProvider),
              // No button of its own: logging opens from the + (#229).
              onEntrySelected: (id) {
                _tapped(context, AnalyticsButton.openFoodEntry);
                unawaited(FoodEntryRoute(entryId: id).push<void>(context));
              },
              // Waiting meals (#231): Review, and Add by hand in their place.
              onReviewRequested: (id) {
                _tapped(context, AnalyticsButton.reviewFoodEstimate);
                unawaited(FoodReviewRoute(mealId: id).push<void>(context));
              },
              onAddByHandRequested: (id) {
                _tapped(context, AnalyticsButton.estimateByHand);
                unawaited(
                  FoodLogRoute(
                    start: FoodLogStart.byHand,
                    replacing: id,
                  ).push<void>(context),
                );
              },
              // Try again on a meal refused for no subscription or consent.
              onUnlockRequested: (failure) async {
                _tapped(context, AnalyticsButton.unlockFoodEstimate);
                if (failure is FoodEstimateNotSubscribedFailure &&
                    container.read(subscriptionSupportAvailableProvider)) {
                  // The proxy knew of a lapse first: read the status again, so
                  // the Coach tab follows, then show the paywall whatever the
                  // cached status said.
                  await container
                      .read(subscriptionStatusControllerProvider.notifier)
                      .refreshSubscription();
                  if (!context.mounted) return false;
                  if (!await _openPaywall(
                    context,
                    from: CoachEntry.foodEstimate,
                  )) {
                    return false;
                  }
                  if (!context.mounted) return false;
                }
                return await unlockFoodEstimate(
                  context,
                  from: CoachEntry.foodEstimate,
                );
              },
            );
          },
        ),
        // Today's invite to plan the workout week (#292), for people who
        // finished onboarding without one. Left out once there's a plan, after
        // "Not now", while the workouts card shows (a workout this week) and
        // where the workout week isn't bound (`TodayScreen`).
        workoutSetup: WorkoutSetupCard(
          onPlanRequested: () =>
              unawaited(const WorkoutSetupRoute().push<void>(context)),
        ),
        onConnectHealthRequested: () {
          _tapped(context, AnalyticsButton.connectHealth);
          unawaited(
            container
                .read(healthAccessControllerProvider.notifier)
                .requestHealthAccess(),
          );
        },
        // The notification center's bell (#480): friends' waves and the rest
        // of what happened. Nothing where it isn't bound (the Mac).
        notifications: NotificationBell(
          onPressed: () {
            _tapped(context, AnalyticsButton.openNotifications);
            unawaited(const NotificationsRoute().push<void>(context));
          },
        ),
        // Renders nothing on the Mac, and nothing on the iPhone unless the
        // weekly check-in is ready (check-in data only, #81).
        coachNudge: CoachNudgeCard(
          onTalkNow: () {
            _tapped(context, AnalyticsButton.talkNow);
            unawaited(_talkNow(context));
          },
        ),
        // Renders nothing unless there's something new for this person
        // (iPhone only, `announcements.dart`).
        announcement: AnnouncementBox(
          onOpen: (announcement) {
            _tapped(context, AnalyticsButton.openAnnouncement);
            switch (openAnnouncement(announcement)) {
              case AnnouncementDestination.addSheet:
                unawaited(_openAddSheet(context));
              case AnnouncementDestination.groups:
                const GroupsRoute().go(context);
              case AnnouncementDestination.groupsConsent:
                unawaited(_askGroupsConsent(context));
              // Already there.
              case AnnouncementDestination.today || null:
                break;
            }
          },
        ),
      ),
    );
  }

  /// The nudge's "Talk now": the paywall first while not subscribed
  /// (#183), then the consent screen unless consent is given (#153), then
  /// the weekly session. "Not now" on either leaves Today as it was.
  static Future<void> _talkNow(BuildContext context) async {
    if (!await _unlockCoach(context, from: CoachEntry.talkNow)) return;
    if (!context.mounted) return;
    await const CoachWeeklyRoute().push<void>(context);
  }

  /// Opens the craving flow, then refreshes the weekly line however it
  /// closes (the flow may have saved a check-in after its own refresh).
  static Future<void> _craving(
    BuildContext context,
    ProviderContainer container,
  ) async {
    await const CravingRoute().push<void>(context);
    container.invalidate(cravingWeekControllerProvider);
  }

  /// Opens the iCloud settings. There is no UI for a failure, so an `Err`
  /// is reported through [FlutterError.reportError] rather than dropped.
  static Future<void> _openAccountSettings(ProviderContainer container) async {
    final result = await container
        .read(accountStatusRepositoryProvider)
        .openAccountSettings();
    result.fold<void>(
      (failure) => FlutterError.reportError(
        FlutterErrorDetails(
          exception: failure,
          library: 'steady app_router',
          context: ErrorDescription('while opening the iCloud settings'),
        ),
      ),
      (_) {},
    );
  }
}

/// Re-reads everything that shows imported (Cal AI) days: the Week tab's
/// history, Today's metric tiles, and the week cards (the share card's
/// opt-in calories).
void _invalidateImportReaders(ProviderContainer container) => container
  ..invalidate(metricsHistoryControllerProvider)
  ..invalidate(todayMetricsProvider)
  ..invalidate(weekCardControllerProvider);

/// `/week`, the Week tab ([MetricsHistoryModule]): this week's stack, a
/// usual day's numbers, the workouts and the weeks before (#493).
class WeekRoute extends GoRouteData with $WeekRoute {
  /// Creates the Week route.
  const WeekRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    void openRecap() =>
        _openWeeklyRecap(context, AnalyticsButton.recapFromWeek);
    return Consumer(
      builder: (context, ref, _) {
        final today = ref.watch(checkInTodayProvider);
        // Last week's recap (#456), on Friday and Saturday: from its stack
        // on the far hill, and from the first row.
        final recap = weeklyRecapShows(ref);
        return MetricsHistoryModule(
          today: today,
          scene: WeekLandscape(
            today: today,
            maxWidth: MetricsHistoryModule.maxWidth,
            onLastWeekRequested: recap ? openRecap : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                GlassIconButton(
                  key: const Key('openCalculatorButton'),
                  icon: LucideIcons.calculator,
                  semanticLabel: 'Calorie calculator',
                  onPressed: () {
                    _tapped(context, AnalyticsButton.weekCalculator);
                    const CalorieCalculatorRoute().go(context);
                  },
                ),
                GlassIconButton(
                  key: const Key('openSettingsButton'),
                  icon: LucideIcons.settings,
                  semanticLabel: 'Settings',
                  onPressed: () {
                    _tapped(context, AnalyticsButton.weekSettings);
                    const SettingsRoute().go(context);
                  },
                ),
              ],
            ),
          ),
          onOpenRecap: recap ? openRecap : null,
          // The workout week (#294): renders nothing where it isn't bound
          // (the Mac). "Edit plan" opens the plan screen.
          workouts: WeekWorkoutsCard(
            day: today,
            onEditPlan: () =>
                unawaited(const WorkoutPlanRoute().push<void>(context)),
          ),
          // Last week isn't shown twice.
          weeksBefore: WeeksBefore(today: today, skipLastWeek: recap),
          onSeeEveryDay: () => const EveryDayRoute().go(context),
          onOpenCalculator: () {
            _tapped(context, AnalyticsButton.weekCalculatorRow);
            const CalorieCalculatorRoute().go(context);
          },
          onOpenMetric: (metric) => _openMetric(context, metric),
          // Weight (#351) is Apple Health's, so only where there's a Health
          // to read: the Mac has no weight row and no screen.
          onOpenWeight: ref.watch(metricsHealthKitRepositoryProvider) == null
              ? null
              : () => _openMetric(context, null),
        );
      },
    );
  }

  /// Opens the import flow, then refreshes what shows imported days however
  /// it closes. Refreshing on return rather than on completion also covers
  /// leaving mid-commit, when the days are written but the import screen is
  /// gone before it can report completion.
  static Future<void> _import(
    BuildContext context,
    ProviderContainer container,
  ) async {
    await const ImportRoute().push<void>(context);
    _invalidateImportReaders(container);
  }
}

/// `/week/days`, every day's numbers ([EveryDayModule]), inside the Week tab
/// (#493).
class EveryDayRoute extends GoRouteData with $EveryDayRoute {
  /// Creates the route.
  const EveryDayRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => Consumer(
    builder: (context, ref, _) => EveryDayModule(
      today: ref.watch(checkInTodayProvider),
      onClosed: () => const WeekRoute().go(context),
      onOpenMetric: (metric, day) => _openMetric(context, metric, day: day),
      onOpenWeight: ref.watch(metricsHealthKitRepositoryProvider) == null
          ? null
          : (day) => _openMetric(context, null, day: day),
    ),
  );
}

/// `/week/calculator`, the calorie calculator ([CalorieCalculatorModule],
/// #532), inside the Week tab. What's entered never leaves the screen: not in
/// the route, a usage event or a store. Usage events count opens and answers.
class CalorieCalculatorRoute extends GoRouteData with $CalorieCalculatorRoute {
  /// Creates the route.
  const CalorieCalculatorRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => Consumer(
    builder: (context, ref, _) => CalorieCalculatorModule(
      today: ref.watch(checkInTodayProvider),
      onClosed: () => const WeekRoute().go(context),
      onLinkRequested: (link) =>
          unawaited(ref.read(appLinkOpenerProvider)(link)),
      onAnswered: () => _tapped(context, AnalyticsButton.calculatorShow),
    ),
  );
}

/// `/settings`, Settings (a tab on the Mac; on the iPhone, reached from the
/// header gears, #229): the settings screen (`DataExportModule`),
/// with "About me" first ([AboutMeSettingsCard], iPhone only, opening
/// [AboutMeRoute]), the Apple Health section ([AppleHealthCard]), "Cravings"
/// ([CravingSettingsCard], iPhone only), "Coach" ([CoachSettingsCard],
/// iPhone only), "Cal AI import" ([CalAiImportCard], #370: the PDF import,
/// no longer on the + sheet or Week's header), "Sample data"
/// ([SampleDataCard], shown only while the sample export's days are in the
/// store), "Privacy" ([PrivacyCard], the
/// privacy policy link App Store guideline 5.1.1(i) asks for), "Usage
/// sharing" ([UsageSharingCard], builds with a PostHog key) and the
/// debug-only Developer
/// card ([developerSettingsSections]) composed in above the export.
///
/// The root of its own tab, so there's nothing to pop: back switches to
/// the Today tab, on a cold start straight to `/settings` too.
class SettingsRoute extends GoRouteData with $SettingsRoute {
  /// Creates the settings route.
  const SettingsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => DataExportModule(
    onBack: () =>
        context.canPop() ? context.pop() : const HomeRoute().go(context),
    sections: [
      // Onboarding's answers, to change later (screen 7 says "You can
      // change it later in Settings"). iPhone only, like onboarding.
      if (ProviderScope.containerOf(
        context,
        listen: false,
      ).read(onboardingSupportAvailableProvider))
        AboutMeSettingsCard(
          onOpen: () {
            _tapped(context, AnalyticsButton.aboutMe);
            unawaited(const AboutMeRoute().push<void>(context));
          },
        ),
      // Light or dark, and the change at 6 PM (#489).
      const AppearanceCard(),
      // The evening check-in notification (#211). Renders nothing on macOS.
      const CheckInReminderSettingsCard(),
      // The workout plan and what counts toward it (#292). Renders nothing
      // where the workout week isn't bound.
      WorkoutsSettingsCard(
        onEditPlanRequested: () =>
            unawaited(const WorkoutPlanRoute().push<void>(context)),
        onWhatCountsRequested: () =>
            unawaited(const WorkoutLinksRoute().push<void>(context)),
      ),
      const AppleHealthCard(),
      // Both render nothing on macOS.
      const CravingSettingsCard(),
      // The subscription's state, Manage and Restore (#183). iPhone only.
      SubscriptionSettingsCard(
        foodEstimates: ProviderScope.containerOf(
          context,
          listen: false,
        ).read(foodLogSupportAvailableProvider),
        onPlansRequested: () {
          _tapped(context, AnalyticsButton.seePlans);
          unawaited(
            _openPaywall(context, from: CoachEntry.settingsSubscription),
          );
        },
        onLinkRequested: (uri) => unawaited(
          ProviderScope.containerOf(
            context,
            listen: false,
          ).read(appLinkOpenerProvider)(uri),
        ),
      ),
      // Its switch, turned on, asks through the paywall (while not
      // subscribed) and the consent screen.
      CoachSettingsCard(
        onConsentRequested: () {
          _tapped(context, AnalyticsButton.turnOnCoach);
          unawaited(_unlockCoach(context, from: CoachEntry.settingsCoach));
        },
      ),
      // Food estimates (#203): the same way in as an estimate, through the
      // paywall (while not subscribed) and its own consent screen. Renders
      // nothing where food logging isn't bound.
      FoodEstimatesSettingsCard(
        onConsentRequested: () {
          _tapped(context, AnalyticsButton.turnOnFoodEstimates);
          unawaited(
            unlockFoodEstimate(context, from: CoachEntry.settingsFoodEstimates),
          );
        },
      ),
      // Saved foods (#237): how many, edit them, delete them all. Renders
      // nothing where food logging isn't bound.
      SavedFoodsSettingsCard(
        onEditRequested: () {
          _tapped(context, AnalyticsButton.editSavedFoods);
          unawaited(const SavedFoodsRoute().push<void>(context));
        },
      ),
      // What Groups keeps on Steady's server, the wave notifications switch
      // (#414) for a member, and deleting it all (#412). Renders nothing where
      // Groups aren't bound.
      const GroupsSettingsCard(children: [WaveNotificationsSettings()]),
      // The Cal AI PDF import (#370), moved here from the + sheet and Week's
      // header. Same `/import` route as before.
      CalAiImportCard(
        onImportRequested: () {
          _tapped(context, AnalyticsButton.importPdf);
          unawaited(
            WeekRoute._import(
              context,
              ProviderScope.containerOf(context, listen: false),
            ),
          );
        },
      ),
      const SampleDataCard(),
      // The App Store's review page. Renders nothing off the iPhone.
      const RateSteadyCard(),
      const PrivacyCard(),
      // Open Food Facts' credit (#238, ODbL), where barcodes are looked up.
      if (ProviderScope.containerOf(
        context,
        listen: false,
      ).read(foodLogSupportAvailableProvider))
        const AboutCard(),
      // Renders nothing without a PostHog key or a known install source.
      const UsageSharingCard(),
      ...developerSettingsSections(),
    ],
  );
}

/// `/settings/about-me`: Settings → About me ([AboutMeModule], #172),
/// iPhone only. Every onboarding answer, each editable on its own.
///
/// Nested under [SettingsRoute] in the Settings branch: pushed from the
/// "About me" row, with Settings beneath it and the tab bar still up, even
/// on a cold start straight to the link. Back pops to Settings.
///
/// **Today follows each edit straight away:** after every save the editor
/// calls `onAboutMeChanged`, and this invalidates
/// `onboardingFoodTrackingProvider`, the one read of the record that
/// Today's Apple Health prompt and its empty-metrics text derive from
/// (`onboarding.dart`). Today stays mounted in its own branch, so it
/// re-reads at once; no relaunch.
///
/// Redirects to `/settings` where there's no onboarding (the Mac, and
/// tests that don't bind it), so a typed-in link can't open it where the
/// repository isn't bound.
class AboutMeRoute extends GoRouteData with $AboutMeRoute {
  /// Creates the About me route.
  const AboutMeRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(onboardingSupportAvailableProvider)
      ? null
      : const SettingsRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    // A workout plan sets the activities (#293), so About me shows them
    // from the plan rather than as chips to edit.
    return Consumer(
      builder: (context, ref, _) => AboutMeModule(
        onBack: () => context.canPop()
            ? context.pop()
            : const SettingsRoute().go(context),
        // Today's tracking-driven cards all read this one provider.
        onAboutMeChanged: () =>
            container.invalidate(onboardingFoodTrackingProvider),
        planActivities: ref.watch(aboutMePlanActivitiesProvider).value,
      ),
    );
  }
}

/// `/onboarding`: the first-launch flow ([OnboardingModule], #161), iPhone
/// only.
///
/// Top-level, and gone to (not pushed) by the app root once per launch
/// when it's due (`onboarding.dart`), so it replaces the shell: no tab bar,
/// and nothing beneath it for a system back to pop to. Finishing and "Not
/// now" both go to Today ([HomeRoute]); onboarding is marked done before
/// either is called, and nothing brings the flow back on its own.
///
/// Its callbacks: "Not now" sends `onboarding_exited` with the screen's
/// code (`unknown` when the stored answers couldn't be read), and screen
/// 3's answer sends `onboarding_source`, both through `analyticsProvider`
/// (usage sharing's own gating, `usage_sharing.dart`). Screen 4
/// asks for Apple Health (`requestHealthAccess`), and screen 8 asks for the
/// coach's consent through [CoachConsentRoute] ([_askCoachConsent]).
///
/// Redirects home where there's no onboarding (the Mac, and tests that
/// don't bind it), so a typed-in link can't open it there.
@TypedGoRoute<OnboardingRoute>(path: '/onboarding')
class OnboardingRoute extends GoRouteData with $OnboardingRoute {
  /// Creates the onboarding route.
  const OnboardingRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(onboardingSupportAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    void toToday() {
      // Screen 2's answer decides Today's Cal AI card and empty-metrics
      // text, and announcements wait until onboarding is done.
      container
        ..invalidate(onboardingFoodTrackingProvider)
        ..invalidate(announcementCandidatesProvider);
      const HomeRoute().go(context);
    }

    final analytics = container.read(analyticsProvider);
    return OnboardingModule(
      onFinished: () {
        analytics.record(AnalyticsEvent.onboardingFinished);
        toToday();
      },
      onStepShown: (step) => analytics.record(
        AnalyticsEvent.onboardingStepViewed(step: step.name),
      ),
      onLeft: (at) {
        analytics.record(AnalyticsEvent.onboardingExited(step: at?.name));
        toToday();
      },
      onSourceChosen: (code) =>
          analytics.record(AnalyticsEvent.onboardingSource(source: code)),
      // Existing users were shown Health's sheet before workouts were read,
      // so `requestHealthAccess` won't ask them again: ask for workouts
      // alone too (a no-op where iOS has already shown it).
      onHealthRequested: () async {
        final access = container.read(healthAccessControllerProvider.notifier);
        await access.requestHealthAccess();
        final workouts = await access.requestWorkoutAccess();
        if (workouts case Err(:final failure)) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: failure,
              library: 'app_router',
              context: ErrorDescription('while asking for workout access'),
            ),
          );
        }
      },
      // Screen 5's plan and screen 9's reminders (#293).
      workouts: onboardingWorkoutsFor(container),
      onWorkoutRemindersChosen: ({required morning, required evening}) =>
          changeWorkoutReminderSwitches(
            container,
            morning: morning,
            evening: evening,
          ),
      onWorkoutRemindersRead: () => readWorkoutReminderSwitches(container),
      // Screen 9's promise and screen 10's evening reminder (#403).
      promise: onboardingPromiseFor(container),
      // Screen 8: the paywall first while not subscribed, then consent.
      onConsentRequested: () =>
          _unlockCoach(context, from: CoachEntry.onboarding),
    );
  }
}

/// `/` where this device has no coach, else `null` (stay put).
///
/// Shared by [CoachRoute] and [CoachWeeklyRoute] so the two can't drift
/// apart: the Mac must be able to reach neither, including by a typed-in
/// link.
String? _homeWhereNoCoach(BuildContext context) =>
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(coachSupportAvailableProvider)
    ? null
    : const HomeRoute().location;

/// `/coach`, Talk to Charles (iPhone only, #80, #433): [CoachHomeModule], to
/// start a chat ([CoachChatRoute]) or read a past one
/// ([CoachTranscriptRoute]).
///
/// On the root navigator, over the shell and its tab bar, and nested under
/// [HomeRoute]: the + sheet pushes it, so back returns to the tab the person
/// was on, and a link or a fallback here has Today beneath it.
///
/// Where the coach doesn't exist (the Mac, `coachSupportAvailableProvider`
/// `false`) it redirects to `/`, and so does every route under it (a
/// parent's redirect runs for its children too), so no coach screen can
/// open there, even from a typed-in link.
class CoachRoute extends GoRouteData with $CoachRoute {
  /// Creates the Talk to Charles route.
  const CoachRoute();

  /// Presents it over the shell and its tab bar.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoCoach(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => Consumer(
    builder: (context, ref, _) => CoachHomeModule(
      onBack: () =>
          context.canPop() ? context.pop() : const HomeRoute().go(context),
      onChatRequested: () {
        _tapped(context, AnalyticsButton.startChat);
        unawaited(const CoachChatRoute().push<void>(context));
      },
      onWeeklyRequested: () {
        _tapped(context, AnalyticsButton.startWeeklyCheckIn);
        unawaited(const CoachWeeklyRoute().push<void>(context));
      },
      // "Turn on your AI coach": the screen follows the answer by itself.
      onConsentRequested: () {
        _tapped(context, AnalyticsButton.turnOnCoach);
        unawaited(_unlockCoach(context, from: CoachEntry.coachScreen));
      },
      onSessionSelected: (id) {
        _tapped(context, AnalyticsButton.openPastSession);
        unawaited(CoachTranscriptRoute(sessionId: id).push<void>(context));
      },
      // Not subscribed (never, or lapsed): the subscription's card in place
      // of the chat and the weekly check-in, in place of "Turn on your
      // AI coach" too. Past sessions stay readable below it.
      lockedCard: ref.watch(coachNeedsSubscriptionProvider)
          ? CoachSubscriptionCard(
              onPlansRequested: () {
                _tapped(context, AnalyticsButton.seePlans);
                unawaited(_openPaywall(context, from: CoachEntry.coachScreen));
              },
            )
          : null,
    ),
  );
}

/// `/coach/chat`: a new chat with the coach ([CoachSessionModule]).
///
/// Presented on the root navigator, over the shell and its tab bar: the
/// message box sits where the bar would. Closing returns to Talk to
/// Charles; the session finishes its summary in the background and
/// refreshes the list there itself.
class CoachChatRoute extends GoRouteData with $CoachChatRoute {
  /// Creates the chat route.
  const CoachChatRoute();

  /// Presents the chat over the shell, like [CoachRoute].
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) => CoachSessionModule(
    onClosed: () =>
        context.canPop() ? context.pop() : const CoachRoute().go(context),
    // Opened without consent (a link, say): the session starts by itself
    // once it's allowed.
    onConsentRequested: () =>
        unawaited(_unlockCoach(context, from: CoachEntry.session)),
    onSubscriptionRequested: _subscribeFromSession(context),
  );
}

/// `/weekly-check-in`: the weekly 5-minute session (#81,
/// [CoachSessionModule] with `CoachSessionKind.weekly`), iPhone only.
///
/// Top-level, on the root navigator over the shell, because it's opened
/// from two places: the Today nudge's "Talk now" and Talk to Charles's
/// weekly card. Closing returns to whichever opened it. Redirects home
/// where the coach doesn't exist (the Mac), like [CoachRoute].
@TypedGoRoute<CoachWeeklyRoute>(path: '/weekly-check-in')
class CoachWeeklyRoute extends GoRouteData with $CoachWeeklyRoute {
  /// Creates the weekly session's route.
  const CoachWeeklyRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoCoach(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => CoachSessionModule(
    kind: CoachSessionKind.weekly,
    onClosed: () =>
        context.canPop() ? context.pop() : const CoachRoute().go(context),
    onConsentRequested: () =>
        unawaited(_unlockCoach(context, from: CoachEntry.session)),
    onSubscriptionRequested: _subscribeFromSession(context),
  );
}

/// Every way into the coach (#183): the paywall ([PaywallRoute]) first
/// while the store says this Apple Account has no active subscription, then
/// the consent screen ([_askCoachConsent]) unless consent is given
/// ([_unlockPaid]). Completes with `true` once both are settled, `false` if
/// the person said "Not now" to either. [from] is the way in, for usage
/// sharing.
Future<bool> _unlockCoach(BuildContext context, {required CoachEntry from}) =>
    _unlockPaid(
      context,
      from: from,
      consentGiven: (container) =>
          readCoachConsent(container.read(coachConsentGivenProvider.future)),
      askConsent: (context) => _askCoachConsent(context, from: from),
    );

/// Every way into a food estimate (#203): Log food's Estimate (#202) and
/// Settings → Food estimates' switch (Snap a photo comes with #230):
/// the paywall ([PaywallRoute]) first while the store says this Apple
/// Account has no active subscription, then the food-estimate consent
/// screen ([_askFoodEstimateConsent]) unless that consent is given
/// ([_unlockPaid]). Completes with `true` once both are settled, so the
/// caller can go on to the estimate, and `false` if the person said "Not
/// now" to either, or where food logging isn't bound (the Mac), where it
/// shows nothing. [from] is the way in ([CoachEntry.foodEstimate] for an
/// estimate), for usage sharing.
///
/// Adding by hand never comes through here: it's free and sends nothing.
Future<bool> unlockFoodEstimate(
  BuildContext context, {
  required CoachEntry from,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!container.read(foodLogSupportAvailableProvider)) return false;
  return await _unlockPaid(
    context,
    from: from,
    consentGiven: (container) => readFoodEstimateConsent(
      container.read(foodEstimateConsentGivenProvider.future),
    ),
    askConsent: (context) => _askFoodEstimateConsent(context, from: from),
  );
}

/// The way into anything paid that sends data to Anthropic: the coach
/// ([_unlockCoach]) and food estimates ([unlockFoodEstimate]). One rule for
/// the paywall, with each feature's own consent after it:
///
/// 1. **The paywall** ([PaywallRoute]) while the store says this Apple
///    Account has no active subscription. An unknown answer (no store key,
///    an outage) doesn't stop anyone here: the proxy checks the
///    subscription itself (#182). "Not now" there ends it (`false`), and
///    the consent screen never shows.
/// 2. **The consent** ([consentGiven] says whether it's already given;
///    otherwise [askConsent] shows its screen), so nobody agrees to send
///    data for a feature they haven't chosen.
Future<bool> _unlockPaid(
  BuildContext context, {
  required CoachEntry from,
  required Future<bool> Function(ProviderContainer container) consentGiven,
  required Future<bool> Function(BuildContext context) askConsent,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final needsSubscription = await readCoachNeedsSubscription(
    supported: container.read(subscriptionSupportAvailableProvider),
    status: container.read(subscriptionStatusControllerProvider.future),
  );
  if (!context.mounted) return false;
  // "Continue free (test build)" lasts until the app is closed (#308).
  if (needsSubscription &&
      !container.read(testBuildUnlockProvider) &&
      !await _openPaywall(context, from: from)) {
    return false;
  }
  if (await consentGiven(container)) return true;
  if (!context.mounted) return false;
  return await askConsent(context);
}

/// "See plans" in a session the proxy refused as not subscribed (#182):
/// the proxy checks Apple's signed transaction itself, so it can know of a
/// lapse or a refund before the store's status here does. Reads the status
/// again (so the Coach tab locks too), then shows the paywall. `null` where
/// there's no subscription (the Mac), which hides the button.
Future<bool> Function()? _subscribeFromSession(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!container.read(subscriptionSupportAvailableProvider)) return null;
  return () async {
    await container
        .read(subscriptionStatusControllerProvider.notifier)
        .refreshSubscription();
    if (!context.mounted) return false;
    _tapped(context, AnalyticsButton.seePlans);
    return await _openPaywall(context, from: CoachEntry.session);
  };
}

/// Shows the paywall ([PaywallRoute]); completes with `true` once the
/// subscription is active, `false` for "Not now", the close button or a
/// swipe back. Records `paywall_closed` with [from], the way in.
Future<bool> _openPaywall(
  BuildContext context, {
  required CoachEntry from,
}) async {
  final analytics = _analytics(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final unlocked = await const PaywallRoute().push<bool>(context) ?? false;
  analytics.record(
    AnalyticsEvent.paywallClosed(
      from: from,
      // Continuing free on a test build isn't a subscription.
      subscribed: unlocked && !container.read(testBuildUnlockProvider),
    ),
  );
  return unlocked;
}

/// `/subscribe`: Steady's paywall ([PaywallModule], #183), iPhone only.
/// Every way into the coach opens it while not subscribed ([_unlockCoach]):
/// the Coach tab's card, the nudge's "Talk now", onboarding's screen 8, the
/// Settings switch and a session opened without one; Settings → Subscription
/// opens it directly.
///
/// Top-level, on the root navigator over the shell, like the consent
/// screen. Pops with `true` once subscribed, `false` for "Not now"; with
/// nothing to pop to (a cold start straight to the link), subscribing goes
/// to the Coach tab and "Not now" home. Redirects home where there's no
/// subscription (the Mac).
@TypedGoRoute<PaywallRoute>(path: '/subscribe')
class PaywallRoute extends GoRouteData with $PaywallRoute {
  /// Creates the paywall's route.
  const PaywallRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(subscriptionSupportAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) => PaywallModule(
    privacyPolicyUrl: privacyPolicyUrl,
    // The food line only where food logging exists (#203).
    foodEstimates: ProviderScope.containerOf(
      context,
      listen: false,
    ).read(foodLogSupportAvailableProvider),
    onSubscribed: () =>
        context.canPop() ? context.pop(true) : const CoachRoute().go(context),
    onNotNow: () =>
        context.canPop() ? context.pop(false) : const HomeRoute().go(context),
    onLinkRequested: (uri) => unawaited(
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appLinkOpenerProvider)(uri),
    ),
  );
}

/// Shows the consent screen ([CoachConsentRoute]); completes with `true`
/// once the person tapped "Allow and continue", `false` for "Not now",
/// the close button or a swipe back. Records `coach_consent_closed` with
/// [from], the way in.
Future<bool> _askCoachConsent(
  BuildContext context, {
  required CoachEntry from,
}) async {
  final analytics = _analytics(context);
  final given = await const CoachConsentRoute().push<bool>(context) ?? false;
  analytics.record(AnalyticsEvent.coachConsentClosed(from: from, given: given));
  return given;
}

/// Shows the food-estimate consent screen ([FoodEstimateConsentRoute]);
/// completes with `true` once the person tapped "Allow and continue",
/// `false` for "Not now", the close button or a swipe back. Records
/// `food_estimate_consent_closed` with [from], the way in.
Future<bool> _askFoodEstimateConsent(
  BuildContext context, {
  required CoachEntry from,
}) async {
  final analytics = _analytics(context);
  final given =
      await const FoodEstimateConsentRoute().push<bool>(context) ?? false;
  analytics.record(
    AnalyticsEvent.foodEstimateConsentClosed(from: from, given: given),
  );
  return given;
}

/// The app's [Analytics] (usage sharing: it sends nothing unless that's
/// on).
Analytics _analytics(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false).read(analyticsProvider);

/// Records that [button] was tapped. Called where the app wires each
/// button's callback, so features stay unaware of analytics (CLAUDE.md §5).
void _tapped(BuildContext context, AnalyticsButton button) =>
    _analytics(context).record(AnalyticsEvent.buttonTapped(button));

/// `/coach-consent`: the coach's consent screen ([CoachConsentModule],
/// #153), iPhone only. Shown before the first request from every way into
/// the coach ([_askCoachConsent]): the Coach tab's "Turn on the coach", the
/// nudge's "Talk now", a session opened without consent, and the Settings
/// switch.
///
/// Top-level, on the root navigator over the shell, because it opens from
/// Today, the Coach tab, Settings and a live session. Pops with `true`
/// after "Allow and continue" and `false` for "Not now"; whoever pushed it
/// decides what comes next. With nothing to pop to (a cold start straight
/// to the link), "Allow" goes to the Coach tab and "Not now" home. Redirects
/// home where the coach doesn't exist (the Mac), like [CoachRoute].
@TypedGoRoute<CoachConsentRoute>(path: '/coach-consent')
class CoachConsentRoute extends GoRouteData with $CoachConsentRoute {
  /// Creates the consent screen's route.
  const CoachConsentRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoCoach(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => CoachConsentModule(
    onConsentGiven: () =>
        context.canPop() ? context.pop(true) : const CoachRoute().go(context),
    onNotNow: () =>
        context.canPop() ? context.pop(false) : const HomeRoute().go(context),
  );
}

/// `/food-consent`: the food-estimate consent screen
/// ([FoodEstimateConsentModule], #203), iPhone only. Shown before the first
/// estimate from every way in ([unlockFoodEstimate]): an estimate (#202,
/// #229) and Settings → Food estimates' switch. One consent covers photos
/// and descriptions.
///
/// Top-level, on the root navigator over the shell, like the coach's. Pops
/// with `true` after "Allow and continue" and `false` for "Not now";
/// whoever pushed it decides what comes next. With nothing to pop to (a cold
/// start straight to the link), either answer goes home. Redirects home
/// where food logging isn't bound (the Mac).
@TypedGoRoute<FoodEstimateConsentRoute>(path: '/food-consent')
class FoodEstimateConsentRoute extends GoRouteData
    with $FoodEstimateConsentRoute {
  /// Creates the food-estimate consent screen's route.
  const FoodEstimateConsentRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(foodLogSupportAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(
    BuildContext context,
    GoRouterState state,
  ) => FoodEstimateConsentModule(
    onConsentGiven: () =>
        context.canPop() ? context.pop(true) : const HomeRoute().go(context),
    onNotNow: () =>
        context.canPop() ? context.pop(false) : const HomeRoute().go(context),
    onPrivacyPolicyRequested: () => unawaited(
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appLinkOpenerProvider)(privacyPolicyUrl),
    ),
  );
}

/// Whether there are Groups here at all: home where they aren't bound (the
/// Mac).
String? _homeWhereNoGroups(BuildContext context) =>
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(groupsSupportAvailableProvider)
    ? null
    : const HomeRoute().location;

/// Shows the Groups consent screen and answers whether they agreed.
///
/// A yes sends their week at once: for someone already in a group who agreed
/// again (#470), it has been paused. Today has nothing left to tell them.
Future<bool> _askGroupsConsent(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final agreed = await const GroupsConsentRoute().push<bool>(context) ?? false;
  if (agreed) {
    container.invalidate(announcementCandidatesProvider);
    startGroupsWeekSync(container.read(groupsWeekSyncProvider.notifier));
  }
  return agreed;
}

/// Opens an email about a ban, quoting [appealCode]. The address is on the
/// screen too, for anyone without a mail app.
void _emailAboutGroups(BuildContext context, String? appealCode) => unawaited(
  ProviderScope.containerOf(context, listen: false).read(appLinkOpenerProvider)(
    groupsAppealEmail(appealCode),
  ),
);

/// The Groups tab's page ([GroupsHomeModule], #431), showing [groupId], or
/// their first group.
///
/// One key for `/groups` and `/groups/<groupId>`, with no transition: picking
/// another group changes the page in place.
Page<void> _groupsPage(BuildContext context, {String? groupId}) =>
    NoTransitionPage(
      key: const ValueKey('groupsTab'),
      child: GroupsHomeModule(
        groupId: groupId,
        // Pushed, so Back returns to the group they were looking at.
        onStartRequested: () =>
            unawaited(const StartGroupRoute().push<void>(context)),
        onJoinRequested: () =>
            unawaited(const JoinGroupRoute().push<void>(context)),
        onGroupRequested: (id) => GroupRoute(groupId: id).go(context),
        onInviteRequested: (id) => GroupInviteRoute(groupId: id).go(context),
        onManageRequested: (id) => ManageGroupRoute(groupId: id).go(context),
        onSettingsRequested: () {
          _tapped(context, AnalyticsButton.groupsSettings);
          const SettingsRoute().go(context);
        },
        onConsentRequested: () => _askGroupsConsent(context),
        contactEmail: groupsContactEmail,
        onEmailRequested: (code) => _emailAboutGroups(context, code),
      ),
    );

/// A group they just started or joined gets their week at once (#411, #477).
void _sendWeekToGroups(BuildContext context) => startGroupsWeekSync(
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(groupsWeekSyncProvider.notifier),
);

/// Leaves Start or Join: back to where they were opened from, or the Groups
/// tab.
void _leaveGroupEntry(BuildContext context) =>
    context.canPop() ? context.pop() : const GroupsRoute().go(context);

/// They started or joined a group: waves can come to this iPhone from now on
/// (#414), without a question where iOS already allows notifications, and
/// Today's Groups announcement (#415) isn't for them any more.
void _enteredAGroup(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false)
    ..invalidate(announcementCandidatesProvider);
  unawaited(
    container.read(waveNotificationsSyncProvider.notifier).enteredAGroup(),
  );
}

bool _askingAboutWaves = false;

/// Shows Steady's own screen about wave notifications if it's time to, once
/// ([WaveNotificationsRoute], #414), then runs [open], which goes to the
/// group. After joining a group, or after its invite: starting one leads to
/// inviting friends first, and nobody can wave before one joins.
Future<void> _afterWaveQuestion(BuildContext context, VoidCallback open) async {
  if (_askingAboutWaves) return;
  _askingAboutWaves = true;
  try {
    final waves = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(waveNotificationsSyncProvider.notifier);
    if (await waves.shouldAskAboutWaves() && context.mounted) {
      await const WaveNotificationsRoute().push<void>(context);
    }
    if (context.mounted) open();
  } finally {
    _askingAboutWaves = false;
  }
}

/// Opens the group a tapped wave named (#414): `/groups/<groupId>`, which
/// says so when they're no longer in it, or the Groups tab when [groupId]
/// can't be one.
void openWavedGroup(GoRouter router, String groupId) => router.go(
  _groupIdShape.hasMatch(groupId)
      ? GroupRoute(groupId: groupId).location
      : const GroupsRoute().location,
);

final RegExp _groupIdShape = RegExp(
  r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// `/groups`: the Groups tab (#431), iPhone only. The person's first group,
/// or "Stack with friends". Where Groups aren't bound (the Mac) there's no
/// tab, and this and the routes under it go home (a parent's redirect runs
/// for its children too).
class GroupsRoute extends GoRouteData with $GroupsRoute {
  /// Creates the route.
  const GroupsRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoGroups(context);

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      _groupsPage(context);
}

/// `/groups/start`: Start a group ([StartGroupModule], #410). Then its
/// invite ([GroupInviteRoute]), with the group beneath it.
class StartGroupRoute extends GoRouteData with $StartGroupRoute {
  /// Creates the route.
  const StartGroupRoute();

  /// Presents it over the shell and its tab bar.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) => StartGroupModule(
    onStarted: (groupId) {
      _sendWeekToGroups(context);
      _enteredAGroup(context);
      GroupInviteRoute(groupId: groupId).go(context);
    },
    onConsentRequested: () => _askGroupsConsent(context),
    onBack: () => _leaveGroupEntry(context),
    onSeeGroups: () => const GroupsRoute().go(context),
    contactEmail: groupsContactEmail,
    onEmailRequested: (code) => _emailAboutGroups(context, code),
  );
}

/// `/groups/join`: Join a group ([JoinGroupModule], #410). Then the group.
/// An invite link opens it with the code filled in ([openGroupInvite]).
class JoinGroupRoute extends GoRouteData with $JoinGroupRoute {
  /// Creates the route.
  const JoinGroupRoute({this.$extra});

  /// The code from an invite link ([openGroupInvite]). An extra, not a
  /// parameter: a location is what gets logged.
  final InvitedCode? $extra;

  /// Presents it over the shell and its tab bar.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) => JoinGroupModule(
    initialCode: $extra?.code,
    onJoined: (groupId) {
      _sendWeekToGroups(context);
      _enteredAGroup(context);
      unawaited(
        _afterWaveQuestion(
          context,
          () => GroupRoute(groupId: groupId).go(context),
        ),
      );
    },
    onConsentRequested: () => _askGroupsConsent(context),
    onBack: () => _leaveGroupEntry(context),
    onSeeGroups: () => const GroupsRoute().go(context),
    contactEmail: groupsContactEmail,
    onEmailRequested: (code) => _emailAboutGroups(context, code),
  );
}

/// Opens Join with [code] in its field, or an empty field without one: an
/// invite link was tapped (#413). Nothing is sent, and joining still takes
/// the consent and a tap.
///
/// A sheet or dialog on top is closed, as if dismissed. From a tab, Join
/// opens with the Groups tab beneath it. A screen over the tabs, or
/// onboarding, stays under it instead, so nothing half entered is lost and
/// Back returns there. If Join is already on top, only its code changes.
void openGroupInvite(GoRouter router, String? code) {
  _rootNavigatorKey.currentState?.popUntil((route) => route.settings is Page);
  final location = const JoinGroupRoute().location;
  final extra = code == null ? null : InvitedCode(code);
  if (router.state.matchedLocation == location) {
    unawaited(router.replace<void>(location, extra: extra));
  } else if (router.routerDelegate.currentConfiguration.matches case [
    ShellRouteMatch(),
  ]) {
    router.go(location, extra: extra);
  } else {
    unawaited(router.push<void>(location, extra: extra));
  }
}

/// An invite link that reaches the router itself, which only a launch
/// straight into one could do: home, without its code. `SteadyApp` opens
/// Join over it.
String? redirectGroupInvite(Uri uri) =>
    isGroupInviteLink(uri) ? const HomeRoute().location : null;

/// `/groups/<groupId>`: the Groups tab with that group picked. Where a wave in
/// the notification center and a wave's push lead. An ID they have no group
/// for says they're no longer in it.
class GroupRoute extends GoRouteData with $GroupRoute {
  /// Creates the route for [groupId].
  const GroupRoute({required this.groupId});

  /// The group's random ID. Never recorded (`screen_tracking.dart`).
  final String groupId;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoGroups(context);

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      _groupsPage(context, groupId: groupId);
}

/// `/groups/<groupId>/invite`: the group's invite code ([GroupInviteModule],
/// #410). The code is never part of the location.
class GroupInviteRoute extends GoRouteData with $GroupInviteRoute {
  /// Creates the route for [groupId].
  const GroupInviteRoute({required this.groupId});

  /// Presents it over the shell and its tab bar.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  /// The group's random ID.
  final String groupId;

  @override
  Widget build(BuildContext context, GoRouterState state) => GroupInviteModule(
    groupId: groupId,
    // Back to Manage group when it was opened from there, else the group.
    onDone: () => unawaited(
      _afterWaveQuestion(context, () => _leaveToGroup(context, groupId)),
    ),
    onConsentRequested: () => _askGroupsConsent(context),
    contactEmail: groupsContactEmail,
    onEmailRequested: (code) => _emailAboutGroups(context, code),
    linkFor: groupInviteLink,
  );
}

/// Leaves a screen about a group: back to where it was opened from, or the
/// group itself.
void _leaveToGroup(BuildContext context, String groupId) =>
    context.canPop() ? context.pop() : GroupRoute(groupId: groupId).go(context);

/// `/groups/<groupId>/manage`: Manage group ([ManageGroupModule], #412), for
/// everyone in it. Leaving it goes to the Groups tab.
class ManageGroupRoute extends GoRouteData with $ManageGroupRoute {
  /// Creates the route for [groupId].
  const ManageGroupRoute({required this.groupId});

  /// Presents it over the shell and its tab bar.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  /// The group's random ID.
  final String groupId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return ManageGroupModule(
      groupId: groupId,
      onInviteRequested: () => unawaited(
        // A code made there is one that can be turned off here.
        GroupInviteRoute(groupId: groupId)
            .push<void>(context)
            .then((_) => container.invalidate(myGroupsProvider)),
      ),
      onRulesRequested: () =>
          unawaited(GroupRulesRoute(groupId: groupId).push<void>(context)),
      onLeft: () => const GroupsRoute().go(context),
      onBack: () => _leaveToGroup(context, groupId),
      onConsentRequested: () => _askGroupsConsent(context),
      contactEmail: groupsContactEmail,
      onEmailRequested: (code) => _emailAboutGroups(context, code),
    );
  }
}

/// `/groups/<groupId>/rules`: Group rules ([GroupRulesModule], #412).
class GroupRulesRoute extends GoRouteData with $GroupRulesRoute {
  /// Creates the route for [groupId].
  const GroupRulesRoute({required this.groupId});

  /// Presents it over the shell and its tab bar.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  /// The group's random ID.
  final String groupId;

  @override
  Widget build(BuildContext context, GoRouterState state) => GroupRulesModule(
    groupId: groupId,
    onBack: () => _leaveToGroup(context, groupId),
    onSeeGroups: () => const GroupsRoute().go(context),
    onConsentRequested: () => _askGroupsConsent(context),
    contactEmail: groupsContactEmail,
    onEmailRequested: (code) => _emailAboutGroups(context, code),
  );
}

/// `/groups-consent`: what a group sees and what Steady's server keeps
/// ([GroupsConsentModule], #409), iPhone only. Shown before someone starts
/// or joins their first group ([StartGroupRoute], [JoinGroupRoute]).
///
/// Top-level, on the root navigator over the shell, like the coach's. Pops
/// with `true` after "Agree and continue" and `false` for "Not now". With
/// nothing to pop to (a cold start straight to the link), either answer goes
/// home. Redirects home where Groups aren't bound (the Mac).
@TypedGoRoute<GroupsConsentRoute>(path: '/groups-consent')
class GroupsConsentRoute extends GoRouteData with $GroupsConsentRoute {
  /// Creates the Groups consent screen's route.
  const GroupsConsentRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoGroups(context);

  @override
  Widget build(
    BuildContext context,
    GoRouterState state,
  ) => GroupsConsentModule(
    onConsentGiven: () =>
        context.canPop() ? context.pop(true) : const HomeRoute().go(context),
    onNotNow: () =>
        context.canPop() ? context.pop(false) : const HomeRoute().go(context),
    onPrivacyPolicyRequested: () => unawaited(
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appLinkOpenerProvider)(privacyPolicyUrl),
    ),
  );
}

/// `/wave-notifications`: why Steady would notify about waves, before iOS
/// asks ([WaveNotificationsModule], #414), iPhone only. Shown once, by
/// [_afterWaveQuestion].
///
/// Top-level, on the root navigator over the shell. With nothing to pop to
/// (a cold start straight to the link) it leads to the Groups tab. Redirects
/// home where Groups aren't bound (the Mac).
@TypedGoRoute<WaveNotificationsRoute>(path: '/wave-notifications')
class WaveNotificationsRoute extends GoRouteData with $WaveNotificationsRoute {
  /// Creates the route.
  const WaveNotificationsRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoGroups(context);

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      WaveNotificationsModule(
        onDone: () =>
            context.canPop() ? context.pop() : const GroupsRoute().go(context),
      );
}

/// `/coach/sessions/<id>`: one past session's transcript, read-only
/// ([CoachTranscriptModule]).
class CoachTranscriptRoute extends GoRouteData with $CoachTranscriptRoute {
  /// Creates the transcript route for [sessionId].
  const CoachTranscriptRoute({required this.sessionId});

  /// Presents it over the shell, like [CoachRoute].
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  /// The stored session's id.
  final String sessionId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      CoachTranscriptModule(
        sessionId: sessionId,
        onBack: () =>
            context.canPop() ? context.pop() : const CoachRoute().go(context),
      );
}

/// `/craving`: the craving flow ([CravingFlowModule]), iPhone only.
///
/// Nested under [HomeRoute], so home is always beneath it, even on a cold
/// start straight to `/craving`, and closing or finishing returns there.
/// Presented on the root navigator, over the shell and its tab bar: it's a
/// focused flow with its own close action.
/// Where craving support isn't offered (macOS) it redirects to `/`, so the
/// flow can't open where its repository isn't bound.
class CravingRoute extends GoRouteData with $CravingRoute {
  /// Creates the craving route.
  const CravingRoute();

  /// Presents the flow over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(cravingSupportAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return CravingFlowModule(onClosed: leave, onFinished: leave);
  }
}

/// `/weight`: Log weight ([LogWeightModule]), iPhone only: the ruler, saved
/// to Apple Health.
///
/// Nested under [HomeRoute] and presented on the root navigator over the
/// shell, like [CravingRoute]. Where there's no Health to write to (macOS)
/// it redirects to `/`. Saving re-reads Health itself, so Today's weight
/// card shows the new reading once this closes.
class LogWeightRoute extends GoRouteData with $LogWeightRoute {
  /// Creates the Log weight route.
  const LogWeightRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
            context,
            listen: false,
          ).read(metricsHealthKitRepositoryProvider) ==
          null
      ? const HomeRoute().location
      : null;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return LogWeightModule(onSaved: leave, onClosed: leave);
  }
}

/// Re-reads what shows food logged in Steady: Today's food card, the
/// live Health totals behind the calories tile and the week card (#199
/// counts Steady's entries there), so both follow a save at once, and who
/// Today's announcements are for (the food-logging one is for people who
/// haven't logged food yet, #235).
void _refreshFoodReaders(ProviderContainer container) => container
  ..invalidate(foodEntriesForDayProvider)
  ..invalidate(healthDayTotalsProvider)
  ..invalidate(healthHistoryProvider)
  ..invalidate(healthWeighInsProvider)
  ..invalidate(announcementCandidatesProvider);

/// Where food logging isn't bound (the Mac), `/`; else `null`.
String? _homeWhereNoFoodLog(BuildContext context) =>
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(foodLogSupportAvailableProvider)
    ? null
    : const HomeRoute().location;

/// Apple Health's write permission for food, asked the first time
/// (`requestFoodWriteAccess`, `health_access.dart`), as the food log's
/// [FoodWriteAccess].
Future<Result<FoodWriteAccess>> _askFoodWrite(
  ProviderContainer container,
) async {
  final status = await container
      .read(healthAccessControllerProvider.notifier)
      .requestFoodWriteAccess();
  return switch (status) {
    Ok(:final value) => Ok(switch (value) {
      HealthWriteStatus.allowed => FoodWriteAccess.allowed,
      HealthWriteStatus.denied => FoodWriteAccess.denied,
      HealthWriteStatus.notDetermined => FoodWriteAccess.notAsked,
      HealthWriteStatus.unavailable => FoodWriteAccess.unavailable,
    }),
    Err(:final failure) => Err(failure),
  };
}

/// `/food/log`: Log food ([FoodLogModule], #202), iPhone only: describe a
/// meal (typed, or said on the iPhone) and send it for an estimate, or add
/// it by hand ([start] `byHand`), or read a Nutrition Facts label ([start]
/// `label`, #239), both free.
///
/// Nested under [HomeRoute], so Today is beneath it on a cold start, and
/// presented on the root navigator over the shell, like [CravingRoute].
/// Redirects home where food logging isn't bound (the Mac).
///
/// Estimate goes through [unlockFoodEstimate] (the paywall while not
/// subscribed, then the food-estimate consent). Then the screen closes and
/// the estimate runs in the background, a row on Today (#231); the first
/// time, Steady asks once whether it may say when it's ready
/// ([_askEstimateNotifications]). Add by hand asks for Health's write
/// permission the first time, then re-reads Today's food and Health
/// totals and closes; with [replacing], that waiting meal is discarded
/// once it's saved.
class FoodLogRoute extends GoRouteData with $FoodLogRoute {
  /// Creates the route, opening at [start].
  const FoodLogRoute({this.start = FoodLogStart.describe, this.replacing});

  /// Where Log food opens: describe or by hand (a review has its own
  /// route, [FoodReviewRoute]).
  final FoodLogStart start;

  /// The waiting meal Add by hand replaces (its row's Add by hand), or
  /// `null`.
  final String? replacing;

  /// Presents the flow over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoFoodLog(context);

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return Consumer(
      builder: (context, ref, _) => FoodLogModule(
        start: start == FoodLogStart.review ? FoodLogStart.describe : start,
        replacesMealId: replacing,
        needsSubscription: ref.watch(coachNeedsSubscriptionProvider),
        onUnlockRequested: () =>
            unlockFoodEstimate(context, from: CoachEntry.foodEstimate),
        onEstimateStarted: (_) {
          leave();
          unawaited(_askEstimateNotifications(container));
        },
        onHealthWriteRequested: () => _askFoodWrite(container),
        onOpenSettings: () => unawaited(_openAccountSettings(container)),
        onSaved: () {
          _refreshFoodReaders(container);
          leave();
        },
        onClosed: leave,
        // Search foods (#285): a saved or recent food logged in one tap
        // closes the screen, with the undo banner, as from the + sheet.
        onQuickLogged: (food) {
          _refreshFoodReaders(container);
          showFoodLoggedBanner(
            context,
            food,
            bottom: AppShell.bottomInset(MediaQuery.paddingOf(context).bottom),
            onUndone: () => _refreshFoodReaders(container),
          );
          leave();
        },
      ),
    );
  }
}

/// `/food/photo`: Snap a photo (#230; [FoodPhotoModule]), iPhone only:
/// the camera in Food mode, Photos and "Describe it instead", then the
/// photo with an optional line and Estimate, which sends it in the
/// background and returns to Today. Opened from the + sheet after the
/// paywall and consent ([unlockFoodEstimate]). Nested under [HomeRoute] and
/// presented on the root navigator over the shell, like [FoodLogRoute];
/// redirects home where photos aren't bound (the Mac).
class FoodPhotoRoute extends GoRouteData with $FoodPhotoRoute {
  /// Creates the route.
  const FoodPhotoRoute();

  /// Presents the camera over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(foodPhotosAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return FoodPhotoModule(
      onEstimateStarted: (_) {
        leave();
        unawaited(_askEstimateNotifications(container));
      },
      onDescribeInstead: () {
        _tapped(context, AnalyticsButton.foodPhotoDescribeInstead);
        if (context.canPop()) {
          context.pushReplacement(const FoodLogRoute().location);
        } else {
          const FoodLogRoute().go(context);
        }
      },
      onOpenSettings: () => unawaited(_openAccountSettings(container)),
      onClosed: leave,
    );
  }
}

/// `/food/review/<mealId>`: the review of a meal whose estimate came back
/// in the background (#231; [FoodLogModule] at [FoodLogStart.review]),
/// iPhone only: check and change every item, then Save to Apple Health,
/// which is the only way it counts anywhere. Opened from the meal's row on
/// Today, the in-app banner ([openFoodEstimateReview]) or its notification.
///
/// Nested under [HomeRoute], so Today is beneath it on a cold start (a tap
/// on the notification), and presented on the root navigator over the
/// shell, like [FoodLogRoute]. Redirects home where food logging isn't
/// bound (the Mac). Closing it leaves the meal waiting on Today.
class FoodReviewRoute extends GoRouteData with $FoodReviewRoute {
  /// Creates the route for the waiting meal [mealId].
  const FoodReviewRoute({required this.mealId});

  /// The waiting meal's id (`PendingEstimate.id`).
  final String mealId;

  /// Presents the review over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoFoodLog(context);

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return FoodLogModule(
      start: FoodLogStart.review,
      mealId: mealId,
      onUnlockRequested: () async => false,
      onEstimateStarted: (_) {},
      onHealthWriteRequested: () => _askFoodWrite(container),
      onOpenSettings: () => unawaited(_openAccountSettings(container)),
      onSaved: () {
        _refreshFoodReaders(container);
        leave();
      },
      onClosed: leave,
    );
  }
}

/// Opens the review of the waiting meal [mealId] over whatever is showing:
/// the in-app banner's Review, and a tap on the meal's notification (#231).
void openFoodEstimateReview(GoRouter router, String mealId) =>
    unawaited(router.push<void>(FoodReviewRoute(mealId: mealId).location));

/// After the first background estimate starts (#231): asks once whether
/// Steady may say when an estimate is ready while it isn't on screen
/// (`askEstimateNotificationsOnce`), over Today. Nothing where there are
/// no notifications (the Mac, most tests), when they're already allowed
/// (the check-in reminder's permission is the same one), or once asked.
Future<void> _askEstimateNotifications(ProviderContainer container) async {
  final notifications = container.read(foodEstimateNotificationsProvider);
  final context = _rootNavigatorKey.currentState?.overlay?.context;
  if (notifications == null || context == null) return;
  await askEstimateNotificationsOnce(context, notifications);
}

/// `/food/entries/<id>`: one food entry saved by Steady
/// ([FoodEntryModule], #202), iPhone only, opened from Today's food card:
/// view it, edit it (rewritten in Apple Health) or delete it from Health.
///
/// Nested under [HomeRoute] inside the Today tab, so the tab bar stays and
/// Today is beneath it, on a cold start too. Redirects home where food
/// logging isn't bound (the Mac).
class FoodEntryRoute extends GoRouteData with $FoodEntryRoute {
  /// Creates the route for [entryId].
  const FoodEntryRoute({required this.entryId});

  /// The entry's id (Steady's, in the Health sample's metadata).
  final String entryId;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoFoodLog(context);

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return FoodEntryModule(
      entryId: entryId,
      onBack: leave,
      onChanged: () => _refreshFoodReaders(container),
      onDeleted: leave,
      onOpenSettings: () => unawaited(_openAccountSettings(container)),
    );
  }
}

/// `/food/saved`: the saved foods screen ([SavedFoodsModule], #237),
/// iPhone only: rename, change or delete each saved food (never anything
/// already in Apple Health). Opened from the + sheet's "See all" and from
/// Settings' "Edit saved foods and meals".
///
/// Nested under [HomeRoute], so Today is beneath it on a cold start, and
/// presented on the root navigator over the shell, like [FoodLogRoute], so
/// it opens the same way from Settings. Redirects home where food logging
/// isn't bound (the Mac).
class SavedFoodsRoute extends GoRouteData with $SavedFoodsRoute {
  /// Creates the route.
  const SavedFoodsRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoFoodLog(context);

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return SavedFoodsModule(
      onBack: () =>
          context.canPop() ? context.pop() : const HomeRoute().go(context),
      // See all (#369): a row's + logs it, and the undo banner shows over
      // this screen, which stays open.
      onLogged: (food) {
        _refreshFoodReaders(container);
        showFoodLoggedBanner(
          context,
          food,
          bottom: AppShell.bottomInset(MediaQuery.paddingOf(context).bottom),
          onUndone: () => _refreshFoodReaders(container),
        );
      },
      onHealthWriteRequested: () => _askFoodWrite(container),
      onOpenSettings: () => unawaited(_openAccountSettings(container)),
      onCreateMealRequested: () {
        _tapped(context, AnalyticsButton.addMeal);
        unawaited(const CreateMealRoute().push<void>(context));
      },
      onEditMealRequested: (id) =>
          unawaited(EditMealRoute(mealId: id).push<void>(context)),
    );
  }
}

/// `/food/meals/new`: Create a meal ([CreateMealModule], My meals, #368),
/// iPhone only. Opened from the + sheet's "Create a meal".
///
/// Nested under [HomeRoute], so Today is beneath it on a cold start, and
/// presented on the root navigator over the shell, like [SavedFoodsRoute].
/// Redirects home where food logging isn't bound (the Mac).
class CreateMealRoute extends GoRouteData with $CreateMealRoute {
  /// Creates the route.
  const CreateMealRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoFoodLog(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => CreateMealModule(
    onBack: () =>
        context.canPop() ? context.pop() : const HomeRoute().go(context),
    onSaved: (meal, {required edited}) =>
        _mealSaved(context, meal.items.length, edited),
  );
}

/// A meal was saved (#371): records `meal_saved` with the item count and
/// where from, never the meal's name or any number. The screen goes back by
/// itself ([CreateMealModule] calls `onBack` after `onSaved`).
void _mealSaved(BuildContext context, int items, bool edited) {
  ProviderScope.containerOf(context, listen: false)
      .read(analyticsProvider)
      .record(
        AnalyticsEvent.mealSaved(
          items: items,
          from: edited ? MealSavedFrom.edit : MealSavedFrom.createMeal,
        ),
      );
}

/// `/food/meals/<mealId>`: change a saved meal, or delete it
/// ([CreateMealModule] with a meal id, #368). A meal that isn't saved says
/// so. Presented like [CreateMealRoute].
class EditMealRoute extends GoRouteData with $EditMealRoute {
  /// Creates the route.
  const EditMealRoute({required this.mealId});

  /// The meal to change.
  final String mealId;

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoFoodLog(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => CreateMealModule(
    mealId: mealId,
    onBack: () =>
        context.canPop() ? context.pop() : const HomeRoute().go(context),
    onSaved: (meal, {required edited}) =>
        _mealSaved(context, meal.items.length, edited),
  );
}

/// Where the workout week isn't bound (the Mac), `/`; else `null`.
String? _homeWhereNoWorkouts(BuildContext context) =>
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(workoutsSupportAvailableProvider)
    ? null
    : const HomeRoute().location;

/// `/workouts/plan`: the plan screen, "Your week" ([WorkoutPlanModule],
/// #292), iPhone only. Opened from Settings → Workouts, Today's workouts
/// card ("Plan") and the Week tab ("Edit plan").
///
/// Nested under [HomeRoute], so Today is beneath it on a cold start, and
/// presented on the root navigator over the shell, like [SavedFoodsRoute],
/// so it opens the same way from any tab. Redirects home where the workout
/// week isn't bound.
///
/// The two reminder switches are rendered by the module; they read and save
/// through the reminders' own controller (#295, `workout_reminders.dart`).
/// A save sends `workout_plan_saved` (`from: edit`) and keeps About me's
/// activities in step (`workoutPlanSaved`).
class WorkoutPlanRoute extends GoRouteData with $WorkoutPlanRoute {
  /// Creates the route.
  const WorkoutPlanRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoWorkouts(context);

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return WorkoutPlanModule(
      onBack: () =>
          context.canPop() ? context.pop() : const HomeRoute().go(context),
      onWhatCountsRequested: () =>
          unawaited(const WorkoutLinksRoute().push<void>(context)),
      onSaved: () =>
          unawaited(workoutPlanSaved(container, from: WorkoutPlanSource.edit)),
      onRemindersRead: () => readWorkoutReminderSwitches(container),
      onRemindersChanged: ({required morning, required evening}) =>
          changeWorkoutReminderSwitches(
            container,
            morning: morning,
            evening: evening,
          ),
    );
  }
}

/// `/workouts/log`: "Log a workout" ([LogWorkoutModule], #341), iPhone only,
/// opened from the + sheet and redirecting home where the workout week isn't
/// bound. Presented over the shell like [WorkoutPlanRoute]. It pops with the
/// stored [LoggedWorkout], and the + sheet's caller shows the undo banner
/// ([showWorkoutLoggedBanner]) over Today. Onboarding's activities come from
/// [logWorkoutActivitiesProvider], so the screen never reads onboarding.
class LogWorkoutRoute extends GoRouteData with $LogWorkoutRoute {
  /// Creates the route.
  const LogWorkoutRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoWorkouts(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => Consumer(
    builder: (context, ref, _) => LogWorkoutModule(
      activities: ref.watch(logWorkoutActivitiesProvider),
      onBack: () =>
          context.canPop() ? context.pop() : const HomeRoute().go(context),
      onLogged: (workout, source) {
        // What it was picked from and whether minutes were given: never its
        // name, the minutes or the day.
        ref
            .read(analyticsProvider)
            .record(
              AnalyticsEvent.workoutLogged(
                from: WorkoutLogFrom.addSheet,
                source: switch (source) {
                  LogWorkoutSource.plan => WorkoutLogSource.plan,
                  LogWorkoutSource.activity => WorkoutLogSource.activity,
                  LogWorkoutSource.recorded => WorkoutLogSource.recorded,
                  LogWorkoutSource.other => WorkoutLogSource.other,
                },
                minutes: workout.minutes != null,
              ),
            );
        context.pop(workout);
      },
    ),
  );
}

/// `/workouts/links`: "What counts" ([WorkoutLinksModule], #292), iPhone
/// only: which plan item each workout type counts toward. Opened from the
/// plan screen and Settings → Workouts. Presented like [WorkoutPlanRoute].
class WorkoutLinksRoute extends GoRouteData with $WorkoutLinksRoute {
  /// Creates the route.
  const WorkoutLinksRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoWorkouts(context);

  @override
  Widget build(BuildContext context, GoRouterState state) => WorkoutLinksModule(
    onBack: () =>
        context.canPop() ? context.pop() : const HomeRoute().go(context),
  );
}

/// `/workouts/setup`: the setup from Today's "Plan your workout week" card
/// ([WorkoutSetupModule], #292), iPhone only: why, Health's sheet for
/// workouts only, then the plan with suggestions. Presented like
/// [WorkoutPlanRoute]; leaving or saving pops back to Today.
class WorkoutSetupRoute extends GoRouteData with $WorkoutSetupRoute {
  /// Creates the route.
  const WorkoutSetupRoute();

  /// Presents the screen over the shell rather than inside the Today tab.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      _homeWhereNoWorkouts(context);

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    return WorkoutSetupModule(
      // Health's sheet for workouts alone, from the screen that says why.
      onWorkoutAccessRequested: () async {
        await container
            .read(healthAccessControllerProvider.notifier)
            .requestWorkoutAccess();
      },
      onFinished: () {
        unawaited(workoutPlanSaved(container, from: WorkoutPlanSource.setup));
        leave();
      },
      onLeft: leave,
      onRemindersRead: () => readWorkoutReminderSwitches(container),
      onRemindersChanged: ({required morning, required evening}) =>
          changeWorkoutReminderSwitches(
            container,
            morning: morning,
            evening: evening,
          ),
    );
  }
}

/// Opens the Settings app (`openSettingsURLString`, through the account
/// feature's channel: iOS has no public link to Health's own settings).
/// There is no UI for a failure, so an `Err` is reported through
/// [FlutterError.reportError] rather than dropped.
Future<void> _openAccountSettings(ProviderContainer container) =>
    HomeRoute._openAccountSettings(container);

/// A metric tile on Today or the Week tab (#345), or a chip on a day card
/// (#351): opens [MetricDetailRoute] for [metric], or for Weight when
/// [metric] is `null`. A [day] opens the week holding it, with it picked.
void _openMetric(BuildContext context, MetricKind? metric, {DateTime? day}) {
  _tapped(context, AnalyticsButton.openMetricDetail);
  unawaited(
    MetricDetailRoute(
      metric: metric?.name ?? weightMetricName,
      day: day == null ? null : encodeCheckInDate(day.toString()),
    ).push<void>(context),
  );
}

/// `/metrics/weight`: Weight's path segment. Weight isn't a [MetricKind]
/// (it isn't a `DailyMetric` field: Apple Health's, read live).
const String weightMetricName = 'weight';

/// `/metrics/<metric>`: one metric's week and month ([MetricDetailModule],
/// #345; Weight's, [WeightDetailModule], #351), opened from its tile on
/// Today or the Week tab, or from a chip on a day card.
///
/// Top-level, so it's presented on the root navigator over the shell from
/// either tab. A segment that isn't a [MetricKind] or `weight` goes home, and
/// so does `weight` where there's no Health (the Mac). The week is Friday to
/// Thursday, like Today's week card; "today" is checkin's
/// [checkInTodayProvider], so it moves at midnight with the app. `?day=`
/// (`yyyy-MM-dd`) opens the week holding that day with it picked; anything
/// that isn't a real date, or a day to come, is ignored. `?week=` opens the
/// week holding that day with nothing picked.
@TypedGoRoute<MetricDetailRoute>(path: '/metrics/:metric')
class MetricDetailRoute extends GoRouteData with $MetricDetailRoute {
  /// Creates the route for [metric]: a [MetricKind]'s name, or `weight`.
  const MetricDetailRoute({required this.metric, this.day, this.week});

  /// The [MetricKind]'s name (`eaten`, `burned` or `steps`), or `weight`.
  final String metric;

  /// A day to open on, `yyyy-MM-dd`, or `null` for the current week.
  final String? day;

  /// A day of the week to open on, `yyyy-MM-dd`, with none of its days
  /// picked, so it opens on the average (the weekly recap's tiles). [day]
  /// wins over it.
  final String? week;

  @override
  String? redirect(BuildContext context, GoRouterState state) {
    if (metric == weightMetricName) {
      return ProviderScope.containerOf(
                context,
                listen: false,
              ).read(metricsHealthKitRepositoryProvider) ==
              null
          ? const HomeRoute().location
          : null;
    }
    return MetricKind.byName(metric) == null
        ? const HomeRoute().location
        : null;
  }

  @override
  Widget build(BuildContext context, GoRouterState state) {
    void leave() =>
        context.canPop() ? context.pop() : const HomeRoute().go(context);
    DateTime? parse(String? text) => switch (text) {
      final text? when checkInCalendarDate(text) != null => DateTime.parse(
        checkInCalendarDate(text)!,
      ),
      _ => null,
    };
    final date = parse(day);
    return Consumer(
      builder: (context, ref, _) => metric == weightMetricName
          ? WeightDetailModule(
              today: ref.watch(checkInTodayProvider),
              initialDay: date,
              onClosed: leave,
              onLogWeight: () =>
                  unawaited(const LogWeightRoute().push<void>(context)),
            )
          : MetricDetailModule(
              metric: MetricKind.byName(metric)!,
              today: ref.watch(checkInTodayProvider),
              initialDay: date ?? parse(week),
              pickInitialDay: date != null,
              onClosed: leave,
            ),
    );
  }
}

/// The recap's pill on Today or the Week tab (#456): [button] says which.
void _openWeeklyRecap(BuildContext context, AnalyticsButton button) {
  _tapped(context, button);
  final container = ProviderScope.containerOf(context, listen: false);
  // Opened from its pill, it isn't new in the notification center either.
  unawaited(
    container.read(notificationsSeenProvider.notifier).markNotificationsSeen({
      RecapNotification(recapWeek(container.read(checkInTodayProvider))).id,
    }),
  );
  unawaited(const WeeklyRecapRoute().push<void>(context));
}

/// `/recap`: how last week went ([WeeklyRecapPage], #455), iPhone only, on
/// Friday and Saturday. From Sunday it goes home, since the new week matters
/// more; so does the Mac, which has no Health to average.
///
/// Top-level, so it's on the root navigator over the tab bar and Back
/// returns to the tab it was opened from.
@TypedGoRoute<WeeklyRecapRoute>(path: '/recap')
class WeeklyRecapRoute extends GoRouteData with $WeeklyRecapRoute {
  /// Creates the route.
  const WeeklyRecapRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    final shows =
        container.read(metricsHealthKitRepositoryProvider) != null &&
        isRecapDay(container.read(checkInTodayProvider));
    return shows ? null : const HomeRoute().location;
  }

  @override
  Widget build(BuildContext context, GoRouterState state) => WeeklyRecapPage(
    onClosed: () =>
        context.canPop() ? context.pop() : const HomeRoute().go(context),
    onOpenMetric: (metric, week) {
      _tapped(context, AnalyticsButton.openMetricDetail);
      unawaited(
        MetricDetailRoute(
          metric: metric.name,
          week: encodeCheckInDate(week.toString()),
        ).push<void>(context),
      );
    },
    onLogWeight: () => unawaited(const LogWeightRoute().push<void>(context)),
    // The same dialog, day and all, as Today's "Share last week" (#458).
    onShareLastWeek: (day) {
      _tapped(context, AnalyticsButton.shareLastWeekFromRecap);
      unawaited(
        showStoryShareDialog(
          context,
          day: day,
          onDanceWithCharles: _danceWithCharles(
            context,
            AnalyticsButton.danceFromShare,
          ),
        ),
      );
    },
  );
}

/// `/notifications`: the notification center ([NotificationsPage], #480),
/// iPhone only, from Today's bell. Goes home where it isn't bound (the Mac).
///
/// Top-level, so it's on the root navigator over the tab bar. A row about a
/// group goes to the Groups tab; the others open over this and come back.
@TypedGoRoute<NotificationsRoute>(path: '/notifications')
class NotificationsRoute extends GoRouteData with $NotificationsRoute {
  /// Creates the route.
  const NotificationsRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(notificationsSupportAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) => NotificationsPage(
    onClosed: () =>
        context.canPop() ? context.pop() : const HomeRoute().go(context),
    onGroupsRequested: () {
      _tapped(context, AnalyticsButton.notificationsGroups);
      const GroupsRoute().go(context);
    },
    onOpen: (notification) {
      _tapped(context, AnalyticsButton.openNotification);
      _openNotification(context, notification);
    },
  );
}

void _openNotification(BuildContext context, SteadyNotification notification) {
  switch (notification) {
    case WaveNotification(:final received):
      switch (received.wave.groupIds.firstOrNull) {
        case final id?:
          GroupRoute(groupId: id).go(context);
        case null:
          const GroupsRoute().go(context);
      }
    case GroupNoticeNotification(:final notice):
      switch (notice) {
        case GroupNotice(
          kind: GroupNoticeKind.nameReset || GroupNoticeKind.groupNameReset,
          :final groupId?,
        ):
          ManageGroupRoute(groupId: groupId).go(context);
        case GroupNotice(kind: GroupNoticeKind.tookOver, :final groupId?):
          GroupRoute(groupId: groupId).go(context);
        // The tab says it too, with its OK.
        case _:
          const GroupsRoute().go(context);
      }
    case MealReadyNotification(:final mealId):
      unawaited(FoodReviewRoute(mealId: mealId).push<void>(context));
    case RecapNotification():
      unawaited(const WeeklyRecapRoute().push<void>(context));
    case AnnouncementNotification(:final announcement):
      unawaited(_readAnnouncement(context, announcement));
  }
}

/// An announcement again, in full, and then where its button goes.
Future<void> _readAnnouncement(
  BuildContext context,
  Announcement announcement,
) async {
  final open = await showAnnouncementSheet(
    context,
    announcement: announcement,
    actionLabel: announcementSheetAction(announcement),
  );
  if (!open || !context.mounted) return;
  _tapped(context, AnalyticsButton.openAnnouncement);
  switch (openAnnouncement(announcement)) {
    case AnnouncementDestination.addSheet:
      await _openAddSheet(context);
    case AnnouncementDestination.groups:
      const GroupsRoute().go(context);
    case AnnouncementDestination.groupsConsent:
      await _askGroupsConsent(context);
    case AnnouncementDestination.today:
      const HomeRoute().go(context);
    case null:
      break;
  }
}

/// `/import`: the Cal AI PDF import flow.
///
/// Top-level, outside the shell, so it's presented on the root navigator
/// over the shell and its tab bar.
@TypedGoRoute<ImportRoute>(path: '/import')
class ImportRoute extends GoRouteData with $ImportRoute {
  /// Creates the import route.
  const ImportRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return PdfImportModule(
      onImportCompleted: () {
        if (context.canPop()) {
          // The pushing screen refreshes once this route pops.
          context.pop();
        } else {
          // Cold start straight into /import: nothing under us yet.
          _invalidateImportReaders(container);
          const HomeRoute().go(context);
        }
      },
      onBack: () {
        if (context.canPop()) {
          // As above: the pushing screen refreshes once this route pops.
          context.pop();
        } else {
          // A sample import may have been committed before leaving.
          _invalidateImportReaders(container);
          const HomeRoute().go(context);
        }
      },
      // iPhone only: Cal AI can feed calories through Apple Health (#138).
      pickNote: container.read(healthKitRepositoryProvider) == null
          ? null
          : 'If Cal AI is connected to Apple Health, you don’t need this PDF.',
    );
  }
}

/// `/checkin/:date`: one calendar day's check-in screen.
///
/// **Date encoding:** [date] is written to the path as a date-only
/// `yyyy-MM-dd` string (`/checkin/2026-10-19`); any time component is
/// dropped, since a check-in belongs to a whole day. Reading takes only the
/// segment's leading `yyyy-MM-dd` and ignores any time or UTC offset after
/// it, so `/checkin/2026-10-19`, `/checkin/2026-10-19T21:30:00` and
/// `/checkin/2026-10-19T23:30:00-05:00` all resolve to local midnight on the
/// 19th. [CheckInModule] normalizes to midnight itself.
///
/// Nested under [HomeRoute] in the Today branch (path `checkin/:date`
/// under `/`, so the location is still `/checkin/<date>`): Today is
/// beneath it, even on a cold start, and the tab bar stays up, so tapping
/// Today returns there.
class CheckInRoute extends GoRouteData with $CheckInRoute {
  /// Creates the check-in route for [date].
  const CheckInRoute({required this.date});

  /// The day to check in for.
  @CustomParameterCodec(encode: encodeCheckInDate, decode: decodeCheckInDate)
  final DateTime date;

  /// On completion the screen stays up showing the logged status, with its
  /// "Share week" action still in reach. The coach's weekly readiness is
  /// read again: a check-in for a past day can change whether last week
  /// passes the 4-of-7 rule, and so whether Today offers the nudge.
  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return CheckInModule(
      date: date,
      onCheckInCompleted: () {
        if (container.read(coachSupportAvailableProvider)) {
          container.invalidate(weeklyReadinessProvider);
        }
      },
    );
  }
}

/// Path encoder for [CheckInRoute.date].
///
/// `go_router_builder` hands a custom encoder the field's `toString()`, so
/// this re-parses it and keeps only the calendar date, as `yyyy-MM-dd`.
String encodeCheckInDate(String dateTimeString) {
  final date = DateTime.parse(dateTimeString);
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Path decoder for [CheckInRoute.date].
///
/// Returns only the segment's leading `yyyy-MM-dd`, which the generated
/// code passes to `DateTime.parse` (local midnight). Any time or UTC offset
/// after it is ignored, so an offset can't move the date across midnight.
/// Throws a [FormatException] if the segment doesn't start with a valid
/// date; the router redirects those away first ([redirectMalformedCheckIn]).
String decodeCheckInDate(String pathSegment) =>
    checkInCalendarDate(pathSegment) ??
    (throw FormatException('Not a yyyy-MM-dd check-in date', pathSegment));

final _leadingDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');

/// The leading `yyyy-MM-dd` of a `/checkin/:date` path segment, or `null`
/// if the segment doesn't start with a real calendar date (`2026-02-30`
/// and `garbage` both give `null`).
String? checkInCalendarDate(String pathSegment) {
  final match = _leadingDate.firstMatch(pathSegment);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return match.group(0);
}

/// The router's top-level redirect: sends a `/checkin/<segment>`
/// whose segment has no valid leading date to `/`, so a malformed deep link
/// opens the home screen instead of failing to build [CheckInRoute].
/// Returns `null` (no redirect) for every other location.
String? redirectMalformedCheckIn(Uri uri) {
  final segments = uri.pathSegments;
  if (segments.length == 2 &&
      segments.first == 'checkin' &&
      checkInCalendarDate(segments.last) == null) {
    return const HomeRoute().location;
  }
  return null;
}

/// `/film`: Film with Charles (#328; [DanceCameraModule]), iPhone only,
/// reached from "Dance with Charles" in Share your week, after a check-in
/// and on Today's workouts card.
/// Over the shell; redirects home where filming isn't bound.
class FilmRoute extends GoRouteData with $FilmRoute {
  /// Creates the route.
  const FilmRoute();

  /// Presents the camera over the shell.
  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      _rootNavigatorKey;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(danceVideoAvailableProvider)
      ? null
      : const HomeRoute().location;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return DanceCameraModule(
      onShareRequested: (path, origin) async {
        final shared = await container.read(storyVideoSharerProvider)(
          path: path,
          fileName: storyVideoFileName(DateTime.now()),
          origin: origin,
        );
        return switch (shared) {
          Ok(value: ShareOutcome(status: ShareStatus.shared)) =>
            DanceShareResult.shared,
          Ok(value: ShareOutcome(status: ShareStatus.dismissed)) =>
            DanceShareResult.dismissed,
          _ => DanceShareResult.unknown,
        };
      },
      onClosed: () =>
          context.canPop() ? context.pop() : const HomeRoute().go(context),
      onOpenSettings: () => unawaited(_openAccountSettings(container)),
    );
  }
}

/// Opens Dance with Charles, recording which [button] did; `null` where
/// filming isn't bound (the Mac), so its buttons don't show.
VoidCallback? _danceWithCharles(BuildContext context, AnalyticsButton button) {
  if (!ProviderScope.containerOf(
    context,
    listen: false,
  ).read(danceVideoAvailableProvider)) {
    return null;
  }
  return () {
    _tapped(context, button);
    unawaited(const FilmRoute().push<void>(context));
  };
}
