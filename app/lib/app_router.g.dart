// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $appShellRoute,
  $onboardingRoute,
  $coachWeeklyRoute,
  $paywallRoute,
  $coachConsentRoute,
  $foodEstimateConsentRoute,
  $groupsConsentRoute,
  $waveNotificationsRoute,
  $metricDetailRoute,
  $weeklyRecapRoute,
  $notificationsRoute,
  $importRoute,
];

RouteBase get $appShellRoute => StatefulShellRouteData.$route(
  factory: $AppShellRouteExtension._fromState,
  branches: [
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/',
          hasOverriddenOnExit: false,
          factory: $HomeRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'checkin/:date',
              hasOverriddenOnExit: false,
              factory: $CheckInRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'craving',
              hasOverriddenOnExit: false,
              parentNavigatorKey: CravingRoute.$parentNavigatorKey,
              factory: $CravingRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'weight',
              hasOverriddenOnExit: false,
              parentNavigatorKey: LogWeightRoute.$parentNavigatorKey,
              factory: $LogWeightRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/log',
              hasOverriddenOnExit: false,
              parentNavigatorKey: FoodLogRoute.$parentNavigatorKey,
              factory: $FoodLogRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'film',
              hasOverriddenOnExit: false,
              parentNavigatorKey: FilmRoute.$parentNavigatorKey,
              factory: $FilmRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/photo',
              hasOverriddenOnExit: false,
              parentNavigatorKey: FoodPhotoRoute.$parentNavigatorKey,
              factory: $FoodPhotoRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/review/:mealId',
              hasOverriddenOnExit: false,
              parentNavigatorKey: FoodReviewRoute.$parentNavigatorKey,
              factory: $FoodReviewRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/entries/:entryId',
              hasOverriddenOnExit: false,
              factory: $FoodEntryRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/saved',
              hasOverriddenOnExit: false,
              parentNavigatorKey: SavedFoodsRoute.$parentNavigatorKey,
              factory: $SavedFoodsRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/meals/new',
              hasOverriddenOnExit: false,
              parentNavigatorKey: CreateMealRoute.$parentNavigatorKey,
              factory: $CreateMealRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'food/meals/:mealId',
              hasOverriddenOnExit: false,
              parentNavigatorKey: EditMealRoute.$parentNavigatorKey,
              factory: $EditMealRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'workouts/plan',
              hasOverriddenOnExit: false,
              parentNavigatorKey: WorkoutPlanRoute.$parentNavigatorKey,
              factory: $WorkoutPlanRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'workouts/log',
              hasOverriddenOnExit: false,
              parentNavigatorKey: LogWorkoutRoute.$parentNavigatorKey,
              factory: $LogWorkoutRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'workouts/links',
              hasOverriddenOnExit: false,
              parentNavigatorKey: WorkoutLinksRoute.$parentNavigatorKey,
              factory: $WorkoutLinksRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'workouts/setup',
              hasOverriddenOnExit: false,
              parentNavigatorKey: WorkoutSetupRoute.$parentNavigatorKey,
              factory: $WorkoutSetupRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'coach',
              hasOverriddenOnExit: false,
              parentNavigatorKey: CoachRoute.$parentNavigatorKey,
              factory: $CoachRoute._fromState,
              routes: [
                GoRouteData.$route(
                  path: 'chat',
                  hasOverriddenOnExit: false,
                  parentNavigatorKey: CoachChatRoute.$parentNavigatorKey,
                  factory: $CoachChatRoute._fromState,
                ),
                GoRouteData.$route(
                  path: 'sessions/:sessionId',
                  hasOverriddenOnExit: false,
                  parentNavigatorKey: CoachTranscriptRoute.$parentNavigatorKey,
                  factory: $CoachTranscriptRoute._fromState,
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/week',
          hasOverriddenOnExit: false,
          factory: $WeekRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'days',
              hasOverriddenOnExit: false,
              factory: $EveryDayRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'calculator',
              hasOverriddenOnExit: false,
              factory: $CalorieCalculatorRoute._fromState,
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/groups',
          hasOverriddenOnExit: false,
          factory: $GroupsRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'start',
              hasOverriddenOnExit: false,
              parentNavigatorKey: StartGroupRoute.$parentNavigatorKey,
              factory: $StartGroupRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'join',
              hasOverriddenOnExit: false,
              parentNavigatorKey: JoinGroupRoute.$parentNavigatorKey,
              factory: $JoinGroupRoute._fromState,
            ),
          ],
        ),
        GoRouteData.$route(
          path: '/groups/:groupId',
          hasOverriddenOnExit: false,
          factory: $GroupRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'invite',
              hasOverriddenOnExit: false,
              parentNavigatorKey: GroupInviteRoute.$parentNavigatorKey,
              factory: $GroupInviteRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'manage',
              hasOverriddenOnExit: false,
              parentNavigatorKey: ManageGroupRoute.$parentNavigatorKey,
              factory: $ManageGroupRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'rules',
              hasOverriddenOnExit: false,
              parentNavigatorKey: GroupRulesRoute.$parentNavigatorKey,
              factory: $GroupRulesRoute._fromState,
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/settings',
          hasOverriddenOnExit: false,
          factory: $SettingsRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'about-me',
              hasOverriddenOnExit: false,
              factory: $AboutMeRoute._fromState,
            ),
          ],
        ),
      ],
    ),
  ],
);

