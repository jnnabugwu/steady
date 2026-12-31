# Steady — Product Overview

*An iPhone app for tracking food, steps, and consistency — with a coach you can turn on. (The
macOS target is parked, 2026-10-27: see `docs/technical_decisions.md`.)
Built for personal use first, then opened to a small group of friends via TestFlight (US,
Apple-only), each with their own private copy of their data.*

## 1. Product Goals

**Primary goal:** get better at tracking — both logging *something* every day and logging
*completely* on the days you do log — without guilt/shame mechanics.

**Core features:**

- **Log food in Steady** (planned for 1.2.0): the + beside the tab bar opens describe a meal,
  snap a photo, or add by hand. Estimates come with the subscription; adding by hand is free.
  What's saved goes to Apple Health, never a target or a "remaining" number
  (`docs/technical_decisions.md`, "Steady is the food log, and photo estimates ship in 1.2.0").

- Import weekly Cal AI PDF exports and parse them into structured daily food data.
- View calories, steps, and calories burned in an **adjustable 7-day window** (defaults to
  Friday→Thursday, but the start date can be dragged anywhere — always locked to a 7-day span).
- A **metrics history page** with separate cards per metric (calories eaten, calories burned,
  steps), each with its own mini chart, matching the same 7-day window.
- A daily **end-of-day check-in** (went well / partly / not today, or whether the week's
  promise was kept) — the real signal for how the week is going, since it's self-reported rather than inferred.
- **Craving support on iPhone**: a one-tap "Having a craving?" flow (strength, what's behind
  it, an optional guided minute of imagery, "Still want it?") with equally neutral endings, no
  scores or streaks, and "eating something is a good call" when you're hungry. Stored only on
  the iPhone, never in iCloud (see `technical_decisions.md`).
- A **coach** (not "therapist") for a weekly 5-minute check-in session and chat (iPhone),
  focused on tracking consistency and behavior — not calorie prescriptions. It's powered by
  Claude (Anthropic) through Steady's own small proxy, and it's **off until the person turns
  it on** on a consent screen that says what it sends (§7).
- **Share cards**: share an image of your week (check-in statuses by default; calories and
  steps only if you choose) to Messages, Instagram, or anywhere the share sheet reaches.
  Friends never see each other's data inside the app (see `technical_decisions.md`).

**Explicitly parked (not being built right now):**

- The calorie-in vs. weight-trend "confidence" / adaptive-TDEE engine. Prototyped and proven
  workable in principle (see §4), but shelved because current food-logging isn't consistent
  enough to trust the inputs. Revisit once daily tracking is more reliable.

**Explicit non-goals / design constraints:**

- No streaks, red X's, or shame-coded visuals for missed days.
- The coach never originates specific calorie targets or diet prescriptions — it reflects on
  the user's own logged data and asks questions, it doesn't hand down numbers. The one number
  Steady gives is the calorie calculator's range (#532), only to someone who opens it, and it's
  never saved or compared with anything (`docs/technical_decisions.md`).
- "Coach," not "therapist" — avoids clinical framing/claims.

## 2. Platform & Stack

