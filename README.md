# Steady

A personal-use iOS + macOS app for tracking food, steps, and consistency — with an
on-device coach.

Steady isn't a calorie-counting app in the usual sense — it doesn't replace [Cal AI](https://calai.app)
as the food log. Its job is to make *tracking itself* more consistent: importing what
Cal AI already captured, showing calories/steps/burn in an adjustable 7-day window, and
running a lightweight end-of-day check-in (logged / partial / skipped) that's the real
signal for how tracking is going, since it's self-reported rather than inferred. No
streaks, no red X's, no shame-coded visuals for missed days.

An on-device **coach** (not "therapist") is available for craving support and a weekly
5-minute check-in session — it reflects on your own logged data and asks questions, it
never hands down calorie targets or diet prescriptions.

## Platform & stack

One Flutter codebase, two platform targets — iOS and macOS, not two separate apps.

| Layer | Choice |
| --- | --- |
| Client | Flutter — iOS + macOS |
| Local persistence, sync, and auth | **SwiftData (CloudKit-backed)** — Apple ID is the entire auth story, no separate login system |
| Step / energy data | **HealthKit** on iOS only, read live and never stored in iCloud (App Store 5.1.3); no Health data on the Mac |
| Coach model | Hosted **Claude Opus 5.5**, reached only through Steady's own thin proxy on Vercel (`jnnabugwu/steady-backend`), after the person's consent — **iPhone only**, where Health data and cravings live; transcripts are stored only on the device. The Mac has no coach |
| PDF parsing | **`pdfrx_engine`** (pure Dart) — parses Cal AI weekly exports on-device, no backend at all |
| Routing | **go_router** with `go_router_builder` / `@TypedGoRoute` — typed, date-carrying routes for links into a specific day (e.g. `/checkin/<date>` from a cold start) |

There is no backend beyond the coach's stateless proxy (it holds the API key and checks App
Attest), and no separate auth system — CloudKit's per-account private container already
covers both. See [`CLAUDE.md`](CLAUDE.md) for the full reasoning
behind each of these choices.

## Repo layout

Feature-First Clean Architecture (FFCA): each feature owns its own `domain` / `data` /
(optionally) `presentation` packages, with dependencies enforced by the package graph,
not just convention.

```text
steady/
├── app/                # The Flutter app — iOS + macOS targets
├── features/
│   ├── metrics/          # Weekly view + metrics history
│   ├── checkin/           # End-of-day logged/partial/skipped status
│   ├── coach/              # iPhone only: weekly session + chat (hosted Claude)
│   ├── pdf_import/          # Cal AI PDF upload + on-device parsing
│   └── notes/                  # Planned (RAG) — journal notes for the coach to draw on
├── packages/
│   └── shared/
│       ├── ui_kit/        # Design tokens, brand-agnostic widgets
│       └── failures/       # Shared typed Failure classes
├── packages_native/
│   ├── rag_kit/            # Thin Flutter plugin — MethodChannel bridge only
│   └── RAGKitCore/          # Standalone Swift Package (embeddings, retrieval) backing rag_kit
└── docs/
    └── steady_product_overview.md
```

See [`CLAUDE.md`](CLAUDE.md) §2–§3 for the full layout and the FFCA dependency rules
(e.g. a feature's `presentation` package may depend on another feature's `domain`, never
its `data` or `presentation`).

## Docs

- [`docs/steady_product_overview.md`](docs/steady_product_overview.md) — product goals,
  platform/stack rationale, architecture diagram, data model, resolved design decisions,
  and the design token handoff.
- [`CLAUDE.md`](CLAUDE.md) — architecture reference: monorepo conventions, state
  management (Riverpod), routing, PDF parsing, persistence/sync, and why the coach runs on
  the iPhone.
- [`docs/cal_ai_parser_tradeoffs.md`](docs/cal_ai_parser_tradeoffs.md) — Cal AI PDF
  parsing algorithm tradeoffs.
- [`docs/BUILD_CHECKLIST.md`](docs/BUILD_CHECKLIST.md) — build checklist.

## Getting started

This is a Flutter monorepo using plain path dependencies between packages (no `melos`
yet — see [`CLAUDE.md`](CLAUDE.md) §2 for why). From `app/`:

```sh
flutter pub get
flutter run
```

The coach needs a network connection and the proxy's address at build time (`--dart-define=COACH_PROXY_URL=...`); without it the coach says it's off and the rest of the app runs normally. Release builds take it from `scripts/coach-proxy-url` (`docs/ios_release.md`); debug builds and the Simulator's App Attest bypass are in [`CLAUDE.md`](CLAUDE.md) §11. iOS's minimum OS version is not yet finalized (see
[`docs/steady_product_overview.md`](docs/steady_product_overview.md) §2).
