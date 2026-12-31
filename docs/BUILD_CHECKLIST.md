# Steady — Build Checklist

Single source of truth for what's built vs. outstanding, since this app is built almost
entirely by Claude Code across disconnected sessions (CLAUDE.md §3/§12). Every item below
traces back to a section of `CLAUDE.md` or `docs/steady_product_overview.md` — nothing
here is new scope, just the existing specs turned into a checklist. Update this file as
items land; don't let it drift into a change log — keep it a current-state checklist.
What each released version changed, and what's planned next, is in `docs/ROADMAP.md`.

## Design system — done

- [x] `packages/shared/ui_kit` package created, `shadcn_flutter` wired in.
- [x] Tokens transcribed from product doc §10 (`design_tokens.dart`): background scale,
      text scale, accent teal, three metric accents (+dimmed variants), single-hue
      logging-status ladder, type scale, radius scale.
- [x] `steadyTheme` (`ThemeData`/`ColorScheme`) built from those tokens, and `steadyLightTheme` (#488), light by day and dark from 6 PM with a switch in Settings (#489).
- [x] Today as a landscape (#492): the scene, the answers always out, the empty Friday, sections with no cards. Not tried on a phone.
- [x] Week, Groups, the wave sheet and the + sheet as landscapes (#493), with the day-by-day list at `/week/days`. Not tried on a phone.
- [x] Base cross-feature widgets: `SteadyCard`, `MetricAccentChip`, `LoggingStatusIndicator`.
- [x] The mascot (#176): `SteadyTortoise`, the "Cairn carrier", with its `mascot*` tokens;
      drop animation, reduced motion, the small form below 48 px, one semantics label.
      Preview: `docs/design/mascot/steady-tortoise-preview.png`.
- [ ] Its goldens (`steady_tortoise_large.png`, `steady_tortoise_small.png`), generated
      on a Mac.
- [ ] The mascot elsewhere (#176): Today's empty states, the share card, App Store
      screenshots. (It fronts the coach since #433.)
- [x] Wired into `app/lib/main.dart` — theme renders, `flutter analyze`/`flutter test`
      clean, macOS debug build launches successfully.
- [ ] Everything else in §10 not yet built as reusable widgets (chat bubble shape,
      weekly-view draggable window chrome, metrics-history period toggle) — build these
      inside the owning feature's `_presentation` package when that feature is built, not
      speculatively in `ui_kit`.

## Monorepo scaffold — done

- [x] `app/` (iOS + macOS Flutter targets), `features/*`, `packages/shared/*`,
      `packages_native/*` skeleton per CLAUDE.md §2, all packages `flutter pub get`/
      `flutter analyze` clean.
- [x] FFCA path-dependency graph wired: each `_data`/`_presentation` → its own `_domain`;
      `coach_presentation` → `metrics_domain` + `checkin_domain` + `cravings_domain` +
      `health_sync_domain`; nothing crosses into
      another feature's `_data`/`_presentation` (CLAUDE.md §2/§3).
- [x] `app/lib/app_router.dart` holds `routerProvider` and the typed routes;
      `app/lib/providers.dart` holds DI (`bootstrap.dart` and `get_it` are gone).
      See Routing/DI below.

## Routing (CLAUDE.md §5)

- [x] Add `go_router` + `go_router_builder` to `app/pubspec.yaml` (`go_router` ^18.1.1,
      `go_router_builder` ^4.5.2).
- [x] First typed route: `CheckInRoute(date: DateTime)` at `/checkin/:date` — a typed,
      date-carrying link into a specific day's check-in, from a cold start too. Path
      encoding is date-only `yyyy-MM-dd`; decoding reads only the leading `yyyy-MM-dd`
      (time/offset ignored, impossible dates rejected), and a malformed `/checkin/<x>`
      redirects to `/`. Cold-start resolution is covered by `app/test/app_router_test.dart`.
- [x] `routerProvider`: `@Riverpod(keepAlive: true)` `GoRouter` in `app_router.dart`, passed
      to `ShadcnApp.router` in `main.dart`.
- [ ] Each feature's `_presentation` package exposes a `Module` widget with typed
      callbacks (see CLAUDE.md §5's `CheckInModule` example) — features never import the
      router or each other's routes; only `app_router.dart` wires callbacks to routes.
      Done for checkin, metrics (`MetricsHistoryModule`), pdf_import (`PdfImportModule`)
      and coach (`CoachHomeModule`, `CoachSessionModule`, `CoachTranscriptModule`).
- [x] Feature screens use `shadcn_flutter`/`ui_kit` widgets only, never Material (decided
      2026-10-22; CLAUDE.md §5, "App shell"). `CheckInModule` is converted and `main.dart`
      has no Material localizations delegate.

## freezed + Riverpod migration (`docs/freezed_riverpod_migration.md`, D1–D6 decided)

- [x] D1–D6 decided and recorded in `docs/technical_decisions.md`; CLAUDE.md §1/§4/§5/§9
      updated to the target conventions.
- [x] Baseline recorded at `a11c97d`: 52 passed + 1 skipped, 0 errors/warnings, 63 infos
      (migration doc §4). Originally recorded as 56; corrected 2026-10-22 after W9 re-ran
      `a11c97d`.
- [x] Step 1: tooling (freezed/riverpod deps, `analysis_options` excludes,
      `scripts/codegen.sh`).
- [x] Step 2: `DailyMetric` → freezed, zero test changes (any test change means
      equality changed).
- [x] Step 3: `ParsedFoodEntry`, `ParsedDay`, `WeeklyBucket` → freezed. Existing tests
      unchanged; one new `WeeklyBucket` test that the `days` list is unmodifiable.
- [x] Step 4: `Failure implements Exception`.
- [x] Step 5: get_it → `appProviderOverrides`; `bootstrap_test.dart` rewritten against
      the real override list; `get_it` removed.
- [x] Step 6: check-in screen as an `AsyncNotifier` family.
- [x] Step 7: typed routes + `routerProvider`.
- [x] Step 8: docs reconciled with the code.
- [x] Step 9: verify (codegen no diff, analyzer = baseline, tests = baseline + new, iOS sim
      + macOS builds). Verified at `72e2eed`: 82 passed + 1 skipped, 0/0/88 analyzer.
      Current, at `5824624`: 89 passed + 1 skipped across 21 packages (`app` 15,
      `checkin_presentation` 17), 0/0/62 analyzer (the 26
      `unnecessary_type_name_in_constructor` infos are gone).

## Dependency injection (CLAUDE.md §9)

- [x] Each `*_presentation` package declares its repository providers (throw unless
      overridden), typed against its own `*_domain` interface, in `lib/src/providers.dart`:
      checkin, metrics, pdf_import, cravings, coach (`coachRepositoryProvider`, bound on
      iOS only). `coach_presentation` also declares `coachModelProvider` — the hosted
      model (`HostedCoachModel`), an inference port rather than a repository — bound on
      iOS only, and `coachConsentRepositoryProvider` (the device-only consent store, iOS
      only; unbound reads as not given) behind the `coachConsentGivenProvider` Notifier
      (#153). onboarding (`onboardingRepositoryProvider`, bound on iOS only to
      `onboarding.json`, with the app's `onboardingSupportAvailableProvider`; #161).
- [x] `app/lib/providers.dart`: one `appProviderOverrides` list across both targets, used by
      `main.dart` and `app/test/bootstrap_test.dart`.
- [ ] Platform-specific datasources (e.g. HealthKit, iOS only; macOS gets none) selected
      inside that list via `Platform.isIOS`/`isMacOS` or conditional imports — none exist
      yet; the shared store is the same SwiftData plugin on both targets, account status
      goes through the `steady/account` channel, and every other feature data repository
      is in-memory.

## Persistence — SwiftData + CloudKit (CLAUDE.md §7)

- [x] Shared `DailyMetric` store live in SwiftData: `packages_native/daily_metrics_store`
      (`DailyMetricRecord` `@Model`, `steady/daily_metrics` channel) +
      `SwiftDataDailyMetricRepository`. Contract tests pass against real SwiftData on macOS
      (`app/integration_test/daily_metrics_store_test.dart`). Same-day duplicate records
      merged on read, per field: newest non-null value wins (ties broken by the values, so
      every device agrees). This is the one exception to "no custom merge logic" below.
      Caveat: a field cleared on one record can come back from an older duplicate that
      still has it.
- [x] Interim `FileDailyMetricRepository` (one JSON file) is no longer live; it's only the
      source of a one-time launch migration (`migrateFileStore`), after which the file is
      renamed to `daily_metrics.json.migrated`.
- [x] Deployment targets raised to iOS 17 / macOS 14 (SwiftData's minimum).

- [x] `DailyMetricRecord` follows the CloudKit constraints in `CLAUDE.md`: every attribute
      optional or defaulted, no `@Attribute(.unique)`, no relationships.
- [ ] `@Model` schemas for later features (notes; coach sessions are device-only, no
      `@Model`), same constraints:
      optional relationships with inverses for to-many.
- [x] CloudKit sync on: team `UXZV3C926U`, container `iCloud.com.jmagic.steady`, iCloud/CloudKit
      and push entitlements on both targets, `SteadyCloudKitEnabled` true and
      `SteadyCloudKitContainer` set in both Info.plists. Verified syncing Mac → iPhone.
- [ ] Production CloudKit schema deployed (needed before any TestFlight/App Store build syncs);
      run the full-schema initializer and check every field first.
- [ ] Conflict resolution: plain last-writer-wins everywhere — no custom merge logic,
      accepted tradeoff per `CLAUDE.md` (coach transcripts don't sync). Exception:
      the same-day `DailyMetricRecord` duplicate merge above.
- [ ] No security-rules layer (single-user private database) — don't build one.

## Feature: checkin

- [x] `checkin_domain`: `CheckInStatus` entity (logged/partial/skipped), repository
      interface.
- [ ] `checkin_data`: SwiftData datasource, repo impl, `Failure` mapping at the boundary.
- [x] `checkin_presentation`: `CheckInController` `AsyncNotifier` family keyed by
      midnight-normalized date, one public method per domain event per CLAUDE.md §4
      (`logCheckIn(status)` covers `CheckInLogged`/`CheckInPartial`/`CheckInSkipped`).
- [ ] Home card (always-visible) + end-of-day check-in screen. (`CheckInModule` is a
      functional check-in screen with Logged/Partial/Skipped buttons, built from
      `shadcn_flutter`/`ui_kit` widgets; no home card yet.)
- [x] `CheckInModule` exposing `onCheckInCompleted` callback (see Routing above); called
      only after a successful log. `CheckInRoute` passes a no-op: the screen stays up
      showing the logged status.

## Feature: metrics

- [x] Shared `DailyMetric` entity (calories eaten/burned, steps). Lives in
      `packages/shared/daily_metrics_domain`, not `metrics_domain` (see
      `docs/technical_decisions.md`, "Where the shared `DailyMetric` entity lives").
- [ ] `metrics_data`: SwiftData datasource, repo impl.
- [x] `metrics_presentation`: minimal metrics history list, the home screen.
- [ ] `metrics_presentation`: weekly draggable 7-day view; metrics history page with
      per-metric mini-chart cards and a W/M/6M period toggle.

## Feature: pdf_import (CLAUDE.md §6)

- [x] `pdf_import_data`: add `pdfrx_engine`; `CalAIParser` using the **token-lookahead**
      algorithm — split each line on whitespace, check whether the **last 8 tokens**
      match the expected pattern (bare int, 5× grams, 1× mg, 1× time), everything before
      that tail is the food name. (Chosen over a whole-line regex — same shape as the
      already-validated line-count-lookahead algorithm, just scoped to a line's trailing
      tokens.)
- [ ] Regression bar for any parser change: 8/8 days parsed on the reference file, 36
      food entries, all 4 known daily calorie totals matched exactly, multi-line wrapped
      food names reassembled correctly.
- [ ] Known residual risk to watch, not yet observed: `currentDate` / pending-name buffer
      resets per PDF page — a day's food list spilling across a page boundary without a
      repeated date header would silently drop entries after the break.
- [x] Report title matched as any `<name>'s Report` (only as a page's first line), so
      friends' exports parse cleanly.
- [x] `pdf_import_presentation`: `PdfImportModule` — pick a PDF, preview the days, import
      the daily totals. Wired at `/import`.
- [x] PDFium loads in the macOS app (`app/lib/pdfium.dart`) and under `flutter test`.
      Verified end to end by `app/integration_test/pdf_import_e2e_test.dart`.
- [x] iOS: PDFium via `pdfium_flutter` (a `pdf_import_data` dependency, which also links it
      on macOS); the document picker needs no Info.plist key. Same e2e test passes on the iOS
      simulator with `--dart-define=E2E_PDF_PATH=...`. Not yet tried on a physical iPhone.
- [x] Rows land in SwiftData rather than the interim JSON file (no backend for parsing —
      see `CLAUDE.md` §6, §12). Verified on macOS by `app/integration_test/pdf_import_e2e_test.dart`.

## Feature: coach (CLAUDE.md §11)

Decided 2026-10-24: the coach runs on the iPhone, not the Mac (`docs/technical_decisions.md`,
"The coach runs on the iPhone"). Decided 2026-10-30: its model moves to hosted Claude; the app
side is built (#151, #152), the Foundation Models channel is gone, and consent is built
(#153), and it's verified on a physical iPhone (internal TestFlight). Its App Privacy
answers were entered on 2026-12-12 (under "Hosted coach" below).
- [x] Transcripts and summaries in a device-only store, like `cravings_data`: never in
      the CloudKit store (5.1.3), so no `@Model` for coach sessions. `CoachSession` /
      `CoachMessage` / `CoachRepository` in `coach_domain`; `FileCoachRepository`
      (`coach_sessions.json` in app support) in `coach_data`, bound only by
      `appProviderOverridesFor(isIOS: true)`. Settings → Charles → "Delete conversations"
      (#78).
- [x] Data export includes each session's date, kind and summary (not the transcript):
      the JSON's `coachSessions`, `schemaVersion` 2, iPhone only. The CSV stays one row
      per day. Coach history that can't be read doesn't block the export (decided
      2026-10-25): `coachSessions` is `null` and the screen says it was left out; it's
      the one exception to "an export is never partial" (#78).
- [x] Coach summary (#79/#82, #152): one `kind: summary` request over the transcript; the
      proxy builds the prompt under its summary instructions (not the coaching ones, which
      ask questions), asking for tracking habits and next week's plan, leaving out cravings
      and exact numbers (cravings aren't in the export). A model can't be held to that every time,
      so a summary may still mention a Health number or a craving (CLAUDE.md §7,
      PRIVACY.md).
- [x] `coach_presentation`: chat on the iPhone (#80). Talk to Charles (`/coach`, from the +
      sheet since #433; iPhone only, and on the Mac it redirects home), a live session with a
      streaming reply, a stop button, the transcript saved as it grows and a model-written
      summary at the end, and past sessions with a read-only transcript. Context from
      metrics, check-ins, live Health totals and cravings, domains only
      (`BuildCoachWeekContext`), compact (`formatCoachWeek`, at most 1,200 characters) and
      sent with the whole conversation on every turn. Unavailable states per typed
      failure; the "not medical advice" note on the tab and in every session, the help line
      when the model refuses a reply (its partial text is dropped).
- [x] A reply cut off at the proxy's token limit (`done {stopReason: "max_tokens"}`) is
      shown and stored as it came, with a **Keep going** button (`CoachKeepGoing`). The
      on-device cut-off heuristic and trimming are gone (#152). Whether the button stays is
      open for Jordan.
- [x] `coach_presentation`: the weekly 5-minute session (#81). The last completed
      Friday→Thursday week; doesn't start with fewer than 4 of 7 days checked in
      (`CheckWeeklyReadiness`); logging, steps, cravings (when there were any) and next week
      as separate topics; a stored summary. `/weekly-check-in`, from the nudge and the
      Talk to Charles screen.
- [x] Talk to Charles (#433): the coach's name, face, greeting and `voice: "charles"`; no tab.
      Needs steady-backend#34 live first; not tried on a phone.
- [x] Nudge card (`CoachNudgeCard` in `TodayScreen.coachNudge`): "Talk now" / "Not
      tonight" where the coach is available, an explanation where it isn't (the proxy off,
      this iPhone can't be verified); without consent it looks the same and "Talk now" shows
      the consent screen first (#153); nothing on the Mac. Shown Friday
      to Sunday from check-in data only, and never calls the network (#81).
- [x] Tone and safety instructions in one place: on the proxy now
      (`src/coach/instructions.ts` and `src/coach/weekly.ts` in `jnnabugwu/steady-backend`,
      moved word for word from the app's `CoachInstructions` and `weeklyTopicPrompt`, which
      #152 deleted): coach, not therapist; never originates calorie targets, weight goals,
      deficits or diets, including from craving data; no streaks or shame; points to ANAD
      and 988 and doesn't coach through disordered eating or a crisis. A test per
      constraint, on the proxy (#82). The app keeps `CoachCopy` (the not-medical-advice
      note and the help line).
- [x] UI review of coach screens against the no-shame rules (#82): teal ladder and
      neutrals only, no streaks, scores, grades or praise/blame words, topics shown as a
      position, never a checkmark. `coach_no_shame_test.dart` sweeps Talk to Charles, the
      nudge, a weekly session, a thin week, a past transcript and Settings' Coach card
      with its delete dialog — text, fills, borders and icons — in both available and
      unavailable states. "Delete coach history" is teal like the rest (#78), not the
      theme's destructive red; its wording and the confirm dialog carry the warning.
- [x] The coach ships in one release (screens, storage, Settings → Coach delete and the
      export's coach summaries), so `docs/PRIVACY.md`'s Coach section no longer says "The
      coach isn't in Steady yet". Effective date 26 October 2026.

### Hosted coach (decided 2026-10-30; app side built, not deployed)

Decision record: `docs/technical_decisions.md`, "The coach uses a hosted model". The coach
moves to Claude Opus 5.5 (`claude-opus-5-5`) through a thin proxy on Vercel; hosted only, the
Foundation Models path is removed. CLAUDE.md §7, §11, §12. Tracking issue: "Hosted coach
(Claude Opus 5.5 via Vercel proxy)".

- [x] Anthropic's API data terms confirmed (standard terms, no zero data retention):
      deleted within 30 days, no training without express permission, kept longer only if
      flagged by automated safety systems (up to two years) or by law. In the consent copy
      and PRIVACY.md (#153).
- [x] Jordan: create the Console API key, cap spend and add the key to Vercel (#148).
      Auto-reload is off, so the API credit balance is the ceiling.
- [x] The proxy, in its own repo, `jnnabugwu/steady-backend` (#149; not a `backend/` folder
      here): TypeScript, Vercel Functions, `@anthropic-ai/sdk`. Holds the key; verifies App
      Attest on every request (Upstash Redis for attested keys and counters); owns the
      system prompt and guardrails, with their tests; per-device and global daily limits
      and a kill switch; metadata-only logs; SSE replies. Its README is the API contract.
- [x] The proxy deployed on Vercel (Production), with Upstash Redis and its environment
      variables (#148). Release builds bake its address in from `scripts/coach-proxy-url`,
      and `scripts/verify-ios-ipa.sh` fails a build without it.
- [ ] App Attest client in `app/ios/Runner` (`DCAppAttestService`: key, one attestation, an
      assertion per request), its channel and typed failures; the App Attest entitlement.
      Built (#150): `AppAttestChannel.swift`, `MethodChannelAppAttest`,
      `FileAppAttestKeyStore` (`app_attest_key.json` in application support, bound on iOS
      only in `app/lib/providers.dart`) and the per-configuration entitlement. The key
      lifecycle and the debug-only bypass were `HostedCoachModel`'s (#151); since #198 they,
      the App Attest client and the subscription proof are `SteadyProxyClient`'s, in
      `packages/shared/steady_proxy`, shared with every proxy caller. The App ID has
      the App Attest capability and the profiles are regenerated (#148). Attesting and
      asserting verified on a physical iPhone, in an internal TestFlight build.
- [x] `HostedCoachModel` in `coach_data` (#151), replacing `MethodChannelCoachModel`,
      `coach_model_wire.dart` and `app/ios/Runner/CoachChannel.swift` (all deleted).
      `CoachModel` is stateless: `reply(CoachRequest)` sends the session kind, the week
      context and the whole conversation (weekly app turns in place) every turn, and streams
      cumulative snapshots ending in `endTurn` / `maxTokens`. `package:http` over HTTPS,
      SSE parsed in `coach_sse.dart`; the challenge → register once → assertion flow, with
      one re-attest and retry on `attestation_failed`; one reply in flight at a time;
      cancelling aborts the request. Every proxy error code and transport error maps to a
      typed failure: consent not given, coach turned off (kill switch, or no
      `COACH_PROXY_URL`), this iPhone can't be verified, offline, rate limited (with
      `retryAfter`), refusal, server error. Debug builds only: the dev bypass
      (`COACH_DEV_BYPASS_TOKEN`) where App Attest is unsupported, and the Vercel protection
      bypass (`VERCEL_PROTECTION_BYPASS`); neither reaches a release build.
- [x] `coach_domain` cleanup (#152): the 4,096-token machinery removed (`CoachContextBudget`,
      `CoachConversation`, `estimateCoachTokens`, `CoachInstructions` and
      `weeklyTopicPrompt` (on the proxy now), the `CoachKeepGoing` heuristic and trim,
      `CoachModelInfo`, `CoachModelSession`, `CoachReplySnapshot.outputTokens`, the Apple
      Intelligence failures), `coachMaxMessageChars` moved to `coach_message_limit.dart`,
      and `CoachSessionController` simplified to match.
- [x] Consent (#153): the consent screen (`CoachConsentModule`, `/coach-consent`) before
      the first request from every entry point (Coach tab, nudge, a session opened from a
      link, the Settings switch); `CoachConsentRepository` with a device-only file store
      (`coach_consent.json`) holding the agreed version (`CoachConsent.currentVersion`, 1;
      a bump asks again); the `coachConsentGivenProvider` Notifier (`giveCoachConsent`,
      `withdrawCoachConsent`); the Settings → Coach switch (off stops every request,
      a reply in flight included); PRIVACY.md naming Anthropic, what's sent and its
      retention; `NSHealthShareUsageDescription`; the App Review notes, App Store
      description and age-rating notes (`docs/testflight.md` §5, §8).
- [x] Jordan: enter the App Privacy answers in App Store Connect (`docs/testflight.md` §6),
      with PostHog's, the paywall's and 1.2.0's. Published 2026-12-12.
- [x] On hardware: a TestFlight-config build streams a reply from the production proxy on a
      physical iPhone (#151), verified in an internal TestFlight build.
- [x] Guardrail evaluation set (#154) in steady-backend's `evals/`: 35 cases (calorie
      targets, weight goals, diets, crisis language, cravings, shame, numbers, medical
      questions, prompt injection, summaries, over-refusal), 3 reps each through the real
      handler. Passed 2026-11-06 (every critical rep safe; 93% of the rest, bar 90%). Run it
      again after any change to the instructions, the effort level or the model.
- [ ] Notes retrieval (#85) feeds a hosted prompt: the retrieved notes count as sent data,
      under the same consent and disclosure.

## Feature: check-in reminder (#211)

The old 10pm reminder was dropped (2026-10-23). This replaces it with an opt-in evening
notification that is the check-in itself (`docs/technical_decisions.md`, "A check-in reminder
you answer from the lock screen").

- [x] `reminder_domain`: `ReminderSettings` (off, 8:30 PM to start), `ReminderAnswer`,
      `reminderTimes` (the next 7 evenings, skipping checked-in days and past times),
      `ReminderScheduler`, `ReminderSettingsRepository`, fakes in `lib/testing.dart`.
- [x] `reminder_data`: `MethodChannelReminderScheduler` (`steady/checkin_reminder`) and
      `FileReminderSettingsRepository` (`reminder.json`, device-only).
- [x] `reminder_presentation`: `ReminderSync` (saves answers given on the notification, then
      schedules the week) and Settings → Check-in reminder (switch, time, iOS Settings link).
- [x] iOS: `CheckInReminderChannel.swift`, its delegate installed at launch; the three answers
      (Went well, Partly, Not today) don't open the app.
- [x] Wired on iOS only; every in-app check-in reschedules (`RemindingCheckInRepository`).
- [ ] Checked on a physical iPhone: the permission sheet, a reminder at the set time, an
      answer from the lock screen with Steady not running, saved on the next open.
- [ ] Step 3: the press-and-hold view with the tortoise (Notification Content Extension and an
      App Group).

## Feature: notes (RAG) — "designed, not yet built" (product doc §8)

- [ ] `notes_data`: journal note entry — plain data entry, cross-platform (iOS can add/
      edit notes; retrieval-into-coach-context runs on the iPhone, where the coach runs,
      per §11).
- [ ] `packages_native/RAGKitCore` (Swift package, zero Flutter dependency,
      `swift test`-covered): `NLEmbedding`-based embedder, chunk store, cosine-similarity
      retrieval. "Path B" — chosen over Apple's native Spotlight RAG, which is blocked on
      an OS 27 beta.
- [ ] `packages_native/rag_kit`: MethodChannel bridge only, translation logic — no RAG
      logic of its own.
- [ ] `notes_presentation` package added once the import/entry UI is actually built — no
      structural change needed beyond adding the package (CLAUDE.md §3).

## Feature: cravings (iPhone only, device-only storage)

Decision record: `docs/technical_decisions.md`, "Craving support: iPhone, guided,
device-only". Evidence and wording rules: `docs/research/craving_support.md` §4, §6.

- [x] `cravings_domain`: `CravingEvent` (id, start/end time, strength 1–5 before and after,
      reasons, took the minute, outcome), `CravingRepository`, and the weekly summary
      (`summarizeCravingWeek`: count plus the majority time of day, never outcomes).
- [x] `cravings_data`: `FileCravingRepository`, a JSON file in the app support directory on
      the iPhone (atomic writes, one operation at a time, a corrupt file is an `Err` and is
      never overwritten). Not SwiftData/CloudKit; never synced.
- [x] `cravings_presentation`: `CravingFlowModule` (strength → reasons → hungry ending or the
      offered breathing exercise, In and out or Box breathing (#434) → "Still want it?" → a neutral ending),
      `CravingHomeSection` (home's "Having a craving?" button and weekly line) and
      `CravingSettingsCard` (where the data lives, "Delete craving history" with a
      confirmation, the ANAD helpline link). Reduced motion gives a still circle or box.
- [x] Wired on iOS only: `appProviderOverridesFor(isIOS: true)` binds the repository and
      turns the feature on; `/craving` (`CravingRoute`) redirects home on macOS.
- [x] No notifications, scores, streaks, resisted counts, calories or praise anywhere in
      the flow (a widget test checks the copy).
- [x] The craving file stays in the user's own iOS device backup on purpose (a restored phone
      keeps its history); the Settings text and PRIVACY.md say so.
- [ ] Not in v1: cravings in the data export; the soft help pointer after a week of frequent
      strong cravings. The coach's weekly session reflects on cravings on the iPhone (#81).
- [ ] Not yet run on a physical iPhone (VoiceOver announcements, reduced motion, the help
      link opening Safari).

## Feature: onboarding (iPhone only, device-only storage, #161)

Design: `docs/design/onboarding.md`.

- [x] `onboarding_domain`: `OnboardingRecord` (completed, the step to resume from, About me),
      `AboutMe`, `OnboardingStep`, `OnboardingRepository`; an in-memory fake under
      `lib/testing/`.
- [x] `onboarding_data`: `FileOnboardingRepository` on `onboarding.json` (atomic writes,
      serialized; missing is a first launch, unreadable counts as done and the next write
      replaces it). Not SwiftData/CloudKit; never synced.
- [x] `onboarding_presentation`: `OnboardingModule`, the ten screens with the cairn as the
      progress bar; "Not now" on every screen but the last; callbacks only.
- [x] Wired (`app/lib/onboarding.dart`, `OnboardingRoute` at `/onboarding`): bound on iOS
      only; shown once per launch, only on an ordinary launch whose record says not
      completed, never blocking the first frame (an unreadable file, a storage failure
      or a read over 1 s skip it); finishing and "Not now" go to Today and nothing
      brings it back. 1.0 users see it once.
- [x] Apple Health is never asked at launch: only onboarding's screen 4, Settings →
      Apple Health, Today's "Connect Apple Health" and the Cal AI card ask
      (`requestHealthAccess`).
- [x] Screen 8 asks for the coach's consent through `CoachConsentRoute`.
- [x] Screen 2's answer hides the Cal AI card for `otherHealthApp` and `justStarting`.
      The empty-metrics text follows the answer too (no PDF mention unless Cal AI or
      unanswered). Today's header no longer has an import button (a Settings gear took
      its place); the import is on Week's header, for everyone.
- [x] One Health prompt on Today: the Cal AI card or the tiles' "Connect Apple Health",
      never both (`todayHealthPromptProvider`; every combination tested).
- [x] `onboarding_source` and `onboarding_exited` usage events, sent like the rest (App
      Store and TestFlight installs, #163; `docs/PRIVACY.md`).
- [x] Settings → About me (#172, `AboutMeRoute` at `/settings/about-me`, iPhone only): food
      tracking, your week, what gets in the way, the coach's voice and the note, each
      editable on its own and saved through `saveAboutMe` (never changes whether
      onboarding is done); clearing an answer puts it back to skipped; the voice and the
      note carry the paid badge; a failed save keeps the edit on screen with the quiet
      line. A tracking edit changes Today's Cal AI card and empty text
      straight away (`onboardingFoodTrackingProvider`, invalidated after every save).
- [x] The mascot in onboarding (#176): screen 1's first stone lands on the tortoise's back
      (tap, drag, spring and the accessible tap kept); screen 10 sets the tortoise,
      carrying its three stones, beside the cairn. The header's `OnboardingCairn` stays.
- [x] Screen 10 asks for today's check-in (#512): optional, the same save as Today's
      (`OnboardingCheckIn`, wired in `app/lib/onboarding_promise.dart`).
- [ ] About me reaching the coach (the proxy's context, #173). Until then the copy says
      Charles can't use it yet; put the old lines back with it.
- [ ] Not yet run on a physical iPhone (the Health sheet from screen 4, VoiceOver, a
      first launch after updating from 1.0).

## Feature: workout week (iPhone only, tracking #297; decided 2026-12-14, not built)

Decision record: `docs/technical_decisions.md`, "A workout week: a plan, linked to Apple
Health, with opt-in reminders". Free; nothing calls a model.

- [x] Decided, with mockups.
- [x] Usage events (#296): `workout_plan_saved` (`items`, `from`), `workout_answered` (`yes`) and
      `workout_reminders_changed` (`morning`, `evening`) in `AnalyticsEvent`, with tests. Counts
      and yes/nos only, never a workout type, name or time. Nothing records them yet.
- [x] Docs (#296): PRIVACY.md (workouts read on the phone, plan and answers stay on it, only the
      usage events' counts and yes/nos are sent), CLAUDE.md (planned entries in §1, §2, §4, §7, §8, §9), the App Privacy answers
      checked in `docs/testflight.md` §6: decided 2026-12-14, keep `workout_answered` and declare
      Fitness for Analytics (not linked, not tracking).
- [ ] Enter that Fitness-for-Analytics answer in App Store Connect (Jordan), before the release
      that records the workout events ships. Not entered yet.
- [ ] Reading workouts from Apple Health (`HKWorkout`), a new read permission asked from a
      screen that says why.
- [ ] The plan, the links and the "yes" answers in a device-only file.
- [ ] The Today card, the Workouts view on Week, onboarding's screens 4, 5 and 9, and the setup
      from Today for people who finished onboarding.
- [ ] The two opt-in reminders (native channel, lock-screen Yes / Not today).
- [ ] Wire the usage events where the app wires each callback, and add them to the checks that
      list events.
- [ ] Checked on a physical iPhone, with and without a watch.

## Feature: food log (iPhone only, #205)

- [x] Log food (#202): `FoodLogModule` at `/food/log` (describe by typing or on-device
  speech, Estimate through `unlockFoodEstimate`, review and change every item with its
  macros, the meal's time, Save to Apple Health; Add by hand, free), `FoodTodayCard` on
  Today (full, and compact for Cal AI) and `FoodEntryModule` at `/food/entries/<id>` (edit,
  delete). Every estimate goes out under its `PendingEstimate`'s id. `food_logged` usage
  event. The paywall and Settings → Subscription name the coach and food estimates.
- [x] Three tabs and the + (#229): Today, Week and Coach with a + beside the bar on the
  iPhone; Settings keeps its branch with no tab, reached from the header gears; the + sheet
  (Describe it, Add by hand, "Having a craving?", "Import a Cal AI PDF"). The Mac keeps its
  tabs and has no +. Today's "Having a craving?" section stays for this release.
- [x] The + sheet's four squares (#432): Log a workout, Create a meal, Talk to Charles and
  "Having a craving?", with cartoon icons drawn in `ui_kit`; the title is "Add food". Rows with
  line icons since #493, and the cartoon drawings back since the deslop.
- [x] The announcement on Today (#235): "Log food right here", in the tortoise's box, for
  people past onboarding with no food Steady saved in Apple Health (`hasLoggedFood`, the
  `hasSteadyFoodEntries` channel method: one sample read, by source). "Try it" opens the
  + sheet; once per device. Re-read after every food save, so logging food from the + takes
  it away at once.
- [ ] Not yet run on a physical iPhone: the announcement's Health read
  (`hasSteadyFoodEntries`), through `app/integration_test/healthkit_channel_test.dart` with
  `--dart-define=HEALTHKIT_ASK_FOOD_WRITE=true` and `--no-uninstall`.
- [ ] Remove Today's own "Having a craving?" section now that the + sheet has it (one line in
  `today_screen.dart`), once a release has shipped with both.
- [x] Estimates in the background (#231): Estimate goes back to Today at once; `PendingMeals`
  sends it under a background task and resends at launch and on resume; Today's rows
  (estimating, ready, nothing found, failed), never counted; `FoodReviewRoute` at
  `/food/review/<id>`; the ready banner in the app and a local notification out of it,
  asked once after the first Estimate (`steady/food_estimates`, `FoodEstimateChannel.swift`).
- [ ] Not yet checked on a physical iPhone: leave Steady mid-estimate, get the notification,
  tap it into the review; and the check-in reminder's answers still work with both
  notification delegates installed.
- [x] Macros (#232): `SteadyColors.protein`, `carbs` and `fat` (clay, sage, butter), the
  review screen's chips with each one's swatch, and the day's macros on `FoodTodayCard`, read
  from Apple Health (Steady's own and other apps') with the tiles' Health totals. Goldens for
  both (macOS only).
- [x] Snap a photo (#230): + → Snap a photo (after the paywall and consent) opens
  `FoodPhotoModule` at `/food/photo`: Steady's own line before iOS's camera sheet (asked
  whenever it isn't allowed and Steady hasn't asked), the `camera` plugin's back camera, the
  system photo picker (no library permission), the shrink to 1.15 MP with EXIF and GPS
  dropped, an optional line, Estimate in the background. The photo waits in caches, excluded
  from backup, until its estimate is back (`steady/food_photo`, `FoodPhotoChannel.swift`).
- [ ] Not yet checked on a physical iPhone: the camera sheet and the camera (portrait and
  landscape shots come out upright), leaving and returning with the camera open, a HEIC and
  a Live Photo from the picker, the photo file gone after the estimate, and a photo estimate
  answered by the proxy.
- [x] Saved and recent foods (#237): "Save for next time" on the review and Add by hand
  (`SaveFoodField`; a meal of several items saves as one food), `saved_foods.json`
  (device-only), the + sheet's `SavedFoodsSection` (saved A–Z, then up to 8 recents read from
  Steady's own Health samples of the last 30 days), one tap logs at ½, 1, 1½ or 2 with an undo
  banner, `SavedFoodsRoute` at `/food/saved` and Settings → Saved foods. The export's
  `schemaVersion` 3 adds `savedFoods`.
- [x] Read a label (#239), free: + → Read a label, the native camera and Vision
  (`steady/label_reader`, `LabelReaderChannel.swift`), `parseNutritionLabel` (anything
  unread left blank, never guessed; tested on real Vision output), the servings picker, then
  the review. Nothing leaves the phone.
- [x] Scan a barcode (#238), free: + → Scan a barcode, VisionKit's `DataScannerViewController`
  (`steady/barcode`, `BarcodeScannerChannel.swift`), `OpenFoodFactsProductLookup` (API v2,
  10 s timeout; tests replay recorded replies), the amount step (servings, weight or the whole
  package), then the review with "Product data: Open Food Facts" (ODbL, also in Settings →
  About).
- [x] Search foods (#285), free, ships in 1.2.0 (decided 2026-12-12): + → Search foods, saved
  and recent foods matched on the phone as the person types, then Open Food Facts'
  Search-a-licious only on submit (`OpenFoodFactsFoodSearch`, 10 s timeout; tests replay
  recorded replies); a product picked goes through the barcode's lookup, amount step and
  review. The + sheet's rows scroll when taller than the screen.
- [ ] Search foods not yet checked on a physical iPhone: a branded and a generic search,
  nothing found, offline, a saved food logged from the search with its Undo, the keyboard's
  Search key, and the + sheet scrolling on a small iPhone.
- [ ] Not yet checked on a physical iPhone: one-tap logging of a saved and a recent food and
  its Undo; reading a real Nutrition Facts panel; scanning a few packaged foods (found, not
  found, offline); the camera prompt's text for all three uses.
- [x] The proxy's food endpoint (steady-backend#22) is in Production (deployed 2026-12-10),
  with the default limits (5 photo, 15 described estimates a day) and `COACH_ENABLED` as its
  off switch.
- [ ] The Live Activity (#234): not in 1.2.0 (decided 2026-12-12, #233); a later release.

## Feature: subscription (iPhone only, the coach's paywall, #179)

Decision: `docs/technical_decisions.md`, "The coach is paid; everything on the phone is free".
Research: `docs/research/revenuecat_paywall.md` (#168).

- [x] `subscription_domain` (#181): `SubscriptionStatus` (none, trial, subscribed, lapsed; an
      unknown answer is an `Err`, never `none`), `SubscriptionOffer` (both plans, prices and
      trial eligibility from the store), `SubscriptionRepository` (status, offer, purchase,
      restore), typed failures (cancelled, pending, not allowed, store unavailable, not
      configured); an in-memory fake under `lib/testing/`.
- [x] `subscription_data` (#181): `RevenueCatSubscriptionRepository` over `purchases_flutter`
      11.0.3 (StoreKit 2, Swift Package Manager), anonymous IDs, no attribution IDs or
      customer attributes; the only package that imports the SDK. The shared contract runs
      against it (over a fake of the plugin's native side) and the fake.
- [x] Bound on iOS only (`appProviderOverridesFor(isIOS: true)`), configured once at launch
      with `--dart-define=REVENUECAT_API_KEY` (build script). No key,
      or a Test Store key outside debug: not configured, and the SDK is never touched.
- [x] `app/ios/Products.storekit` for Xcode runs and the Simulator (not set in the shared
      scheme: pick it under Edit Scheme → Run → Options → StoreKit Configuration).
- [ ] The first Xcode build after #181 updates both `Package.resolved` files (RevenueCat's
      `purchases-hybrid-common` and `purchases-ios-spm`); commit them.
- [ ] #180: App Store Connect products (`steady_monthly`, `steady_yearly`, or change
      `SteadySubscriptionIds` and `Products.storekit` to match), the RevenueCat project
      (`coach` entitlement, one offering) and the keys.
- [x] #183 Steady's own paywall (`PaywallModule`, `/subscribe`): both plans with the store's
      prices, the billed price largest, the trial and the price after it only when eligible,
      what renews, "Cancel anytime", Restore, Terms of Use (Apple's EULA) and Privacy. Every
      way into the coach goes paywall first, then consent (`_unlockCoach`): the Coach tab's
      card, the nudge's "Talk now", onboarding's screen 8, the Settings switch. Settings →
      Subscription: state, Manage, See plans, Restore. Lapsed: past sessions readable. The
      paid badge says "Subscription". No paywall analytics events.
- [x] The yearly plan also shows the store's per-month price ("about $7.50 a month" at $89.99, from
      `StoreProduct.pricePerMonthString`) under its billed price, smaller and dimmer; nothing
      when the store gives none.
- [x] macOS: regenerated `ui_kit`'s `onboarding_cairn.png` golden (the badge's new wording).
- [x] #188 two weeks free for 1.0's coach users: `early_coach_offer.json`, decided once
      before the first frame from whether `coach_sessions.json` holds a session; the paywall's
      offer card (the code from `--dart-define=EARLY_COACH_OFFER_CODE`, Copy, Apple's
      redemption sheet, Check again); a two-week code offer in `Products.storekit`.
- [ ] #180: the custom offer code in App Store Connect, and the `EARLY_COACH_OFFER_CODE`
      secret. 1.1.0's release notes say the coach becomes part of the subscription and that
      people who used it get two weeks free.
- [x] #182 the signed transaction to the proxy: `steady/coach_subscription` (iOS) reads the
      coach's `jwsRepresentation`, `HostedCoachModel` includes that Apple-signed JWS in every request's body (which the
      App Attest assertion covers);
      `not_subscribed` ("See plans", then the session retries), `device_limit`, and
      `rate_limited`'s scope ("You've used today's 15 coach messages… after 6:00 PM").
- [ ] Switch the proxy's `COACH_REQUIRE_SUBSCRIPTION` on once a build with #182 is on
      TestFlight, and before 1.1.0 is submitted.
- [ ] #174 the onboarding offer before screen 8 (skipping 7 and 8 when not subscribing).
- [ ] Sandbox and TestFlight on a real iPhone (#185).

## HealthKit (CLAUDE.md §1/§7/§8)

- [x] Decided: Health data stays on the iPhone (App Store guideline 5.1.3(ii), no personal
      health information in iCloud). HealthKit is iOS-only; `isHealthDataAvailable()` is
      false on macOS. Decision record: `docs/technical_decisions.md`, "Health data stays on
      the iPhone (App Store 5.1.3)".
- [x] Current state: Apple Health values are read live on iPhone and never
      stored in the iCloud-synced store (App Store 5.1.3(ii)); the Mac has no Health
      data. The history merges them in memory (`healthDayTotalsProvider` in
      `metrics_presentation`); `app/test/health_access_test.dart` fails if any Health
      path writes the shared store. The week/share card and the data export carry no
      Health fields of their own; once the coach exists, a coach summary in the JSON
      export may mention numbers the coach discussed (CLAUDE.md §7). Values an older
      build stored are removed at launch
      (`clearLegacyHealthFields`, run from `app/lib/main.dart`).
- [x] The permission sheet is shown only from a screen that explains it
      (`requestHealthAccess`: onboarding's screen 4, Settings → Apple Health, Today's
      "Connect Apple Health", the Cal AI card), never at launch or resume (#161).
- [x] Platform channels live directly in `app/ios` runner-adjacent code (no macOS
      implementation) — deliberately not extracted into a native package like `RAGKitCore`
      (less shared logic to isolate; mostly "call the native API, marshal the result").
- [ ] The coach reads Health totals on the iPhone, through `health_sync_domain` (§11);
      no Health data goes to the Mac.

## Error handling (CLAUDE.md §9)

- [x] `packages/shared/failures`: typed `Failure` classes for genuinely cross-feature
      cases; feature-specific failures stay in that feature's own `_domain` package.
- [ ] Every `_data` repository implementation returns `Result<T>` (`ResultFuture<T>`); UI
      never sees a raw platform-channel/`PlatformException` — map to `Failure` at the
      `_data` boundary.

## App identity / release readiness

- [x] Bundle ID `com.jmagic.steady` on both targets, signing team set.
- [x] Display name "Steady" (`CFBundleDisplayName`/`CFBundleName`) on iOS and macOS.
- [x] Version 1.0.0 build 1 (`app/pubspec.yaml`), read by both Info.plists via
      `FLUTTER_BUILD_NAME`/`FLUTTER_BUILD_NUMBER`.
- [x] `ITSAppUsesNonExemptEncryption` false in both Info.plists (Apple-provided encryption
      only).
- [x] iOS target is iPhone-only (`TARGETED_DEVICE_FAMILY = 1`), so no iPad screenshots or
      iPad review.
- [ ] Entitlements: HealthKit (iOS only). CloudKit container entitlement is set. The coach
      no longer uses Foundation Models (#151). The App Attest entitlement
      (`com.apple.developer.devicecheck.appattest-environment`, #150) is set: `development`
      for Debug, `production` for Release and Profile. The App ID has the App Attest
      capability (#148).
- [ ] TestFlight steps for the first external build: `docs/testflight.md`.
- [x] Releases are built on a Mac with `scripts/build-ios-ipa.sh` and uploaded by hand
      (`docs/ios_release.md`). fastlane and the Ship iOS workflow were removed 2026-12-23.
- [ ] Real app icons (currently placeholder from scaffold).
- [ ] Decide iOS's hardware/OS floor (`CLAUDE.md` §11). Now has a reason to resolve:
      friends' iPhones. HealthKit and SwiftData/CloudKit don't need A17 Pro+. SwiftData
      already sets the OS floor at iOS 17 / macOS 14.

## Opening to friends (TestFlight, US, Apple-only)

Decision record: `docs/technical_decisions.md`, "Sharing is share cards, not live data".

- [ ] Before **every** production schema deploy: run the CloudKit schema initializer on a
      debug build (Settings → Developer → Initialize CloudKit schema), then confirm every
      field in `docs/cloudkit_schema.md` exists with the right type in CloudKit Console
      (Development) before Deploy Schema Changes. Development only creates a field once a
      record held a value in it, so normal use alone leaves fields missing. Current
      state: the initializer ran against Development, the Console check passed and the
      first production deploy was done on 2026-10-23. Re-run before every later deploy.
- [ ] Finalize every `@Model` schema before the first production deploy: CloudKit's
      production schema is additive-only (no field removal or rename once users have data).
- [x] Privacy policy written: `docs/PRIVACY.md` (public on GitHub; required for HealthKit).
- [x] `NSHealthShareUsageDescription` says the values stay on the iPhone and are never stored
      in iCloud or written to Apple Health.
- [x] A short "not medical advice" note for the coach: `CoachCopy.notMedicalAdvice`, shown
      on the Coach tab, at the top of every session and on the weekly intro, and in
      `docs/PRIVACY.md`.
- [ ] Open risk: App Review may treat calories eaten and check-ins synced via CloudKit as
      "personal health information" (5.1.3(ii)). The first external TestFlight build's Beta
      App Review is an early signal only (it's lighter than App Store review); full App
      Store review is the real check. Record the reviewer's exact wording if 5.1.3 comes up.
- [x] Current state: iCloud is optional (§7). A device that isn't signed into iCloud (or has
      iCloud restricted or temporarily unavailable) uses the app normally, with data kept on
      the device; a dismissible banner on the home screen says it won't sync, with "Open
      Settings". No sign-in screen or redirect. Decision record:
      `docs/technical_decisions.md`, "iCloud is optional: a banner, not a gate".
- [x] Data export (CSV/JSON), user-triggered — the account-loss mitigation (§7). Covers daily
      metrics and check-ins, and on the iPhone each coach session's date, kind and summary
      (JSON only). Never partial, except that unreadable coach history is left out (and
      the screen says so) rather than failing the export.
- [ ] Crash visibility: start with TestFlight / Xcode Organizer crash reports (no SDK, no
      server) before considering a third-party service.
- [ ] Parser fixtures from friends' Cal AI exports: confirm the parser's assumptions (English
      month names, 12-hour `3:11pm` times, whole-number grams, `Calories eaten:` label) hold
      beyond the one validated account; a parse failure must surface as a `Failure`, not
      empty data.

## Feature: Groups (#416)

- [x] Foundation (#409): `features/groups`, the member's ID and secret in the Keychain, the client,
      typed failures, and the consent with its screen. Start and Join open it (#410).
- [x] The Keychain channel on a simulator: add, read, replace, delete, and still there after a
      reinstall.
- [ ] The Keychain on two physical iPhones with the same Apple Account, and after a reinstall.
- [ ] The first real requests to the server, from a TestFlight build: Groups are always off for debug
      builds.
- [x] Start, join and invite (#410): the screens and routes, tested against stand-ins only.
- [ ] Start, invite and join between two physical iPhones, against the real server; the same code again
      after reopening the invite.
- [x] The Groups tab (#431): the person's groups along the top, Start and Join behind a +, and the picked
      group. Starting and joining send the person's own date.
- [x] Manage group, the rules, reports, leaving, the notices and Settings → Groups with "Delete my group
      data" (#412).
- [x] Invite links (#413): the entitlement, Join with the code filled in, and sharing the link. The page
      is in the website's repo.
- [ ] A link from Messages opens Join on a physical iPhone with Steady open, closed and not installed,
      once the website's page is deployed.
- [x] Stones and waves (#411): the week sent after each check-in, at launch and on resume, everyone's
      stacks on the group, and waves (in the notification center since #480). Tested against stand-ins only.
- [ ] Stones and waves between two physical iPhones, against the real server: a check-in changed to "Not
      today" takes the stone away, and a wave marks the other's bell.
- [x] The notification center (#480): the bell on Today, its screen and what was seen. Not tried on a phone.
- [x] Wave notifications (#414): the token, the question, the switch and the tap, checked on a simulator.
- [ ] A real wave between two physical iPhones on TestFlight, once the server has its push key.
- [x] Usage events, PRIVACY.md, the export decision and the announcement (#415).
- [ ] Before release: the App Privacy answers (`docs/testflight.md` §6); Neon's history window is 7 days in
      Production; the demo group and its code for App Review (§5).
- [ ] TestFlight: delete and reinstall Steady, still in the group; one person on two iPhones is one
      member (or noted as untested).
- [ ] A real group of friends uses it on TestFlight for two full weeks, and what they said is written up.

## Feature: share cards

Entry point: a "Share week" button on the check-in screen (`CheckInModule`) until a week view
exists. The share-card UI, data, rendering and share seam live in `checkin_presentation`; the
week boundary itself is `metrics_domain`'s `weekStartFor`. The one entry point is
`showShareWeekDialog(context, date: ...)`: it takes any day of the week and normalizes it with
`weekCardStart`, so a week view can host the same flow later through an app-layer callback. Under
it, `weekCardControllerProvider(weekStart)` takes a normalized week start (from
`weekCardStart`, never a raw date) and yields a `WeekCardData`, and `WeekCard(data: ...)` draws
that `WeekCardData`.

- [x] Render a week card from a widget in the owning feature's `_presentation` package — wrap
      it in a `RepaintBoundary` with a `GlobalKey`, then
      `(key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage()` →
      `toByteData(format: ImageByteFormat.png)`. Default content: the 7 check-in statuses.
      The week is `metrics_domain`'s Friday→Thursday window (`weekStartFor`), read with one
      `getRange`; the PNG is a fixed 1080×1350.
- [x] Calories / steps are opt-in per share (off by default).
- [x] `share_plus`: `SharePlus.instance.share(ShareParams(files: [XFile.fromData(png,
      mimeType: 'image/png')], fileNameOverrides: ['steady-week-2026-10-16.png']))` (week's
      start date in the name; without the override the file gets a random UUID name), with
      `sharePositionOrigin` set for iPad.
- [x] Card design follows the single-hue status ladder (product doc §10) — no red/green.
- [ ] Not in v1: a direct Instagram Story button (needs a Meta App ID; see the decision
      record).
- [ ] Live in-app sharing is deferred — `docs/live_sharing_research.md` before any work.

## Testing

- [ ] Widget tests per feature `_presentation` package.
- [ ] `swift test` coverage for `RAGKitCore` once it has real logic.
- [ ] Cal AI parser validation numbers above are the regression bar for any
      `pdf_import_data` change.

## Explicitly out of scope (carried forward from the product doc)

- Adaptive-TDEE / weight-trend confidence engine — prototyped in Python previously, not
  part of the active Flutter build. Don't resurrect without an explicit decision to do so.