| Layer | Choice | Why |
| --- | --- | --- |
| Client | Flutter — **iOS + macOS** | Shared Dart codebase across both; each platform has its own thin native glue layer (HealthKit and App Attest on iOS only) |
| Coach model | **Claude Opus 5.5** via the Anthropic API, reached only through Steady's proxy on Vercel (`jnnabugwu/steady-backend`), with **App Attest** on every request — **iPhone only** | The coach runs where its context lives: Health data and craving check-ins are iPhone-only (App Store 5.1.3). The proxy holds the API key and the system prompt, keeps no message content, and caps cost per device. Nothing is sent until the person agrees on the consent screen (App Store 5.1.2); Anthropic deletes API data within 30 days and doesn't train on it. Works on an iPhone with a connection that App Attest can verify (no Apple Intelligence needed). The Mac has no coach. See `CLAUDE.md` §7, §11. |
| Sync | **CloudKit** (via SwiftData's CloudKit integration) | Single-user, Apple-only devices — CloudKit handles cross-device sync **and auth** (Apple ID) with no custom sync protocol, backend, or separate login system needed |
| PDF parsing | **`pdfrx_engine`** (pure Dart), on-device | No backend at all — validated against real Cal AI exports (see `CLAUDE.md` §6 for the parsing algorithm and validation results) |
| Local storage | **SwiftData** (CloudKit-backed) | Daily metrics and check-ins — same store syncs automatically across iPhone and Mac. Coach transcripts, the coach consent answer and cravings stay device-only on the iPhone (`CLAUDE.md` §7, §11) |
| Step/energy data | **HealthKit** via a `steady/healthkit` platform channel, **iOS only** | Read live on the iPhone and never stored in iCloud (App Store 5.1.3(ii); see `docs/technical_decisions.md`). The Mac has no Health data: `HKHealthStore.isHealthDataAvailable()` is `false` on macOS (checked on 26.6.2) |
| Food data source | **Steady's own food log** (from 1.2.0: describe a meal, snap a photo, or add by hand, with protein, carbs and fat; written to Apple Health), plus Cal AI's PDF export and anything other apps write to Apple Health | Steady is the food log as of the 2026-12-07 decision (`docs/technical_decisions.md`, "Steady is the food log, and photo estimates ship in 1.2.0"). Estimates are paid; adding by hand is free. Cal AI import stays for people who use it. |

**Platform requirement note:** the coach needs the person's consent, a network connection
and an iPhone that App Attest can verify (and a build with the proxy's URL). Those are
runtime checks, not the app's floor: without any of them the rest of the app works and the
coach says why it's unavailable (see `CLAUDE.md` §11). iOS's actual floor is whatever SwiftData/CloudKit and HealthKit need; the exact iOS
minimum is an open decision, not yet resolved. The Mac app has no coach and no Health data
(HealthKit isn't available on the Mac).

## 3. High-Level Architecture

```text
┌────────────────────────────────┐      ┌────────────────────────────────┐
│       Flutter App (iOS)        │      │      Flutter App (macOS)       │
│                                │      │                                │
│  Weekly/Metrics views          │      │  Weekly/Metrics views          │
│  Daily check-in                │      │  Daily check-in                │
│  Cravings (device-only)        │      │  PDF import (pdfrx_engine)     │
│  Coach: weekly session + chat  │      │  (no coach, no Health data)    │
│    transcripts device-only     │      │                                │
│  PDF import (pdfrx_engine)     │      │                                │
│                                │      │                                │
│  ┌──────────────┐ ┌──────────┐ │      │                                │
│  │  HealthKit   │ │Foundation│ │      │                                │
│  │ (read live,  │ │  Models  │ │      │                                │
│  │ never synced)│ │(platform │ │      │                                │
│  └──────────────┘ │ channel) │ │      │                                │
│                   └──────────┘ │      │                                │
│  ┌──────────────────────────┐  │      │  ┌──────────────────────────┐  │
│  │ SwiftData (daily metrics,│  │      │  │ SwiftData (daily metrics,│  │
│  │ check-ins)               │  │      │  │ check-ins)               │  │
│  └────────────┬─────────────┘  │      │  └────────────┬─────────────┘  │
└───────────────┼────────────────┘      └───────────────┼────────────────┘
                └──────────────────┬────────────────────┘
                                   │  automatic sync, no custom code
                         ┌─────────▼─────────┐
                         │     CloudKit      │
                         │ (per-user private │
                         │  container, scoped│
                         │  by Apple ID; this│
                         │  is also the whole│
                         │  auth story)      │
                         └───────────────────┘

  No backend. Health values, cravings and coach transcripts are never stored in Steady's
  CloudKit container (App Store 5.1.3). They stay on the iPhone, though like any app data
  they're part of the phone's own iCloud Backup if that's on. Today only daily metrics and
  check-ins sync; whether journal notes (§8, planned) sync is still open.
```

## 4. Data Model (current)

```text
daily_metrics(
  date,
  calories_eaten,           -- parsed from Cal AI PDF
  calories_burned_active,   -- not written from HealthKit (5.1.3); Health is read live on iPhone
  calories_burned_basal,    -- not written from HealthKit (5.1.3)
  steps,                     -- not written from HealthKit (5.1.3)
  logging_status             -- 'logged' | 'partial' | 'skipped' (self-reported, end-of-day)
)
```

Weight-trend fields (EWMA trend weight, weekly confidence, adaptive TDEE) were prototyped
against real exported data but are **not** part of the active build — parked per §1.

## 5. What's Already Built (prototype code)

- `parse_calai.py` — parses Cal AI PDF exports into structured daily food data (foods,
  macros, per-day totals). Tested against a real 209-day export; 993 food entries parsed
  correctly, including multi-line wrapped food names.
- `bucket_into_weeks()` — groups daily totals into adjustable-anchor weeks (any weekday
  start, not just Friday).
- Weight-trend + adaptive-TDEE engine (EWMA smoothing, weekly confidence scoring,
  under-logging detection) — working prototype, **parked** (§1).

## 6. Resolved Design Decisions

**Coach availability — iPhone only (2026-10-24; replaces "macOS only").**
The coach's 5-minute weekly session and chat run on the iPhone (its replies now come from
hosted Claude, §7; decided 2026-10-30). Its context lives there: steps and burned energy come from HealthKit, which works only on the
iPhone and can't sync through iCloud (App Store 5.1.3), and craving check-ins are
device-only. A Mac coach would have seen only calories eaten and check-ins, which leaves
the Friday session's step thread (below) with nothing to discuss. Transcripts stay on the
iPhone too, since they quote that data. The session is a deliberate 5 minutes (decided 2026-10-25), sized for the phone. Full consequences are in `CLAUDE.md` §11; decision record:
`docs/technical_decisions.md`, "The coach runs on the iPhone".

**End-of-day check-in UX — in the app, or answered on an opt-in reminder.**
An always-visible home-screen card is the zero-friction path for whenever the user is already
in the app. On the iPhone, someone who wants it can turn on an evening reminder (Settings →
Check-in reminder, off until they do): the notification *is* the check-in, answered on the
lock screen with Went well, Partly or Not today, and it skips days already checked in. It
isn't a nudge to go and log: food logging happens in Cal AI, which has its own reminders. The
coach's nudge card stays the in-app prompt, and the coach stays something the user goes to,
never something that chases them. Decision records: `docs/technical_decisions.md`, "A
check-in reminder you answer from the lock screen", which supersedes "No end-of-day
reminder".

**Friday coach session structure — separate talks.**
Logging-consistency and step-goal-consistency get their own distinct conversational threads
within the session, rather than being blended into one vague "how'd the week go" recap. Steps
stay in-scope for the coach to actively discuss, not just a passive chart metric.

**Weight-trend trusted number — Friday's smoothed trend value, not the raw reading.**
Daily weigh-ins are for accountability and now also have real function: they're the inputs
that build the EWMA trend line. The *trusted* number for the weekly math is the trend value
as of Friday, not that morning's raw scale reading — this avoids a single noisy day (water,
sodium, sleep) corrupting the week's confidence math, while still giving Friday a designated
"official" checkpoint. This also resolves the gap-artifact problem found in testing (see the
Dec 19 spike, §5) without needing separate completeness-gating logic, since the trend is
always built from whatever daily readings exist rather than depending on one raw sample.

## 7. The Coach

**In the app it's Charles, "your AI coach" (#433, 1.4.0)**, opened from the + sheet's Talk to
Charles. Every coach screen says he's an AI, not a person.

A short conversation about your own tracking, on the iPhone. Its replies come from Claude, an
AI model made by Anthropic, through Steady's own small proxy. It's a coach, not a therapist:
it reflects on what you logged and asks questions, and never hands down numbers.

**Off until you turn it on (#153, App Store 5.1.2).** Before the first request, from every
way in (Talk to Charles's "Turn on your AI coach", the nudge's "Talk now", a session opened from a
link, the Settings switch), a consent screen, "Talk with Charles, your AI coach", says what's sent to
Anthropic (this week's check-ins; steps, energy burned and calories eaten; craving
check-ins; what you type), that it's used only for the replies, that Anthropic deletes it
within 30 days and doesn't train on it, that Steady's server doesn't keep it and
conversations are saved only on the iPhone, and that it isn't medical advice. "Allow and
continue" or "Not now"; nothing is sent before Allow. Settings → Charles has a switch: off
stops every request at once, a reply in flight included, and keeps the history. The answer
is stored on the iPhone only, as the version of the consent text agreed to, so a material
change to what's sent (journal notes, #85; another provider) asks again.

**What it does:**

- **Weekly check-in, about 5 minutes.** A look back at the Friday→Thursday week that just
  ended. It starts only when at least 4 of the 7 days have a check-in status (skipped
  counts), so there's enough to talk about; otherwise it says so and suggests a chat. The
  topics come one at a time, in order, and you move on with "Next":
  1. **Logging**: it opens by asking how the week felt.
  2. **Steps**: a separate thread, not folded into a general recap (§6).
  3. **Cravings**, only if there were any: when they came and what was behind them, as an
     observation and one question. No grading and no comparison with other weeks.
  4. **One small thing to try next week**, chosen by you and phrased as something to do
     ("If it's 4pm and I'm tired, then I'll have the snack I brought").

  It ends with a short, neutral summary, saved with the session.
- **Chat, any time.** A short conversation with the last seven days in view. You can stop a
  reply partway; "End" writes a summary.
- **A nudge on Today.** Friday to Sunday, when last week qualifies and no weekly check-in has
  started yet: "Talk now" or "Not tonight" (hides it for the day). With the coach off it looks
  the same, and "Talk now" shows the consent screen first ("Not now" returns to Today). It's a card in the app,
  never a notification, so the coach stays something you go to.
- **History.** Talk to Charles lists past sessions, newest first; tap one to read it.

**What it sees:** a compact line per day for the last seven days: check-in status, calories
eaten, steps and active/resting energy (read live from Apple Health), and how many craving
check-ins there were and at what time of day (plus what was behind them, in the weekly
check-in). Never raw food logs, weight or full history: it's what leaves the phone, so it
stays compact (at most 1,200 characters).

**What it won't do:**

- Give a calorie target, weight goal, deficit, diet or meal plan, even when asked, and not
  from craving data either (the NEDA "Tessa" failure, `docs/research/craving_support.md`).
- Mention numbers that aren't in your data.
- Use streaks, scores, grades, praise or shame. A missed or partial day is information.
  Coach screens use teal and neutrals only, no red, yellow or green.
- Act as medical advice. If you mention disordered eating, feeling out of control with
  food, or a crisis, it doesn't coach through it; it points to the ANAD helpline
  (1-888-375-7767) or 988, call or text.

**Where its data lives:** transcripts and summaries stay on the iPhone, never in Steady's
CloudKit store, because they quote Health values and cravings (App Store 5.1.3). Like other
app data they're in the phone's own iCloud Backup if that's on. Settings → Charles → "Delete
conversations" removes them. The JSON export includes each session's date, type and summary,
not the conversation.

**When it can't run:** turned off (no consent), the proxy switched off, an iPhone that can't
be verified with App Attest, no connection, or the day's limit reached. Talk to Charles says
plainly which, and the rest of the app works as usual. Past conversations stay readable.
The Mac has no coach.

**Status (2026-11-03):** the hosted model's app side (#151, #152) and consent (#153) are
built. Open: the proxy's deployment, App Attest on a physical iPhone and the App ID
capability (#148), the App Privacy answers in App Store Connect, and the guardrail
evaluations (#154).

## 8. Planned: Bringing in Journal Notes & Book-Derived Methods (RAG)

**Goal:** let the coach draw on the user's own journal notes and distilled methods from
outside sources (e.g. techniques from a book) during sessions — not just app-generated data.

**Two paths considered:**

- **Native (Path A)** — Foundation Models' new Spotlight-powered RAG tool (announced WWDC26,
  ships with iOS/macOS 27 "Golden Gate", in public beta as of Aug 2026, GA expected ~Sept
  2026). "RAG in two lines of Swift" per Apple — no manual embeddings/vector store needed,
  content is indexed via Core Spotlight and the framework retrieves it automatically via
  tool-calling. Blocked on 27 shipping; floor would move past the current iOS 18+/macOS 26+
  baseline.
- **Manual (Path B) — chosen for now.** Works today on the already-committed platform floor,
  no beta-OS dependency. Chunk source text → on-device embeddings via `NLEmbedding`
  (Apple's `NaturalLanguage` framework, local, no network) → store chunks + embeddings in
  SwiftData (syncs via CloudKit like everything else) → cosine-similarity top-k retrieval at
  session time → add matches to the coach's context (sent for the reply, so it needs a
  consent version bump, #153).
  Migrating to Path A later is a retrieval-mechanism swap, not a rearchitecture.

**Content handling:**

- Personal journal notes: user's own writing, imported directly.
- Book-derived content (e.g. techniques from a book): don't bulk-store verbatim book text.
  Distill techniques into short, actionable notes in the user's own words instead — better
  for retrieval quality, avoids unnecessary verbatim copyrighted storage, and is something
  the coach itself can help with (read a chapter, talk it through, turn it into structured
  notes together).

**Code organization (planned, not yet built) — monorepo, kept separate from the Flutter app:**

```text
tracker-monorepo/
├── app/                    # Flutter app (iOS + macOS)
├── packages/
│   └── rag_kit/             # thin local Flutter plugin (MethodChannel bridge only)
├── native/
│   └── RAGKitCore/          # standalone Swift Package — embeddings, chunk store,
│                             # cosine-similarity retrieval. Zero Flutter dependency,
│                             # unit-testable on its own via `swift test`.
└── docs/
```

No backend — PDF import (`pdf_import_data`, using `pdfrx_engine`) is on-device, same as
everything else. See `CLAUDE.md` §6 for that decision and its validation.

`RAGKitCore` holds all the actual logic (`Embedder`, `ChunkStore`, `Retriever`); `rag_kit`'s
iOS/macOS plugin targets both depend on it as a local SPM package and stay intentionally
thin — just translating MethodChannel calls into `RAGKitCore` calls. This keeps the
retrieval logic reusable and testable independent of Flutter.

**Status:** designed, not yet built.

## 10. Design Tokens (Pass 02, "Native Glass")

Implemented in `packages/shared/ui_kit` (`SteadyColors`, `SteadyType`, `SteadyRadii`,
`steadyTheme`, `SteadyCard`). Decision record: `docs/technical_decisions.md`, "Pass 02: Native
Glass".

**Sources.** Pass 01: `Personal_health_coaching_app-handoff.zip` → `Health Coach App.dc.html`
(palette and layout of four screens: Weekly view, Metrics history, Home/end-of-day check-in,
Coach session chat). Pass 02: the design canvas artboards "A · Native Glass" and "A2 · Native
Glass, stacked week" (390×844 phone). Both are HTML **prototypes**, not production code: when
building the Flutter screens, recreate the visual output faithfully; don't port the HTML
structure.

Pass 02 keeps Pass 01's palette (backgrounds, teal, metric colours, status ladder) and changes
shape, type and surfaces: translucent glass cards, rounder corners, pill buttons, a floating
tab bar, and a heavier screen title. The one palette change is `text.muted`, raised for
contrast.

### Backgrounds

| Token | Value | Use |
| --- | --- | --- |
| `bg.base` | `#060807` | Outer canvas background |
| `bg.screen` | `#0A0C0C` | In-device screen background |
| `bg.card` | `#141817` | Opaque fill for popovers/dialogs. Pass 02 cards use `glass.fill` |
| `bg.chip` | `#121615` | Small chip/legend fill |
| `bg.input` | `#171C1B` | Chat bubble (coach) / message input fill |
| `bg.inputAlt` | `#191E1D` | Opaque secondary button / unselected option fill |
| `border.subtle` | `rgba(255,255,255,0.06)` | Hairline border |
| `border.subtleStrong` | `rgba(255,255,255,0.08)` | Button/input border |

### Glass surfaces (new in Pass 02)

| Token | Value | Use |
| --- | --- | --- |
| `glass.fill` | `rgba(255,255,255,0.045)` | Card and metric-tile fill (≈ `#151717` over `bg.screen`) |
| `glass.border` | `rgba(255,255,255,0.08)` | Card and tile border, 1px |
| `glass.highlight` | `rgba(255,255,255,0.06)` | 1px inner top highlight on cards (`inset 0 1px 0`) |
| `glass.controlFill` | `rgba(255,255,255,0.06)` | Round icon button, secondary pill button |
| `glass.controlBorder` | `rgba(255,255,255,0.10)` | Control border |
| `floating.fill` | `rgba(28,34,33,0.72)` | A box floating over a screen (an announcement), over a 28px backdrop blur |
| `coach.fill` | `accent.teal.tint(0.10)` | Coach card fill (teal tint instead of white glass) |
| `coach.border` | `accent.teal.tint(0.28)` | Coach card border |

Cards also carry a 24px backdrop blur in the artboards; floating boxes add a
`0 12px 32px rgba(0,0,0,0.45)` drop shadow.

### Text

| Token | Value | Contrast on `bg.screen` / glass card | Use |
| --- | --- | --- | --- |
| `text.primary` | `#E9EDEC` | 16.6 / 15.3 | Headlines, primary values |
| `text.secondary` | `#A9B2B0` | 9.0 / 8.3 | Body/secondary values |
| `text.tertiary` | `#8A9391` | 6.2 / 5.7 | Descriptions, coach message text |
| `text.muted` | `#7E8886` (Pass 01: `#6A7472`) | 5.4 / 4.9 | Labels, uppercase eyebrows |
| `text.disabled` | `#4E5756` | 2.6 / 2.4 | Unlogged/placeholder values (decorative, below AA) |

Pass 01's `#6A7472` was 4.07:1 on `bg.screen` and 3.73:1 on a glass card, failing WCAG AA
(4.5:1) for the 11–13px labels it's used for.

### Accent — primary (coach & key actions)

| Token | Value |
| --- | --- |
| `accent.teal` | `#6DA8A0` |
| `accent.teal.hover` | `#8FC4BC` (also the date line, today's label, the selected tab) |
| `accent.teal.tint` | `rgba(109,168,160, α)`. Pass 02 alphas: 0.10 coach fill, 0.16 selected option fill, 0.18 selected tab, 0.20 top-of-screen glow, 0.28 coach border, 0.65 selected option border, 0.75 today's dashed ring |

### Accent — metrics

Each: full-saturation for "logged" data, ~35% alpha for dimmed/future days.

| Metric | Full | Dimmed |
| --- | --- | --- |
| Calories eaten | `#C2A57B` (tan/gold) | `rgba(194,165,123,0.35)` |
| Calories burned | `#A98FA8` (mauve) | `rgba(169,143,168,0.35)` |
| Steps | `#7F9AC2` (blue) | `rgba(127,154,194,0.35)` |

### Accent — macros eaten

Protein, carbs and fat beside calories eaten's tan (#232; `SteadyColors.protein`, `carbs`,
`fat`). Only ever a swatch beside a written-out label ("Protein 26 g"), so colour is never the
only cue. Eaten, never "left": no targets, no rings, no red or green.

| Macro | Value |
| --- | --- |
| Protein | `#D18F7E` (clay) |
| Carbs | `#A9B59A` (sage) |
| Fat | `#E3CB8C` (butter) |

### Logging status ladder

Single-hue, no red/yellow/green (deliberate, per §1 non-goals).

| Status | Value |
| --- | --- |
| Logged (full) | `#6DA8A0` |
| Partial | `#3E605C` |
| Skipped | `#212827` |

### Boulders

A day in a cairn is a grey boulder (#491). Its size says how it went: Partly is smaller, "Not today"
smaller and darker. The ladder above is for small dots.

| Boulder | Dark | Light |
| --- | --- | --- |
| A day | `#8B9494` | `#8B9494` |
| Tonight, answered | `#A7B3B0` | `#8FA09C` |
| Not today | `#555E5D` | `#B3BCB9` |

### Typography

Font: Apple's system font, SF Pro (native iOS/macOS feel), named explicitly in `ui_kit`: SF Pro Display (`CupertinoSystemDisplay`) for the 34px screen title, SF Pro Text (`CupertinoSystemText`) for everything else, falling back to `-apple-system, 'SF Pro Text', system-ui`. Not shadcn's default Geist.

| Style (`SteadyType`) | Size / weight / tracking | Notes |
| --- | --- | --- |
| Screen title (`headline`) | 34px / 700 / -0.8px, line height 1.05 | Pass 01: 30 / 600 / -0.5 |
| Card title (`cardTitle`) | 20px / 600 / -0.3px | Pass 01: 21 / 600 |
| Metric value (`metricValue`) | 21px / 600 / -0.4px, tabular figures | New |
| Body (`body`) | 15px, line height 1.5 | Pass 01: 1.55 |
| Eyebrow (`eyebrow`; `label` is the Pass 01 alias) | 11px / 600 / 0.12em, uppercase, `text.muted` | Pass 01: 12 / 500 / ~0.12em |

Uppercase is applied to the string at the call site; Flutter's `TextStyle` has no
text-transform.

### Shape

Every corner is 4, 8, 16 or 32 (#490).

| Token (`SteadyRadii`) | Radius | Use |
| --- | --- | --- |
| `xs`, `sm`, `md`, `lg` | 4, 8, 16, 32 | The scale. The names below point at it |
| `card` | 32px | Glass cards and dialogs |
| `tile` | 16px | Metric tiles and other boxes inside a card |
| `option` | 16px | Check-in option buttons |
| `textArea` | 16px | Text fields with several lines |
| `pill` | 32px | Buttons and chips (a full pill up to 64px tall) |
| `chatBubble` | `16px 16px 16px 8px` incoming, mirrored outgoing | |
| `indicator` | 4px | Legend swatches |

A corner inside another corner is a step smaller. Circles, and shapes drawn by hand (stones,
Charles), aren't on the scale. `app/test/corner_scale_test.dart` fails on a corner written as a
number in a screen. How shadcn's own corners fit is in `docs/technical_decisions.md`, "Corners
are 4, 8, 16 or 32".

**Status:** Pass 02 tokens implemented in `ui_kit`. The screens are rebuilt to the Pass 02
layouts in follow-up tickets.

## 11. Open Design Decisions (not yet resolved)

None currently.

**Resolved:** the W/M/6M period toggle on the Metrics history screen (added in Pass 01) is a
kept scope addition, not scoped back to 7-day-only.
