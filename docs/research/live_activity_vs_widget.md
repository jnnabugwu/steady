# Spike: a server-driven Live Activity, and Live Activity vs Lock Screen widget (#234)

Written 2026-12-21. A desk spike: nothing here was run on a phone or against APNs. Claims
marked **(unverified)** need a device check before anyone relies on them.

**Question.** Could Steady's server drive a Live Activity for today's food, so it keeps
updating with the app closed and beats the weaknesses that moved #234 out of 1.2.0? And is a
Live Activity or the Lock Screen widget (PR #380) the better product?

## Short answer

1. **A server doesn't fix the problem, because the server doesn't have the data.** Today's
   food lives in Apple Health, and other apps (Cal AI) write it there. Only the phone can read
   it. A push can carry new numbers only if the phone already sent them up, and a phone that's
   awake enough to read Health can update the activity itself. The server adds a hop, a token
   registry and a privacy reversal for nothing.
2. **What does fix "the app must be open" is HealthKit background delivery**, no server: iOS
   wakes Steady when a dietary sample is written, Steady reads Health and updates the activity
   (or reloads the widget) on the phone. Worth a device spike for either choice.
3. **The 8-hour limit isn't fixed by anything.** A Live Activity ends after 8 hours active
   (then lingers up to 4 on the Lock Screen), whoever updates it. That's the real argument for
   the widget.
4. **Recommendation: keep the widget (PR #380), add HealthKit background delivery to it, and
   skip the Live Activity.** Revisit a Live Activity only for something with a start and an end
   (a fast, a workout in progress), which food isn't.

## Part 1: what a server-driven Live Activity would take

APNs can start, update and end an activity ([Apple: starting and updating Live Activities with
push notifications](https://developer.apple.com/documentation/activitykit/starting-and-updating-live-activities-with-activitykit-push-notifications.md)):
the app asks for a per-activity push token (or a push-to-start token, iOS 17.2+), sends it to
the server, and the server posts a `liveactivity` push to APNs with the new content state.

What Steady would have to build and own:

| Piece | Consequence for Steady |
| --- | --- |
| A token registry (device → push token) in steady-backend | The proxy stops being "no database of people's data" (CLAUDE.md §12). Tokens are identifiers; with a user's totals next to them, the App Privacy label changes (Health & Fitness, likely linked to a device). |
| The totals, on the server | **Health values leave the phone** to feed the push. Today only the coach and food estimates send anything, with consent, and nothing is stored. Storing the day's numbers needs its own consent copy, retention rule and PRIVACY.md section. |
| An APNs auth key and sender (Vercel Function) | New secret, new failure mode (token expired, `410`), per-push cost in function time. |
| Anything to *trigger* a push | There is nothing server-side that changes. Food saved in Steady: the phone could upload, but it's awake, so it could update locally. Food from another app: the server can't see it. A schedule (morning start, midnight end) is the only server-owned event, and the phone can do that locally too. |
| Update budgets | Pushes are throttled; high-priority pushes have a budget and iOS can drop them, and push-to-start has a start budget (developers report "push-to-start budget exceeded", forum reports, **unverified** as numbers: [forum thread](https://developer.apple.com/forums/thread/794840)). |

**Where a server would genuinely help:** push-to-start (start the activity at a set time with
the app closed) and ending it on time. Neither needs food data, and neither needs a server: a
local notification can't start an activity, but the phone starting it on first launch of the
day, or a background wake, can.

**Verdict: don't build it.** It costs the project's privacy position (Health values on a
server, tokens stored) and buys nothing the phone can't do, because the phone is the only
source of the data.

## Part 2: the no-server fix, HealthKit background delivery (spike this)

`HKHealthStore.enableBackgroundDelivery(for:frequency:)` plus an `HKObserverQuery` wakes the app
when new dietary energy, protein, carbs or fat samples land, including from another app. In
the wake Steady reads the day's totals and either calls `Activity.update` or writes the
widget's file and `reloadTimelines`.

Known limits, from Apple forum threads, none verified by us:

- Delivery can stop after a stretch of inactivity (an Apple engineer says 1–2 weeks without the
  app being opened) ([thread](https://developer.apple.com/forums/thread/803365)).
- A force-quit app may not be woken until the person opens it again (same thread).
- `immediate` frequency is honoured for some types and throttled for others.
- **Health data is protected while the phone is locked** and can't be read then **(unverified;
  this decides whether it works overnight)**. If so, a wake while locked can't read the numbers,
  and the widget would catch up at the next unlock.
- Widget reloads are budgeted over 24 hours, and reloads from the background are sometimes
  ignored or delayed ([Apple: keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date.md),
  forum reports). Reloads while the app is in the foreground are free.
- Needs the HealthKit background-delivery entitlement and a short work window; reading three or
  four sums fits.

**Spike plan (half a day, a physical iPhone):** register an observer for dietary energy, log
"woken at / read ok / read failed" to a file, and then (1) write a sample from the Health app
with the phone unlocked, (2) with it locked, (3) after force-quitting Steady, (4) overnight.
That answers whether either design can be live without the app open.

## Part 3: Live Activity vs Lock Screen widget

| | Live Activity (Dynamic Island + Lock Screen card) | Lock Screen / Home widget (PR #380) |
| --- | --- | --- |
| Lifetime | Starts and ends. **Max 8 h active, then up to 4 h on the Lock Screen**; gone and stale by evening for a daily total. Apple's guidance is "a task with a start and an end". | Permanent once added; no cap. Shows the right day: snapshot from another day isn't shown, redraws at midnight. |
| Fit for "today's food" | Poor: a day has no end, and breakfast-to-dinner exceeds 8 h. Needs a restart (app must be in the foreground to *start* one, iOS 17.2+ push-to-start aside). | Good: it's a standing glance at a daily total. |
| Visibility | Dynamic Island (iPhone 14 Pro and later only) plus Lock Screen. Eye-catching, can be dismissed by the person. | Lock Screen (iOS 16+), Home Screen, StandBy. Every supported iPhone. Something the person adds on purpose (the opt-in). |
| Update with the app closed | Push (needs the server above) or a background wake. | Background wake + `reloadTimelines`, budgeted over 24 h; can lag. Also works with no wake: it just shows the last saved numbers. |
| Freshness feel | Instant when it works; stale-looking when the 8 h ends. | Can lag minutes or hours; never "disappears". |
| Data on the phone | Content state held by iOS, **no copy kept by Steady**. | One day's totals in an app-group file (written only while the widget is installed). The main cost of the widget. |
| Server | Optional push path, but only for the phone's own numbers: no benefit (Part 1). | None. |
| Privacy on a locked phone | Lock Screen card shows numbers unless the person hides notification content **(unverified)**. | `privacySensitive` redacts when locked and the setting says hide **(unverified)**. |
| Interaction | Buttons via App Intents (iOS 17+). Can show "Log food". | Tap opens Steady; an interactive widget (iOS 17) could host a button. |
| Dev cost | Extension, `NSSupportsLiveActivities`, start/update/end lifecycle, "when to restart" product rules, push infra if server-driven. | Extension, app group, one timeline. Less logic. |
| Failure modes | The activity ends and nothing tells the person why; a stale total reads as today's. | Empty state is honest ("Nothing logged yet today"). |
| Fit with Steady's tone | A banner that follows you around reads as pressure. | Quiet, opt-in, no targets. |

**Where a Live Activity would win:** a bounded event: a workout in progress, an intermittent fast
(a timer), a "logging" window. Steady has none of these today.

## Recommendation

1. Ship the widget (PR #380), after the on-device check in its description.
2. Run the Part 2 spike. If background delivery reads Health reliably, add the observer to the
   widget so it follows food from other apps too. If a locked phone can't read Health, say so
   plainly in the copy ("updates when you open Steady").
3. Don't build a push server for this. If a server is ever wanted (reminders that depend on
   server data, say), it's a separate decision with its own privacy review.
4. Close the Dynamic Island idea in #234, or keep it for a future bounded activity.

## Sources

- [Apple: Starting and updating Live Activities with ActivityKit push notifications](https://developer.apple.com/documentation/activitykit/starting-and-updating-live-activities-with-activitykit-push-notifications.md)
- [Apple: Displaying live data with Live Activities](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities.md) (the 8-hour limit)
- [Apple: Keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date.md) (refresh budget)
- [Forum: HealthKit updates when the app is force-quit](https://developer.apple.com/forums/thread/803365)
- [Forum: Starting a Live Activity at a future time](https://developer.apple.com/forums/thread/794840)