extension $AppShellRouteExtension on AppShellRoute {
  static AppShellRoute _fromState(GoRouterState state) => const AppShellRoute();
}

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CheckInRoute on GoRouteData {
  static CheckInRoute _fromState(GoRouterState state) => CheckInRoute(
    date: DateTime.parse(decodeCheckInDate(state.pathParameters['date']!)),
  );

  CheckInRoute get _self => this as CheckInRoute;

  @override
  String get location => GoRouteData.$location(
    '/checkin/${Uri.encodeComponent(encodeCheckInDate(_self.date.toString()))}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CravingRoute on GoRouteData {
  static CravingRoute _fromState(GoRouterState state) => const CravingRoute();

  @override
  String get location => GoRouteData.$location('/craving');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LogWeightRoute on GoRouteData {
  static LogWeightRoute _fromState(GoRouterState state) =>
      const LogWeightRoute();

  @override
  String get location => GoRouteData.$location('/weight');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $FoodLogRoute on GoRouteData {
  static FoodLogRoute _fromState(GoRouterState state) => FoodLogRoute(
    start:
        _$convertMapValue(
          'start',
          state.uri.queryParameters,
          _$FoodLogStartEnumMap._$fromName,
        ) ??
        FoodLogStart.describe,
    replacing: state.uri.queryParameters['replacing'],
  );

  FoodLogRoute get _self => this as FoodLogRoute;

  @override
  String get location => GoRouteData.$location(
    '/food/log',
    queryParams: {
      if (_self.start != FoodLogStart.describe)
        'start': _$FoodLogStartEnumMap[_self.start],
      if (_self.replacing != null) 'replacing': _self.replacing,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$FoodLogStartEnumMap = {
  FoodLogStart.describe: 'describe',
  FoodLogStart.byHand: 'by-hand',
  FoodLogStart.label: 'label',
  FoodLogStart.barcode: 'barcode',
  FoodLogStart.search: 'search',
  FoodLogStart.review: 'review',
};

mixin $FilmRoute on GoRouteData {
  static FilmRoute _fromState(GoRouterState state) => const FilmRoute();

  @override
  String get location => GoRouteData.$location('/film');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $FoodPhotoRoute on GoRouteData {
  static FoodPhotoRoute _fromState(GoRouterState state) =>
      const FoodPhotoRoute();

  @override
  String get location => GoRouteData.$location('/food/photo');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $FoodReviewRoute on GoRouteData {
  static FoodReviewRoute _fromState(GoRouterState state) =>
      FoodReviewRoute(mealId: state.pathParameters['mealId']!);

  FoodReviewRoute get _self => this as FoodReviewRoute;

  @override
  String get location => GoRouteData.$location(
    '/food/review/${Uri.encodeComponent(_self.mealId)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $FoodEntryRoute on GoRouteData {
  static FoodEntryRoute _fromState(GoRouterState state) =>
      FoodEntryRoute(entryId: state.pathParameters['entryId']!);

  FoodEntryRoute get _self => this as FoodEntryRoute;

  @override
  String get location => GoRouteData.$location(
    '/food/entries/${Uri.encodeComponent(_self.entryId)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SavedFoodsRoute on GoRouteData {
  static SavedFoodsRoute _fromState(GoRouterState state) =>
      const SavedFoodsRoute();

  @override
  String get location => GoRouteData.$location('/food/saved');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CreateMealRoute on GoRouteData {
  static CreateMealRoute _fromState(GoRouterState state) =>
      const CreateMealRoute();

  @override
  String get location => GoRouteData.$location('/food/meals/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $EditMealRoute on GoRouteData {
  static EditMealRoute _fromState(GoRouterState state) =>
      EditMealRoute(mealId: state.pathParameters['mealId']!);

  EditMealRoute get _self => this as EditMealRoute;

  @override
  String get location =>
      GoRouteData.$location('/food/meals/${Uri.encodeComponent(_self.mealId)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WorkoutPlanRoute on GoRouteData {
  static WorkoutPlanRoute _fromState(GoRouterState state) =>
      const WorkoutPlanRoute();

  @override
  String get location => GoRouteData.$location('/workouts/plan');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LogWorkoutRoute on GoRouteData {
  static LogWorkoutRoute _fromState(GoRouterState state) =>
      const LogWorkoutRoute();

  @override
  String get location => GoRouteData.$location('/workouts/log');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WorkoutLinksRoute on GoRouteData {
  static WorkoutLinksRoute _fromState(GoRouterState state) =>
      const WorkoutLinksRoute();

  @override
  String get location => GoRouteData.$location('/workouts/links');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WorkoutSetupRoute on GoRouteData {
  static WorkoutSetupRoute _fromState(GoRouterState state) =>
      const WorkoutSetupRoute();

  @override
  String get location => GoRouteData.$location('/workouts/setup');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CoachRoute on GoRouteData {
  static CoachRoute _fromState(GoRouterState state) => const CoachRoute();

  @override
  String get location => GoRouteData.$location('/coach');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CoachChatRoute on GoRouteData {
  static CoachChatRoute _fromState(GoRouterState state) =>
      const CoachChatRoute();

  @override
  String get location => GoRouteData.$location('/coach/chat');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CoachTranscriptRoute on GoRouteData {
  static CoachTranscriptRoute _fromState(GoRouterState state) =>
      CoachTranscriptRoute(sessionId: state.pathParameters['sessionId']!);

  CoachTranscriptRoute get _self => this as CoachTranscriptRoute;

  @override
  String get location => GoRouteData.$location(
    '/coach/sessions/${Uri.encodeComponent(_self.sessionId)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WeekRoute on GoRouteData {
  static WeekRoute _fromState(GoRouterState state) => const WeekRoute();

  @override
  String get location => GoRouteData.$location('/week');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $EveryDayRoute on GoRouteData {
  static EveryDayRoute _fromState(GoRouterState state) => const EveryDayRoute();

  @override
  String get location => GoRouteData.$location('/week/days');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CalorieCalculatorRoute on GoRouteData {
  static CalorieCalculatorRoute _fromState(GoRouterState state) =>
      const CalorieCalculatorRoute();

  @override
  String get location => GoRouteData.$location('/week/calculator');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $GroupsRoute on GoRouteData {
  static GroupsRoute _fromState(GoRouterState state) => const GroupsRoute();

  @override
  String get location => GoRouteData.$location('/groups');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $StartGroupRoute on GoRouteData {
  static StartGroupRoute _fromState(GoRouterState state) =>
      const StartGroupRoute();

  @override
  String get location => GoRouteData.$location('/groups/start');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $JoinGroupRoute on GoRouteData {
  static JoinGroupRoute _fromState(GoRouterState state) =>
      JoinGroupRoute($extra: state.extra as InvitedCode?);

  JoinGroupRoute get _self => this as JoinGroupRoute;

  @override
  String get location => GoRouteData.$location('/groups/join');

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

mixin $GroupRoute on GoRouteData {
  static GroupRoute _fromState(GoRouterState state) =>
      GroupRoute(groupId: state.pathParameters['groupId']!);

  GroupRoute get _self => this as GroupRoute;

  @override
  String get location =>
      GoRouteData.$location('/groups/${Uri.encodeComponent(_self.groupId)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $GroupInviteRoute on GoRouteData {
  static GroupInviteRoute _fromState(GoRouterState state) =>
      GroupInviteRoute(groupId: state.pathParameters['groupId']!);

  GroupInviteRoute get _self => this as GroupInviteRoute;

  @override
  String get location => GoRouteData.$location(
    '/groups/${Uri.encodeComponent(_self.groupId)}/invite',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ManageGroupRoute on GoRouteData {
  static ManageGroupRoute _fromState(GoRouterState state) =>
      ManageGroupRoute(groupId: state.pathParameters['groupId']!);

  ManageGroupRoute get _self => this as ManageGroupRoute;

  @override
  String get location => GoRouteData.$location(
    '/groups/${Uri.encodeComponent(_self.groupId)}/manage',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $GroupRulesRoute on GoRouteData {
  static GroupRulesRoute _fromState(GoRouterState state) =>
      GroupRulesRoute(groupId: state.pathParameters['groupId']!);

  GroupRulesRoute get _self => this as GroupRulesRoute;

  @override
  String get location => GoRouteData.$location(
    '/groups/${Uri.encodeComponent(_self.groupId)}/rules',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SettingsRoute on GoRouteData {
  static SettingsRoute _fromState(GoRouterState state) => const SettingsRoute();

  @override
  String get location => GoRouteData.$location('/settings');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $AboutMeRoute on GoRouteData {
  static AboutMeRoute _fromState(GoRouterState state) => const AboutMeRoute();

  @override
  String get location => GoRouteData.$location('/settings/about-me');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

extension<T extends Enum> on Map<T, String> {
  T? _$fromName(String? value) =>
      entries.where((element) => element.value == value).firstOrNull?.key;
}

RouteBase get $onboardingRoute => GoRouteData.$route(
  path: '/onboarding',
  hasOverriddenOnExit: false,
  factory: $OnboardingRoute._fromState,
);

mixin $OnboardingRoute on GoRouteData {
  static OnboardingRoute _fromState(GoRouterState state) =>
      const OnboardingRoute();

  @override
  String get location => GoRouteData.$location('/onboarding');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $coachWeeklyRoute => GoRouteData.$route(
  path: '/weekly-check-in',
  hasOverriddenOnExit: false,
  factory: $CoachWeeklyRoute._fromState,
);

mixin $CoachWeeklyRoute on GoRouteData {
  static CoachWeeklyRoute _fromState(GoRouterState state) =>
      const CoachWeeklyRoute();

  @override
  String get location => GoRouteData.$location('/weekly-check-in');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $paywallRoute => GoRouteData.$route(
  path: '/subscribe',
  hasOverriddenOnExit: false,
  factory: $PaywallRoute._fromState,
);

mixin $PaywallRoute on GoRouteData {
  static PaywallRoute _fromState(GoRouterState state) => const PaywallRoute();

  @override
  String get location => GoRouteData.$location('/subscribe');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $coachConsentRoute => GoRouteData.$route(
  path: '/coach-consent',
  hasOverriddenOnExit: false,
  factory: $CoachConsentRoute._fromState,
);

mixin $CoachConsentRoute on GoRouteData {
  static CoachConsentRoute _fromState(GoRouterState state) =>
      const CoachConsentRoute();

  @override
  String get location => GoRouteData.$location('/coach-consent');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $foodEstimateConsentRoute => GoRouteData.$route(
  path: '/food-consent',
  hasOverriddenOnExit: false,
  factory: $FoodEstimateConsentRoute._fromState,
);

mixin $FoodEstimateConsentRoute on GoRouteData {
  static FoodEstimateConsentRoute _fromState(GoRouterState state) =>
      const FoodEstimateConsentRoute();

  @override
  String get location => GoRouteData.$location('/food-consent');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $groupsConsentRoute => GoRouteData.$route(
  path: '/groups-consent',
  hasOverriddenOnExit: false,
  factory: $GroupsConsentRoute._fromState,
);

mixin $GroupsConsentRoute on GoRouteData {
  static GroupsConsentRoute _fromState(GoRouterState state) =>
      const GroupsConsentRoute();

  @override
  String get location => GoRouteData.$location('/groups-consent');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $waveNotificationsRoute => GoRouteData.$route(
  path: '/wave-notifications',
  hasOverriddenOnExit: false,
  factory: $WaveNotificationsRoute._fromState,
);

mixin $WaveNotificationsRoute on GoRouteData {
  static WaveNotificationsRoute _fromState(GoRouterState state) =>
      const WaveNotificationsRoute();

  @override
  String get location => GoRouteData.$location('/wave-notifications');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $metricDetailRoute => GoRouteData.$route(
  path: '/metrics/:metric',
  hasOverriddenOnExit: false,
  factory: $MetricDetailRoute._fromState,
);

mixin $MetricDetailRoute on GoRouteData {
  static MetricDetailRoute _fromState(GoRouterState state) => MetricDetailRoute(
    metric: state.pathParameters['metric']!,
    day: state.uri.queryParameters['day'],
    week: state.uri.queryParameters['week'],
  );

  MetricDetailRoute get _self => this as MetricDetailRoute;

  @override
  String get location => GoRouteData.$location(
    '/metrics/${Uri.encodeComponent(_self.metric)}',
    queryParams: {
      if (_self.day != null) 'day': _self.day,
      if (_self.week != null) 'week': _self.week,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $weeklyRecapRoute => GoRouteData.$route(
  path: '/recap',
  hasOverriddenOnExit: false,
  factory: $WeeklyRecapRoute._fromState,
);

mixin $WeeklyRecapRoute on GoRouteData {
  static WeeklyRecapRoute _fromState(GoRouterState state) =>
      const WeeklyRecapRoute();

  @override
  String get location => GoRouteData.$location('/recap');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $notificationsRoute => GoRouteData.$route(
  path: '/notifications',
  hasOverriddenOnExit: false,
  factory: $NotificationsRoute._fromState,
);

mixin $NotificationsRoute on GoRouteData {
  static NotificationsRoute _fromState(GoRouterState state) =>
      const NotificationsRoute();

  @override
  String get location => GoRouteData.$location('/notifications');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $importRoute => GoRouteData.$route(
  path: '/import',
  hasOverriddenOnExit: false,
  factory: $ImportRoute._fromState,
);

mixin $ImportRoute on GoRouteData {
  static ImportRoute _fromState(GoRouterState state) => const ImportRoute();

  @override
  String get location => GoRouteData.$location('/import');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(router)
final routerProvider = RouterProvider._();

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

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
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
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'fddddb0b89d7ae3f57cf8b7dc62c230404014e8e';
