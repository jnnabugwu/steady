# Feedback: product strategy and the core loop (2026-12-14)

> Status: notes from one conversation, an input to product decisions, not a decision record.
> A call between Steady's founder and a friend who builds products, about what Steady should build next.
> Names are left out on purpose (the repo is public), the founder's included. Parts of the call that weren't about
> Steady are left out too.

---

## Where Steady stood

- **Usage:** The founder opens Steady every day, 2–3 times a day. About one other person had opened
  it in the last few days.
- **What the founder checks:** calories burned and steps. Steady shows steps faster than Apple
  Fitness does.
- **What the founder doesn't use:** the coach. "It's a cool feature, but I don't use it. It's not
  good enough."
- **What Steady is for, in the founder's words:** consistency. Logging food rain or shine, then
  looking at the Friday week and knowing what happened. Not telling people what to eat: you
  weigh in, see the trend, and adjust yourself.
- **What's missing for the founder:** "How many times did I work out this week? Did I play tennis
  3 times?" Steps answer movement, not workouts.

## What was said

### 1. Know the core loop, and find where it leaks

- A core loop is the cycle that brings people back on its own. Instagram's: open the app, see
  interesting content, post your own, leave, come back to see the engagement, repeat. Stories,
  comments and DMs are sub-loops of it.
- Steady's loop isn't defined yet. Define it, then check each stage for where people drop off:
  - **Not getting to the first log:** onboarding, a simpler first step, maybe a big "log food"
    button on the home screen.
  - **Logging once or twice and not coming back:** what brings them back? A daily push,
    sharing, motivational nudges.
- Social and multiplayer features strengthen a loop, but only once there are people to share
  with (below).

### 2. Single-player value first

- With almost no users, anything that needs other users (sending someone a stone, teams,
  comparing each other's weeks) has nobody to work with. Grand Theft Auto had single-player for
  years before multiplayer; Apple Watch's activity sharing came after it had users.
- Make Steady great for one person, and the founder is that person: the super user. Ask "what would
  be useful for me?" rather than "what would be cool for groups of people?"
- Pull the thread on why the founder checks steps in Steady instead of Apple Fitness: speed, the
  unified view, or because it's their own app?

### 3. Answer "How am I doing this week?"

- The question underneath it all: am I on track this week, for calories in and calories burned?
- **Data slicing is a differentiator.** Cal AI can't show the last 7 days, a Sunday-to-Saturday
  week, or an average per day. Easy slicing, daily averages and charts make Steady an analytics
  tool for people who want to dig into their data. Budgeting apps did well on exactly this: one
  clear view of money spread across many accounts.

### 4. A daily notification loop

- **Morning** (around 7–8 AM, or 6 AM for early workouts): the day at a glance and where the
  week stands. At the start of the week, a stay-on-track message.
- **Midweek:** a nudge that knows what happened so far this week, e.g. "great job tracking;
  try walking 30 minutes longer". Be careful with wording so it doesn't push people into a
  restrict-and-binge cycle; lean on movement and consistency.
- **Evening:** a recap, in a notification or on Today: what you ate, what you did, how the week
  is going. "Way to stay steady."

### 5. Workouts: pull them in, don't build a workout app

- Connect Apple Watch first (Garmin, Fitbit later), read the workouts, and show them together
  with food and burn. No workout builder, and no asking people to log something twice.
- The founder's version: say which workouts you plan each week and how often (tennis 3 times,
  squats, deadlifts or upper body, plyometrics). The week shows which you did and on which days,
  and Steady asks "did you do X today?" or reminds you that one is still left this week.
  Workout types would come from Apple's own list, picked rather than typed.
- **It doesn't need AI.** Stored preferences plus the day and time pick the reminder. For more
  flexibility, a small, cheap, fast decision model could choose which of a fixed set of
  notifications to send and return it as JSON.

### 6. Don't put the good features behind the paywall

- The founder's first thought was to make workout tracking paid. The advice: consumer apps need many
  people to try the whole thing, so gate on **usage**, not on **features**. Spotify, ChatGPT and
  Claude are all usable for free until you want more. Gating whole features only works for
  products where each customer is worth thousands a month.
- The founder agreed: workout tracking and its reminders could be free, to get people in and sharing.

### 7. Later: sharing, an agent over your data, an MCP

- **Instagram Story sharing:** a Strava-style overlay on a photo you pick (a selfie, a
  workout), a one-tap share to your story, and a "View on Steady" link back to the app or the
  App Store. A good idea, but not next: it needs something worth sharing first.
- **Ask your data for a chart:** an agent with access to the person's Steady data that builds a
  chart on request, exportable as an image.
- **An MCP for Steady:** so Claude or ChatGPT can read your Steady data. People stay in their AI
  tool, and Steady becomes the system of record they keep coming back to.

## How this fits existing decisions

- **Multiplayer is already deferred** for the same reason, in
  [`live_sharing_research.md`](../live_sharing_research.md) and the
  [2026-11-25 call](feedback_2026-11-25_designer_call.md). This call adds the user-count
  argument; the storage and accounts constraints (CLAUDE.md §1, §7) still apply.
- **Sharing exists as share cards** (`technical_decisions.md`, "Sharing is share cards, not live
  data"): the Story card from Today's week card. A photo overlay would be a new kind of card, not
  live data.
- **Push reminders exist for check-ins only:** the evening check-in reminder (#211). A morning
  and evening loop would extend that, still as local notifications.
- **Targets are a line Steady doesn't cross.** The coach never originates calorie targets
  (CLAUDE.md §11, "Guardrails"), and the product rules out streaks and scores. A midweek nudge
  like "make sure you hit 2,000 calories" would break that. A target the person sets themselves,
  or one about workouts and movement, is a different question and would need its own decision.
- **Workouts would be a new HealthKit read.** Steady reads Health values live and keeps them out
  of its synced CloudKit store (CLAUDE.md §1, §7); Apple Health keeps and syncs its own copy. A
  workout week would work on the same terms as steps.
- **The paid line today:** the coach, the weekly check-in and food estimates are paid; everything
  else on the phone is free (`technical_decisions.md`, "The coach is paid; everything on the phone
  is free"). Gating on usage already shows up as the daily estimate limits.
- **An agent or an MCP over the data** would send Health values somewhere new: the coach's consent
  and App Privacy answers cover only the coach and food estimates (CLAUDE.md §7, §11). Either one
  needs a privacy decision first.
- **The coach going unused** by its main user is worth weighing against its cost and its place
  as the paid feature.

## Open questions

1. What is Steady's core loop, in one sentence, and where does it leak today?
2. Why does the founder check steps in Steady instead of Apple Fitness?
3. What's next, of: the notification loop, workouts from Apple Watch, slicing and charts, Story
   sharing, an MCP, an agent over the data? The advice was to finish whole experiences first,
   with sharing and multiplayer after.
4. Is the coach not good enough, or not useful?
