# UX practices

How Steady's screens behave, beyond the design tokens (`docs/steady_product_overview.md` §10)
and the widgets in `packages/shared/ui_kit`. Each rule names the decision record it comes
from in `docs/technical_decisions.md`. New screens follow these from the start; existing
screens move over when they're next touched, or in a sweep.

---

## Loading: a progress bar and a skeleton

Decided 2026-12-07 ("Loading shows a progress bar and a skeleton"); Jordan confirmed the
timing, bar-only and easing rules below the same day. **Status: built.** The building
blocks are in `ui_kit` (#227), and the 19 spinners have moved over (#228; list below).

### The rule

Every wait the person can see shows a progress bar; when content is coming, it also shows a
skeleton (an action with nothing new to show gets the bar alone, below):

1. **A progress bar**: `SteadyProgressBar`, a 3 px teal (`SteadyColors.accentTeal`) bar
   across the top of the area that's loading: the card for a card, the screen for a screen.
2. **A skeleton**: `SteadySkeleton`, placeholder blocks in the shape of the content that's
   coming (the same rows, tiles and line lengths), so nothing jumps when it arrives.

### Progress: real, or none

- **Determinate when the steps are real.** A food estimate has stages: sending, estimating,
  ready. A PDF import has pages. The bar moves to a fixed mark as each real stage ends.
- **Inside a long stage** (waiting on the model), the bar eases toward the next mark and
  stops short of it until that stage really ends. It never reaches the end early.
- **Indeterminate when there are no steps** (a single read from disk or HealthKit). Never a
  made-up percentage.
- **A label says what's happening** when the wait is likely to pass a second or two:
  "Estimating your meal…", "Reading page 3 of 8…". Calm copy, no "almost there!".

### Skeletons

- **Shape:** blocks in `SteadyColors.glassFill` on glass cards, the content's own radii,
  text lines at the widths real text tends to have (not all full width).
- **Motion:** a slow shimmer (about 1.5 s a sweep). With Reduce Motion on
  (`MediaQuery.disableAnimationsOf`), the blocks are static; the bar stays.
- **Only where content is coming.** An action with nothing new to show (saving a check-in,
  Restore purchases) shows the bar on its card and disables the button, keeping its size; no
  skeleton.

### Timing

- **Nothing for the first 300 ms.** Most reads finish sooner; showing a skeleton for 80 ms is
  a flicker. If the content arrives first, it just appears.
- **Once shown, at least 500 ms**, then the content replaces it in place.

### Refreshing what's already on screen

- **Keep the content; show only the bar.** When a provider reloads with a value already on
  screen (Riverpod's `AsyncValue` with `hasValue` and `isLoading`, e.g. Today after a resume
  or a day change), the cards stay and the bar runs above them. No skeleton flash.

### When it fails

- **The skeleton is replaced by the error copy** for that card or screen (the operation-
  neutral "Something went wrong: …" of CLAUDE.md §4, or the feature's typed-failure copy).
- **Never a skeleton forever.** Every load already ends in data or a typed `Failure`
  (CLAUDE.md §4: a `Failure` isn't retried), so a skeleton always resolves.

### Accessibility

- **The skeleton is hidden from VoiceOver** (`ExcludeSemantics`); the bar carries the
  semantics: a "Loading <what>" label, and its value for a determinate bar.
- **Contrast:** skeleton blocks are decoration, so they're exempt, but the label text meets
  WCAG AA like any other text.

### Building blocks (`ui_kit`)

- **`SteadyProgressBar`**: wraps shadcn_flutter's `LinearProgressIndicator`
  (`value: null` for indeterminate), with Steady's colour, height and semantics.
- **`SteadySkeleton`**: Steady's own; shadcn_flutter 0.0.55 has no skeleton widget. A box,
  a line and a circle, plus a `SteadySkeleton.card` that lays them out like a `GlassCard`.
- **`SteadyLoading`**: puts the two together with the 300 ms / 500 ms timing, so a screen
  writes `SteadyLoading(skeleton: …)` once instead of re-implementing the timers. It takes
  `loading` and the content as `child` (`null` while there's none yet): loading with no
  child shows the skeleton, loading with a child keeps it under the bar (a refresh, or an
  action with nothing new to show), and no `skeleton` means the bar alone. `barOffset`
  lifts the bar into the padding above the area, for content inside a card
  (`SteadyLoading.barOffsetInPadding(topPadding)` centres it there).
- **`SteadyShimmer`**: one sweep shared by every skeleton block under it, so blocks side by
  side shimmer as one band. `SteadyLoading` puts one around its skeleton; a block with none
  above it brings its own.
- **`SteadyStagedProgress`** and **`SteadyStagedProgressBar`**: the marks each real stage
  ends at (the last is 1). Inside a stage the bar eases from the last mark toward the next,
  covering at most 90% of the gap, and jumps to the mark only when the stage ends.
  `SteadyLoading` takes them as `stages` and `stage`.
- **Tests:** a widget test per screen that its loading state shows both, and a golden for
  each skeleton next to its loaded screen's golden.

### Where the spinners were

Moved over in #228 (from a search for `CircularProgressIndicator`, 2026-12-07; none is left in
app or feature code):

- **app:** `sample_data_card.dart`, `developer_card.dart`, `apple_health_card.dart`
- **checkin:** `cairn_week_card.dart`, `share_week_dialog.dart`, `check_in_card.dart`
- **coach:** `coach_session_module.dart`, `coach_transcript_module.dart`,
  `coach_home_module.dart`, `coach_settings_card.dart`
- **cravings:** `craving_settings_card.dart`
- **data_export:** `data_export_module.dart`
- **metrics:** `metrics_history_module.dart`, `today_metrics.dart`
- **onboarding:** `about_me_module.dart`, `onboarding_module.dart`
- **pdf_import:** `pdf_import_module.dart`
- **subscription:** `subscription_settings_card.dart`, `paywall_module.dart`

How each one moved:

- **A skeleton where content is coming:** the check-in card's first read (its title and
  tiles), the week card (the cairn's stones and legend), Today's rows, the history, the
  share card's preview, a past coach conversation, Talk to Charles's chat card and past
  sessions, a coach session getting ready, About me, onboarding's first read, the paywall's
  plans, and the subscription card's status line.
- **The bar alone, on the card, where there's nothing new to show:** saving a check-in,
  deleting coach or craving history, removing sample days, exporting, Restore purchases, a
  purchase, the developer card's schema push, the Apple Health card's read, and the coach's
  summary being written. Their buttons stay at their size, disabled.
- **The PDF import is determinate by pages:** `PdfImportRepository.parse` reports
  `(pagesRead, pageCount)`, and the bar moves by real pages under "Reading page 3 of 8…".
  Before the PDF is open it's indeterminate.

The coach's streamed reply is the one place a skeleton doesn't fit: text arrives as it's
written. It keeps its typing indicator and gets the bar, across the top of the conversation,
while waiting for the first words.

**Charles can wait with you (#519).** `ThinkingCharles` goes beside a wait's bar, never instead of
it: a meal being estimated on Today has him. `ThinkingCharlesFace` is his face beside the typing
dots. Both show nothing new for the first 300 ms, are still with Reduce Motion on, and are skipped by
VoiceOver, since the bar has the label. When the wait is over he's calm, however it ended.

---

## Work that takes a while runs in the background

Decided 2026-12-07 ("Steady is the food log, and photo estimates ship in 1.2.0", item 11).
The first case is a food estimate; anything later that takes several seconds and doesn't need
the person while it runs follows the same pattern.

- **Hand control back at once.** Send the person back to where they were and leave a row in
  place for the work, with the progress bar and a skeleton of what it will become. They can
  use the rest of the app meanwhile.
- **Say when it's done, where they are.** In the app: a banner at the top with the one action
  that's next (Review). Out of the app: a local notification saying the same. No sound, no
  "time sensitive", one notification per result, never a nudge.
- **Nothing important happens without them.** A result that still needs the person's
  confirmation (an estimate before Apple Health) waits in the row as "ready to check"; it
  isn't counted anywhere until they confirm it.
- **Survive leaving the app.** Run it under a background task; if iOS stops it, resume on the
  next launch. Never lose what they gave you (the photo, the text) until the work is done.
- **Copy stays calm.** "Your lunch estimate is ready", not "Done! 🎉". No numbers judged, no
  urgency.
