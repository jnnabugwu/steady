# Technical Decisions

Record of design forks resolved while planning the domain/data layer (SwiftData/CloudKit-shaped,
Dart-only pass). Each entry: decision, why it came up, rationale, and the alternative considered.
Written the same way CLAUDE.md §12 explains its own departures from its source templates — so the
"why" survives even after the code it describes has been refactored past recognition.

---

## Workout plans: bring your own, and log it (2027-01-02)

**Status: decided for 1.4.2, not built.** Tracking issue: #556. Amends "A workout week" (2026-12-14,
below), points 2 and 6.

**Why it came up.** The workout week knows how many times someone plans to work out, not what's in each
workout. This brings in a plan they already have, opens today's workout in one tap, and logs weight and
reps, so nobody has to look for a screenshot of their plan at the gym (#562).

**Decision:**

1. **Only plans people already have.** Steady never writes one. Changing one for them isn't in 1.4.2 either.
2. **Ways in:** a photo or screenshot, a PDF, pasted text or voice, or typing it in. Sets aren't logged by
   voice.
3. **Reading a plan is part of the subscription.** Typing one in, editing, following and logging are free.
   This changes point 6 of "A workout week" ("Free"): reading calls a model, and the rest still doesn't.
4. **A consent before the first one:** what's sent, and that Steady isn't a trainer or a doctor. It's a
   separate answer from the coach's and food estimates'. The words are `PlanReadingConsent`
   (`workouts_domain`), with the same facts as `docs/PRIVACY.md`, "Reading a workout plan".
5. **A plan holds workouts.** Each has a type and what it trains: upper body, lower body, single leg, full
   body, or the person's own. This changes point 2 of "A workout week", where a plan was only "how many
   times".
6. **Finishing a workout from the plan offers today's stone,** and never places it by itself.
7. **This time and last time are both shown,** with no celebration.
8. **A trainer can send a plan.** The client chooses whether the trainer sees what they lift. This comes in
   1.5 with trainer groups (#566, steady-backend#61), not in 1.4.2.

**Not in 1.4.2:** Steady writing or changing a plan, rest timers, logging by voice, the Lock Screen, and
logged sets in Settings → Export.

**Consequences:**

- **What leaves the phone:** the plan's words, with the iPhone's language and region, through Steady's proxy
  (which keeps none of them) to Anthropic. Photos, PDFs, recordings and logged weights stay on the iPhone.
- **The words go as written,** so a name or an injury in a plan goes too. The consent says so, and
  never promises that a name isn't sent.
- **App Privacy:** no new answer (`docs/testflight.md` §6, checked 2027-01-02).
- **Storage:** device-only, in `workouts.json`, under the same rules as the rest of the workout week (#558).
  Nothing is written to Apple Health.

**Still open:**

- **Whether pictures can be read well enough on the iPhone (#560).** The consent says photos are turned into
  words there and aren't sent. If tables can't be read well enough and the picture is sent instead, the
  consent's words and `docs/PRIVACY.md` change before anything ships.
- **Where someone turns plan reading off again.** The coach and food estimates each have a switch in
  Settings; no issue plans one for this.
- **The daily limit.** steady-backend#60 proposes starting at 10 plans a day.
- **The "isn't a trainer or a doctor" words** haven't had a legal review.

---

## A calorie calculator, and never a target (2026-12-31)

**Decided:** the Week tab has a calculator that shows roughly how many calories a day keep
someone around their weight (#532). It's a deliberate exception to "no calorie targets".

**Why it came up:** some people want that number and go looking for it somewhere else, usually in an app
that then counts every day against it. Steady can give the number and stop there.

- **A range, never a target.** The Mifflin-St Jeor equation times how active a usual week is, 10% either
  side, to the nearest 50. The equation gets resting calories within 10% for about 8 in 10 adults
  (Frankenfield 2013), so one exact number would promise too much. The screen says where it comes from and
  links the studies (App Review 1.4.1).
- **It goes nowhere.** What's entered and the range live on the screen and go when it closes: not saved,
  synced, sent, exported or in a usage event. Those count opens, which way in, and that it
  answered, the same whether or not it gave a range, so they can't hint at why someone got none. The coach never gets it, and
  it never shows beside what someone ate.
- **Only if you look for it.** A button in the Week tab's header and a row under Weight. Never on Today, in onboarding, a notification or the coach.
- **A caution first,** and the helpline with every answer.
- **Some answers get no number:** under 18; pregnant or breastfeeding, which the equation doesn't cover; and
  a BMI under 18.5, where a number for staying there would be bad advice. They're told who to ask instead.

**Alternative considered:** a weight loss range too, at 1 to 2 lb a week. Left out: "eat this to lose" is a
target however it's worded, and it's the number most likely to hurt someone. It needs its own decision, if
people ask for it.

---

## Asking for a review, after three stones (2026-12-27)

**Decided:** Steady asks for an App Store review right after the third stone lands, once more 27 stones
later, then never again.

- **Three stones, ever.** Someone has come back on three days by then. A missed day or a new week doesn't
  start the count again, and "Not today" counts, since it's a stone too.
- **Never after "Not today".** Asking a favor after a hard day isn't Steady. The next better day asks.
- **Apple's prompt only.** App Review (5.6.1) allows no prompt of our own, so Charles doesn't ask "Do you
  like Steady?" first, and nobody is sorted by their answer. Apple shows it at most three times a year and
  never says whether it did.
- **Nothing underneath it.** An announcement, a new sticker or another screen means it waits for the next
  check-in on Today. An answer from the lock screen doesn't ask.
- **Not on a test build.** Apple shows nothing in TestFlight, so asking would only use up the ask.
- **Settings → Rate Steady** opens the App Store's review page. It isn't Apple's prompt, because a button
  that may do nothing looks broken.

People who already have three stones are asked after their next good check-in once they update.

---

## A notification center, for what happened (2026-12-26)

**Decision:** Today has a bell beside the gear, and waves moved into it (#480). It replaces the wave line
that sat above the week card.

- **What happened, never what to do.** Waves, changes to their groups, an estimate that's ready, the recap,
  past announcements. A prompt to check in or work out would make the bell a nag.
- **Everyone on the iPhone has it, all the time,** in a group or not. In no group it says what a group is
  good for and leads to Groups.
- **The mark is a stone, not a badge.** No number and no red: nothing to clear, and Apple asks apps not to
  copy its badge.
- **No history is kept.** Each item comes from what its feature already knows. Only which ones were seen is
  written down, on the iPhone, with random IDs and days.
- **A wave stays through the next day** here, so one from the evening isn't gone by morning. The group
  itself still shows it on one day.

**Considered:** the bell on every tab (Today is where people land), and showing it only once there's
something in it (it couldn't invite anyone, and it would move the header around).

---

## Last week's picture is the recap's (2026-12-25)

**Decision:** "Share last week" on Today and on the weekly recap (#458) open the same Story screen and
make the same picture, with the recap's numbers. It amends "A Story share card, with the week's weight
change" for last week only; this week's card is unchanged.

- **The tiles are the week's averages, with no bars.** They used to show Thursday's numbers, the last day
  of that card, which say little about a week.
- **Weight is the change between the recap's two weigh-ins**, still a percentage and never a weight. It
  says "Friday to Friday" when both are Fridays', and "since Dec 19" otherwise. It used to stop at
  Thursday, so it could disagree with the recap.
- **One rule, not two buttons' worth:** the dialog treats any day before this week as last week, and reads
  the recap's own functions. So Today's button makes the same picture from Sunday on, when the recap is
  gone.
- **Usage events:** `story_shared` says `week` (`this` or `last`), and the tap says which button it was.

**Considered:** averages on this week's card too. Not now: its tiles are today's numbers with the days
behind them, and Jordan asked for the change on last week's.

---

## The coach is Charles, opened from the + sheet (2026-12-24)

**Decision:** The coach is presented as Charles (#433): "Talk to Charles", from the + sheet's
square, with no tab of its own. Same coach, model, price and limits. The consent screen and the
paywall say "Charles, your AI coach", so it's clear what people agree to and pay for.

**Details worth keeping:**

- **`/coach` is nested under Today, over the tab bar**, like `/craving`. The + sheet pushes it, so
  back returns to the tab it was opened from; a link or a fallback has Today beneath it.
- **The + sheet opens the screen, not the paywall.** The screen's own cards ask for the
  subscription, then consent, so someone whose subscription ended can still read past
  conversations.
- **He's an AI, in every state.** One note says so with the "not medical advice" and doctor lines,
  whether he's ready, locked, off or unavailable. A line under the message box repeats it.
- **He introduces himself when he can't chat yet**, instead of asking what's on your mind.
- **The consent version stays 1.** What's sent, to whom and why didn't change. `voice: "charles"`
  is a fixed word that says which instructions to use; it says nothing about the person.
- **The proxy goes first.** The released proxy's body schema is strict and rejects `voice`, so
  steady-backend#34 has to be live before any build that sends it.
- **Usage events:** `tabCoach` is gone, and the paywall's and consent's way in from this screen is
  `coachScreen` (it was `coachTab`). `coach` stays the screen's name, so its views carry on.

**Alternative considered:** keep the tab and only rename it. Rejected: Groups (#431) takes the
third place.

---

## Cravings: a choice of two breathing exercises (2026-12-24)

**Decision:** The craving flow's 75-second guided imagery minute becomes a choice of two
breathing exercises with Charles (#434): **In and out** (in 4 s, out 6 s, six breaths, 1:00) and
**Box breathing** (in, hold, out, hold, 4 s each, six boxes, 1:36, shown as "1½ min"). Not now,
Skip and Done early stay, and "Still want it?" follows as before. The rest of "Craving support:
iPhone, guided, device-only" is unchanged.

**The evidence, plainly:** picturing something else is what has the best evidence for easing a
craving in the moment (`docs/research/craving_support.md` §2: moderate, from lab studies). That
research doesn't cover paced breathing for food cravings. So both exercises keep one line of
imagery, "Picture a calm place while you breathe." Nobody has tested the mix, and **the app makes
no claim that it works**: no "this helps", in the flow or in the App Store text.

**Details worth keeping:**

- Both end on a whole breath, so the length comes from the steps. A round 1:30 would cut the last
  box off.
- In and out comes first and has no holds: "If holding your breath feels uncomfortable, pick In
  and out."
- `tookMinute` covers either exercise. **Which one isn't stored** or sent: nothing needs it.
  Storing it would mean changing PRIVACY.md first.
- Leaving the app pauses the exercise, and coming back carries on from there.
- A light haptic marks each step, for eyes closed. There's no switch of its own: iOS's System
  Haptics setting turns it off.
- With Reduce Motion the circle keeps one size and the box lights a side at a time.

---

## Groups: a few friends, a small server, no sign-up (2026-12-23)

**Status: built for 1.4.0, not released.** Tracking: #416. Mockups:
[FigJam, "Steady: Groups mockups"](https://www.figma.com/board/NnLHMJjgmhHNQluptnCqmg).

**Why it came up.** Keeping each other accountable was the main idea on the 2026-11-25 call
(`docs/research/feedback_2026-11-25_designer_call.md`). Jordan wants it for a few friends keeping
each other going, not communities of strangers, and is willing to run a backend for it.

**Decision:**

1. **Small, private groups.** Up to 8 people, joined with an invite code or link, and up to 3 groups
   per person. Nothing is public or searchable. Someone has one name and one set of stones, the same
   in every group they're in.
2. **Friends see stones and nothing else about your days.** For each day: fully, partial, or no
   stone. **A skipped day is never sent**, so it looks the same as a day with no answer. Calories,
   food, steps, weight, workouts, cravings, coach chats and the promise's text never go to a group.
3. **No scores.** No ranking, streaks, totals per person or "missed". The one way to respond is a
   wave: one per person per day, however many groups two people share. No chat, photos or comments.
   (From 2026-12-26 a wave can carry one line or sticker from a fixed list: "Groups: a line or a
   sticker with a wave".)
4. **An identity, but no sign-up.** The first time someone creates or joins a group they choose a
   name, and the server makes a random member ID and a 256-bit secret. The secret is kept in the
   Keychain, synced through iCloud Keychain when the person has it on, and sent with each group
   request; the server keeps only its hash. There's no email, password or recovery: someone who
   loses the secret joins again as a new member.
5. **App Attest guards the way in, and isn't the identity.** It's checked when a member is
   created. Its key can't be the identity because it doesn't survive a reinstall. **The key ID is
   never stored or logged with a member**: the coach uses the same key, and linking them would
   tie coach use to a named person.
6. **The server lives in `steady-backend`, with Postgres.** It reuses the App Attest code. Groups
   get their own database and credentials; Redis keeps challenges and rate limits. The coach and
   food endpoints never read the groups database and stay stateless.
7. **SwiftData stays the source of truth.** The app sends the current Friday to Thursday week as a
   whole after a check-in, at launch and on resume, and the server replaces that week. Sending it
   twice is harmless, so there's no offline queue. Friends' weeks load when the screen opens.
   Nothing from a group is written back to the shared store.
8. **Its own consent, before anything is sent**, versioned like the coach's and separate from it.
9. **Data has an end.** Friends see someone's stones from the Friday of the week they joined
   (changed 2026-12-26, #477; first planned from the day itself). Stones and
   waves are deleted after 8 weeks, and a member with no requests for 6 months is deleted.
   Leaving hides your stones from that group at once; leaving your last group deletes them.
   "Delete my group data" in Settings removes the member and everything they sent.
10. **Someone runs each group**, at first its creator. Only they can remove people, rename the group,
    and make or turn off an invite code; anyone can pass on a code they were sent. Removing someone
    also turns off the invite code. If they leave, whoever they picked takes over, or else the
    longest-standing member, and the app tells them: "You run this group now." When the last person leaves, the group is deleted.
    The app never says "admin", only who runs the group. Anyone can report a name or a member (next section).
11. **Free.** Friends bring friends, and it calls no model.
12. **Groups have their own tab** (changed 2026-12-24, #431; first planned for the Week tab). It takes the
    Coach tab's place, since the coach is now Talk to Charles in the + sheet: with up to 3 groups each,
    switching between them needs the room. The Week tab has nothing about groups. Today gets one small
    line, only when someone has waved ("Maya waved at you"), and a tap opens that group on the tab.
13. **The promise is never shared.** The group's screen has one general line instead: "A stone means
    they showed up for what they're working on."
14. **Wave notifications are in v1, and on by default.** iOS still has to allow them: if it hasn't been
    asked, Steady says why on its own screen after the first group, then iOS asks. If notifications
    are already allowed, there's no question. The groups consent screen says they're on, and a switch
    in Settings turns them off. At most one a day. They're quiet outside 9 AM to 9 PM local time. The notification names who
    waved and says nothing about anyone's week.
15. **Invite links are in v1.** A link opens Join with the code filled in; joining still takes a tap,
    and consent. The code sits after the `#` in the link, so the website's server never receives it.
    Without Steady installed, the link opens a page with the code to keep and an App Store link. A
    fresh install can't receive the code by itself, so the person types it.

**Consequences:**

- **This changes "no user accounts on any server"** (CLAUDE.md §1, §12). Steady still has no
  sign-up, but for people who join a group its server holds a name, who they're grouped with and
  their recent check-ins. Everyone else's data stays where it is today.
- **We hold people's data for the first time.** That brings backups, deletion, outages and breach
  response. Deleted rows can remain in database backups for the backup window, which
  `PRIVACY.md` has to state.
- **`PRIVACY.md` and the App Privacy answers change before release.** Expect data linked to the
  person through the member ID, for App Functionality. The exact categories are settled in the
  checkpoint issue, not here.
- **Names are user-generated content** (App Store 1.2), so v1 needs a filter on names, reporting,
  removal and a way to contact us.
- **The weekly promise (#398) means a stone isn't always about logging food.** With a promise, it
  means "kept my promise". Group copy says only "stones", so it's right either way, and the
  promise's text stays private because it can be health information.
- **Two devices can disagree.** If one hasn't synced a check-in yet, the week it sends can briefly
  replace a newer one. The next send corrects it. Accepted.
- **First push notifications from a server.** Every notification before it is local. This needs an Apple
  push key on the server, and a push token and time zone stored with the member. The waver's name
  passes through Apple. `PRIVACY.md` and the App Privacy answers cover all of it.
- **Links need setup outside the app's code.** The App ID has Associated Domains, and jnnabugwu.dev
  serves an `apple-app-site-association` file for `/steady/join` (live since 2026-12-23). The
  app has the entitlement and opens Join (#413). The page is a separate deploy of the website, needed
  before 1.4.0 is released: without it, a friend who doesn't have Steady gets a 404.
- **iPhone only.** Nothing for the Mac. Unlike CloudKit sharing, it wouldn't rule out Android.

**Alternatives considered:**

- **CloudKit sharing (`CKShare`).** No server to run and no new identity, and it would suit a
  handful of friends. But SwiftData can't sync the shared database, so it needs a second,
  hand-written sync layer. A group would live in its creator's iCloud, people with write access
  could change each other's records, and we couldn't act on a report.
  Research: `docs/live_sharing_research.md`.
- **Sign in with Apple.** Gives recovery on a new phone, but it's a sign-in screen for a feature
  that doesn't need to know who anyone is. It can be added later if losing groups turns out to be
  a real problem.
- **App Attest on every group request.** Its requests run one at a time per key, so opening a group
  would wait behind a coach reply, and each needs a fresh challenge first.
- **Showing skipped days.** More honest to friends, but it puts a "didn't do it" mark in front of
  other people, which the product avoids.
- **Making it part of the subscription.** Every friend would have to pay before a group works.

**The privacy checkpoint is settled:** the next section has the database, reports, bans and App
Privacy answers. Where it says more than this one, it wins.

---

## Groups: inactivity, handover and the rules screen (2026-12-24)

**Status: decided; the app side is built (#412)** (server: jnnabugwu/steady-backend#26, #27). Adds to "Groups: a few
friends, a small server, no sign-up".

**Decision:**

1. **Not opening Steady for a while takes you out of the group.** Whoever runs the group picks 1, 2
   or 3 months; it starts at 2. Activity is any groups request, and the app makes one whenever it's
   opened, so opening Steady is enough. Checking in isn't required, and nobody is told how long
   anyone has been away. It's the same for whoever runs the group.
2. **Being taken out this way isn't being removed by someone.** The invite code stays on and they can
   come back with one. The app says: "You haven't opened Steady in 2 months, so you're no longer in
   this group. You can rejoin with an invite."
3. **Choosing a shorter time can take people out at once**, so the app says how many first, without
   naming them, and asks to confirm.
4. **Whoever runs the group can pick who takes over.** Only they see the choice. It's used when they
   leave, delete their data, are banned or are inactive. With no choice, or if that person has gone,
   the longest-standing member takes over. The new person is told once, and starts with no choice made.
5. **A handover by leaving, deleting, a ban or inactivity turns off the invite code**, so the new
   person decides who joins.
6. **However someone goes, their stones leave that group at once**, and if it was their last group,
   their stones and waves are deleted.
7. **A full group says so:** "This group is full." The code works again if someone goes before it
   expires. Only a working code gets this answer, so it doesn't help anyone guess.
8. **A code for a group you're already in** opens the group.
9. **Every group has a Group rules screen.** Everyone sees the general rules. Whoever runs the group
   also sees a "Running this group" part. Others aren't shown that part, so they aren't told that a
   next person can be picked.

**The rules, as people read them** (the months follow the group's setting):

> **Group rules**
> - Up to 8 people, by invite only.
> - Friends see your stones, from the Friday of the week you joined, and nothing else about your day.
> - A skipped day is never sent.
> - You can wave at each person once a day.
> - If you don't open Steady for 2 months, you leave the group. You can rejoin with an invite.
> - Maya runs this group. If they leave, someone else in the group takes over.
> - You can leave at any time. Your stones leave with you.
> - You can report a name. We look within 2 days.
>
> **Running this group** (only for whoever runs it)
> - Only you can invite people, rename the group or remove someone.
> - An invite lasts 7 days. Making a new one turns off the old one.
> - Removing someone turns off the invite.
> - Choose how long someone can be away: 1, 2 or 3 months. This includes you.
> - Choose who takes over if you go. If you don't, it's whoever has been here longest.

**Consequences:**

- **It fixes the lost phone.** Someone who loses their secret rejoins as a new member, and their old
  one used to hold a place, or run the group, for up to 6 months. Now it goes after 1 to 3.
- **Until then, nobody can invite or remove people** in a group whose runner is gone. Members can still
  report, leave or start another group.
- **The 6-month deletion stays.** It removes the member and their name from the server, in or out of a
  group.

---

## Groups: privacy, reports and bans (2026-12-23)

**Status: built** (jnnabugwu/steady-backend#25). Settles #408.

**Decision:**

1. **Neon hosts the Postgres**, on its pay-as-you-go Launch plan, in `us-east-1`, next to the
   Vercel functions (`iad1`). **There's one database, for Production.** Preview never gets its
   connection string, so Groups stays off there and in debug builds, and the first check on a real
   phone is a TestFlight build. If Preview needs one later, it's a separate Neon project, not a
   branch: a branch copies its parent's data, which would put real names in previews.
2. **Backups go back 7 days.** Launch keeps 1 day unless it's changed, so set the history window to 7.
   The privacy policy says deleted data can remain for up to 7 days.
3. **People report a member's name or a group's name**, the only things anyone writes. They pick a
   reason: offensive name, pretending to be someone, bothering me, something else. No free text, so a
   report can't collect private details. The confirmation says "Sent. We'll look within 2 days." The
   reported person isn't told.
4. **A report stores** the reason, the time, who sent it, who or what it's about, and the name as it
   was, since a name can change before anyone looks. It's deleted 30 days after it's handled.
   If the reported member or group is deleted, so are the reports about it. If the sender deletes
   their data, the report stays without saying who sent it.
5. **Jordan gets an email** with the report's ID and reason, and no name or member ID, so names don't
   sit in an inbox or with an email service. The details are read in Neon. A failed email never fails
   the report.
6. **Three actions, one command each**, run by Jordan and not exposed as an endpoint: **dismiss**,
   **reset the name** ("Friend" or "Group"), or **ban**. A group can change hands after it's named, so
   the ban command shows who it would ban and asks to confirm.
7. **A ban** deletes the member and everything they sent, passes on or deletes the groups they ran,
   turns off the invites of every group they were in, and keeps **only the SHA-256 of their secret,
   the day and the reason** (one of the fixed ones), for one year. The server answers that secret with its own error, separate from a wrong
   secret. **The app keeps a banned secret in the Keychain** and doesn't offer to create or join a
   group, so a new invite or a reinstall doesn't get around it.
8. **People are reached only inside the app**, because Groups has no contact details. After a reset:
   "Your name was changed after a report. Choose another one." After a ban: "You can't use Groups
   anymore. If you think this is a mistake, email us." with the address in `PRIVACY.md` and a short
   code to quote, taken from the hash, so Jordan can find the ban, see why and lift it. Neither says
   who reported them. The rest of Steady, the coach included, keeps working.
9. **App Privacy:** `docs/testflight.md` §6, "Groups". Several types become "Linked to you".
10. **Privacy text:** `docs/PRIVACY.md`, "Groups" (a draft of its own until #415).
11. **"Delete my group data" works even when Groups is switched off** (`GROUPS_ENABLED`). People can
    always delete their data.

**Consequences:**

- **A ban isn't perfect.** Another phone, an erased phone without iCloud Keychain, or deleting their
  group data before the ban lands gives someone a fresh start. Accepted: groups are private, need an
  invite and hold 8 people, and whoever runs one can remove someone at once.
- **The ban never uses the App Attest key**, for the same reason it's never stored with a member.
- **Jordan is the only person handling reports**, so the 2 days include weekends and trips.
- **The App Store label will make the coach look linked to people**, though it isn't: the label is
  per data type, not per feature.

**Alternatives considered:**

- **Supabase.** Also Postgres, from $25 a month for 7-day backups, with logins and a web API that
  Steady wouldn't use and would have to lock down.
- **Neon's free plan.** Its history goes back only 6 hours.
- **Apple's DeviceCheck for bans.** Marks the phone itself without saying whose it is, so it survives
  an erase. More to build; the next step if bans get evaded.
- **Asking for an email address.** It would let us reach people, and it's the sign-up Groups avoids.

---

## Groups: friends see the whole week you join in (2026-12-26)

**Decision (#477, 1.4.1):** a group sees someone's whole Friday to Thursday week from the moment they
join, including the days before. It used to start on the day they joined.

**Why:** an earlier day without its stone looks the same as a day with no check-in, so in someone's
first week the group saw a different stack from the one on their own Today.

- **No earlier week ever shows.** The server cuts at that week's Friday, since it can hold older stones
  sent for another group.
- **A skipped day still isn't sent.** It's the one way the group's stack differs from their own.
- **The consent is asked again** (version 2), because version 1 said "from the day you join". The app
  sends `wholeWeek: true` with each week, and until the server has had that from someone, it keeps
  showing them from the day they joined. So nobody on 1.4.0 shows more than they agreed to.
- **This iPhone no longer remembers when it first saw each group.** Only the old rule needed it.

**Alternative considered:** the server showing the whole week for everyone at once. Simpler, but it would
go against what people on 1.4.0 agreed to.

---

## Groups: usage events, the export and the release (2026-12-24)

**Status: built (#415).** Adds to the three sections above.

1. **Four usage events, with no name, code or ID:** `group_created`, `group_joined` (whether an invite
   link filled the code in), `group_left` and `wave_sent`. Each is recorded once the server says yes.
   Being taken out of a group, and deleting group data, aren't recorded. They're Product Interaction for
   Analytics, already declared.
2. **The data export leaves Groups out**, group names included. The person's own stones are in it already,
   as check-ins. A group's name and its people are other people's too, and an export is a file that gets
   passed on. The export is also built from what's on the phone, and these are on the server, so it would
   fail or come out partial offline. Someone who wants what the server has about them can email
   (`docs/PRIVACY.md`).
3. **Charles announces it on Today**, once, to people who have never been in a group: whether there's a
   member in the Keychain, so nothing is sent to find out. The promise's announcement no longer says
   groups are coming soon.
4. **App Review gets a code to a standing group** of made-up names (`docs/testflight.md` §5), since a
   reviewer alone would only see their own stones.

---

## Groups: a line or a sticker with a wave (2026-12-26)

**Status: decided. The server (steady-backend#46), sending a line (#470), showing what arrived (#471),
the drawings (#472), picking a sticker (#473), unlocking them (#474) and the cozy pack (#475) are built.** Tracking: #468. [Mockups](https://claude.ai/artifact/VaAHcahM38mJCri5odQtx4).

**Why it came up.** Jordan asked what a chat in Groups would look like. A chat means reading, moderating
and storing what people write to each other, and it turns a calm place into one more inbox. What
friends want to say here is short and kind, so they pick it instead of typing it.

**Decision:**

1. **A wave can carry one line or one sticker from a fixed list, or nothing.** This changes "No chat,
   photos or comments" in "Groups: a few friends, a small server, no sign-up". There's still no free
   text, no photos and no replies in a thread, and still one wave a day to each person.
2. **Only the person waved at sees it.** The rest of the group sees neither the wave nor what came
   with it. The notification shows the line, or "Sent you a sticker".
3. **The server keeps an ID, never text**, with the wave, and deletes them together after 8 weeks.
   An app that doesn't know an ID shows a plain wave.
4. **Stickers are Charles.** Ten Better together ones are there for everyone in a group from the start.
   The others are unlocked.
5. **One sticker every seven stones, however long they take.** Partial days count the same as full ones.
   Gaps never set anything back, and unlocked stickers are kept for good.
6. **Stones count from the day someone first used Groups**, since stickers reward doing this together.
   It also stops a long-time user unlocking everything at once. The server already keeps that day
   (`members.created_on`) and it outlasts leaving a group, so a new iPhone gets the same stickers.
7. **A week with a stone every day doesn't earn double.** The first one brings Full cairn, once, on top
   of the regular sticker. Doubling would make a partial day feel like a loss, which is a streak by
   another name.
8. **Locked stickers are never shown or counted.** No progress bar, no "two more to go", no
   notification.
9. **Everyone in a group is asked to agree again** (`GroupsConsent.currentVersion` 3), because the
   server keeps something new. Version 2 is "the whole week you join in" (#477). If both reach people in the
   same release, they're asked once.

**Consequences:**

- **Until someone agrees again, Groups pauses for them.** No stones are sent, so friends see gaps, and
  wave notifications stop. After agreeing, the next check-in or return to Steady sends the whole
  current week; days from an earlier week that weren't sent stay empty. Someone who never agrees stops
  counting as opening Steady, so after the group's 1 to 3 months they're taken out of it.
- **Someone who agreed before is told what changed** (#470), not that Groups are off: the Groups tab says
  it until they agree (`GroupsConsent.changed`), and Today says it once (`groupsChangedAnnouncement`).
  Agreeing sends their week at once.
- **The new consent has to reach people with the feature**, not in an earlier release: it describes
  something they'd look for and not find.
- **The App Privacy answers don't change** (`docs/testflight.md` §6). The App Review notes in §5 do, when
  this ships: they say what people can send each other.
- **The day before the server's counts too** (#474). Its day is UTC's, so an evening start in the US is
  already the next one there. At most that's one stone early for someone else.
- **A new iPhone gets the stickers without the sheet.** With nothing on this iPhone, two or more regular
  ones at once are what an earlier iPhone had, so they're just there. One is shown.
- **The first pack is the cozy one** (#475): Cozy, Snow day, Blanket day, Tea time and Campfire, after the
  first ten and in the same way, so nobody reaches it before 77 stones. Charles says once on Today, to people
  in a group, that it's there (`cozyPackAnnouncement`). That's the one thing said about stickers before
  they're unlocked, and it gives no progress.
- **The server doesn't check that a sticker was unlocked.** It doesn't know, and nothing is lost if
  someone gets around it.

---

## One promise a week is what the check-in answers (2026-12-23)

**Status: decided, built.** Tracking issue: #398.

- A promise is one line for a Friday to Thursday week. The daily check-in of that week answers it:
  Kept it is `logged`, Partly is `partial`, Not today is `skipped`, so the shared store's schema
  doesn't change. With no promise, it asks "How did today go?"
  (below).
- Device-only (`promises.json`), because a promise can be health information (5.1.3(ii)). Never sent
  to the coach, so the coach consent version is unchanged.
- It lives in the check-in feature rather than a new one: the promise is the check-in's question.
- **A stone is worded by its own week** (#402, #407): a week with a promise reads Kept it / Partly / Not
  today everywhere (Today, the check-in screen, both share cards, the cairn's spoken label); a week
  without one, past weeks included, reads Went well / Partly / Not today. "N of M days kept" and "N of M
  days went well" count the first answer only; with none that went well it says "N days checked in".
- **With no promise, the check-in asks "How did today go?"** (Jordan, 2026-12-23), not how logging went:
  a stone shouldn't mean two unrelated things, and Steady is the food log now, so it can see what was
  logged in it. Someone who skips a week still places a stone. The same three statuses are stored. Check-ins
  answered before this were about logging and are shown in the new words. What the coach is sent is
  unchanged ("logged fully", which the proxy already doesn't take as proof that food was logged).
- **A new week** (#406) shows how many days last week's promise was kept, "Keep the same promise",
  "Make a new one" and "Share last week". A week with no kept days says nothing about it. Only the
  week just before counts: after longer away, the card starts afresh.
- **In the JSON export** (`schemaVersion` 5, `promises`: `weekStart` and `text`). A failed read fails
  the export, like saved foods. The CSV doesn't change.
- **The promise can go on the Story picture** (#405), behind its own switch, **on** each time, like the
  numbers (Jordan, 2026-12-23). It's the person's own words and can be about their health, so the
  preview shows it and the switch sits right under the picture. The check-in screen's share card
  never shows it. `story_shared` gains `promise` (yes/no, never the words).
- **Onboarding ends with it** (#403): screen 9 asks for the promise (Skip leaves Today's card to offer it),
  and screen 10 has the evening reminder **on**, at 8:30 PM, asking iOS only on "Go to Today". Switching
  it off asks nothing. The stone screen 9 places is onboarding's own: no check-in is stored, since no
  day has been answered. Finishing screen 10 marks the promise and reminder announcements as seen, so
  nobody is offered on Today what they just turned down.
- **The coach talks about check-ins, not logging** (#407). It isn't told there's a promise, so the
  proxy's instructions call a day's answer a check-in and never take one as proof that food was logged
  (steady-backend#29; guardrail eval passed, 3 reps). The app's words match: the weekly session's first
  topic, the nudge, the chat hint and onboarding say "check-ins". What's sent is unchanged ("logged
  fully", "logged partly", "skipped logging"), since the instructions name those words.
- **The 4-of-7 rule is unchanged:** it counts days with any answer, whatever the answer was about.
- **Usage events** (#407): `promise_saved` with `how` (`made`, `kept`, `fresh`, `edited`; it replaces
  `same_as_last`, which counted an edit as a new promise), a `shareLastWeek` button, and
  `story_shared`'s `promise`. Never the words.
- **Charles announces it** (Jordan, 2026-12-23): the box on Today says the week's stones stand for the
  promise once there is one (without one, Today asks how the day went), that every answer stacks
  (accountability without the guilt). It has one "Got it" button and
  points at the week card above, which has "Make a promise", so there's one button for it on screen,
  not two.
- Known gap: a promise made mid-week rewords the days already checked in that week, which were
  answered about logging. The day a promise was made isn't stored.

## Dance with Charles: his frames are redrawn before Core Animation sees them (2026-12-19)

**Status: fixed and checked on an iPhone 17 Pro (iOS 27.2.1).**

**What happened.** On the phone, a finished Dance with Charles video had Charles as a solid
black box where the tortoise should be. It was black in the app, in Photos and in every app it was
shared to. The video under him was fine.

**How the video is made.** Dart draws the dance's frames as see-through PNGs
(`renderTortoiseDanceFrames`, `ui_kit`). They go over `steady/dance_video` (`compose`) as bytes.
`DanceVideoChannel.swift` decodes each one with ImageIO, and `DanceVideoComposer.swift` lays them
over the recording with `AVVideoCompositionCoreAnimationTool`: a `CALayer` whose `contents` is
animated through the frames, then exported by `AVAssetExportSession`. Everything is already
native; the channel only carries a path and the PNG bytes.

**Cause.** ImageIO hands back a PNG's `CGImage` decoded lazily, with straight (non-premultiplied)
alpha, since that is how PNG stores it. The export's Core Animation renderer on the iPhone drew
those images as a black box. On a Mac, the same composer code with the same kind of PNG drew them
correctly, which is why a Mac check didn't catch it.

**Fix.** `DanceVideoComposer.renderable` redraws every frame into an 8-bit, premultiplied sRGB
bitmap (`CGContext`, `premultipliedLast`) before it becomes layer contents. That forces the decode
and gives Core Animation the format it renders. On the iPhone, Charles shows with see-through edges
over the video.

**Caveat.** The fix was confirmed on the phone, but the original frames' `alphaInfo` wasn't logged
before it went in. "Lazy, straight alpha" is the cause the fix rules in, not a measured one. If a
black box ever returns, log `alphaInfo` and `bitsPerComponent` of the frames that reach
`compose` first.

**How it was found (for next time).**

1. Run `DanceVideoComposer.swift` on the Mac: it imports only AVFoundation and QuartzCore, so
   `swiftc` it with a small `main.swift` that composes an ffmpeg test clip and one PNG, then
   check a frame with ffmpeg. Keep the main thread free (run `RunLoop.main`, not a semaphore),
   and make sure the test PNG really has opaque pixels: an ffmpeg `drawbox` on an `rgba` canvas
   writes alpha 0.
2. On the phone, `flutter run`'s debugger can stall at "LLDB is taking longer than expected".
   A profile build needs none: `flutter build ios --profile`, then
   `xcrun devicectl device install app --device <id> build/ios/Profile-iphoneos/Runner.app` and
   `xcrun devicectl device process launch --console --device <id> com.jmagic.steady`. Native
   lines written to stderr (`FileHandle.standardError`) show in that console; `NSLog` lines may
   not.

**The sideways video.** The first broken video was also turned 90°. On the check, the recording
came in at 1080×1920 with an identity `preferredTransform`, and the video came out upright. The
pinned `camera_avfoundation` 0.11.0+1 turns frames upright itself (`connection.videoOrientation`)
and writes no transform, so the composer can't tell a sideways recording from an upright one.
If it happens again, the problem is on the capture side (flutter/flutter#196204, iPhone 17 Pro's
front camera), not in the composer.

**Alternatives considered.**

- **Composite with Core Image** (`AVMutableVideoComposition(asset:applyingCIFiltersWithHandler:)`)
  instead of Core Animation. That avoids the CA renderer entirely, but means more code and
  handling rotation by hand. Kept in reserve if the CA path breaks again.
- **Calling Swift straight from Dart** (`ffigen` with `package:objective_c`, or the experimental
  `swiftgen`) instead of a method channel. It wouldn't have fixed this, since the channel wasn't
  the problem. Pigeon is the stable choice if the channel's hand-written maps ever become a
  problem.

## A workout week: a plan, linked to Apple Health, with opt-in reminders (2026-12-14)

**Status: decided, not built.** Mockups only. Background: the 2026-12-14 product strategy call
(`docs/research/feedback_2026-12-14_product_strategy_call.md`).

**Why it came up.** Steps show how much someone moved, not which workouts they did. Jordan's
weekly look back (Friday to Thursday) keeps asking "how many times did I work out this week? Did
I play tennis 3 times?", and nothing in Steady answers it. The call's advice was to pull workouts
in rather than build a workout app, and to keep the feature free.

**Decision:**

1. **Workouts are read from Apple Health, iPhone only.** A new HealthKit read (`HKWorkout`: its
   activity type, start, duration and energy), read live like steps and never written to the
   synced store (CLAUDE.md §1, §7). Steady never writes a workout to Health.
2. **A plan: up to 5 items a week.** Each has a name the person chooses ("Lift"), how many times
   a week (1–7) and, optionally, which days. No durations, calories or other goals: only "how many
   times". The week is Friday to Thursday, like the cairn.
   *(Changed 2027-01-02: a plan can hold workouts with exercises, "Workout plans: bring your own, and log
   it", above.)*
3. **Links come from the person's own workouts.** Steady lists the workout types Apple Health has
   for them (recent history), and they choose which plan item each counts toward, or "not in the
   plan". A type seen for the first time asks once. With no workouts in Health, they pick from
   Apple's full list instead. *(2026-12-30: a plan item called what Health calls a type, like
   "Tennis", is linked to it by itself, and Today asks about a type that counts toward nothing.
   Before, a workout added on the plan screen stayed at "0 of 1" however often it was recorded.)*
4. **A "yes" counts.** For a planned workout Health didn't record (no watch, or it wasn't worn),
   the person can say they did it. That answer is kept in Steady only, on the phone, and shown
   apart from a recorded workout (a dashed stone, not a solid one). It is never written to Apple
   Health, so it never shows up in Apple Fitness.
5. **Two reminders, both opt-in, separate from the check-in reminder.** Off until the person turns
   them on, offered when they first save a plan. Local notifications only, scheduled on the phone,
   like the check-in reminder (#211):
   - **Morning:** what's planned today, or what's left when the week is running out. It says
     what's left, never what someone is "behind" on.
   - **Evening:** "Did you get X in?", with Yes / Not today on the lock screen. Only for an item
     planned for *today* that Health didn't record. Items with no fixed days never trigger it.
   At most one of each a day, and none when there's nothing to say. They're separate notifications
   from the check-in reminder, at a different time, because its three lock-screen actions are
   already used.
6. **Free.** Gate on usage, not on features (the call's advice). Nothing here calls a model.
   *(Changed 2027-01-02: reading a plan you already have calls a model and is paid, above. The rest stays
   free.)*
7. **Where it shows:** a "This week's workouts" card on Today (under the tiles) and a Workouts view
   on the Week tab: plan items by day, plus "Other" for anything recorded that isn't in the plan.
8. **Set up in onboarding, without days.** No new screens. Screen 4 asks for workouts with the
   rest of Apple Health, so a new install sees Health's sheet once. Screen 5's activity chips
   become the plan: rows from the workouts the person has recorded, each with a suggested number of
   times a week (Apple's list when Health has none). It never asks which days; days are set later
   from the plan. Screen 9 offers the two reminders, both off. People who already finished
   onboarding get a short setup from Today: a line saying why, Health's sheet for workouts only,
   then the plan with suggestions and the reminders.

**Consequences:**

- **iOS shows Health's permission sheet again** for workouts, a new read type. It's asked from a
  screen that says why (the first saved plan), never at launch (CLAUDE.md §1).
- **New device-only files:** the plan, the links and the "yes" answers. They read as health data,
  so like cravings they're never in SwiftData/CloudKit (App Store 5.1.3(ii)) and stay in the
  person's own device backup. The Mac (parked) never sees them.
- **No streaks or scores.** "2 of 3" is shown as stones on the days they happened; empty days are
  never red or "missed", and the copy never says behind.
- **What leaves the phone:** nothing new for the feature itself. If the coach's week context later
  includes workouts, that changes what's sent to Anthropic and needs `PRIVACY.md`, the App Privacy
  answers and possibly a consent version bump first. New usage events go in `AnalyticsEvent` and
  `PRIVACY.md`'s list.

**Alternatives considered:**

- **Only Apple Health counts (no "yes").** Simpler, with nothing new stored, but it leaves anyone
  without a watch with an empty card, and misses workouts the watch didn't record (often lifting).
  The evening question would have nothing to do.
- **Writing a "yes" to Apple Health as a workout.** It would show in Apple Fitness, but it would
  need a duration and energy nobody measured, and a new write permission.
- **Mapping Apple's full list of workout types up front.** Dozens of types most people never
  record. Building the links from what they actually record is shorter and matches their data.
- **Merging the evening question into the check-in reminder.** One notification fewer, but its
  three actions are already the check-in's answers.
- **Asking every evening about flexible items** (no fixed days) until the week's count is met.
  That's nagging.
- **Making it paid.** The call's advice: let people use the whole thing, and charge for usage.

### Addendum: logging a workout by hand, on the phone only, no calories (2026-12-19)

**Status: decided, not built** (#339; tracking #344). From tester feedback: people without a
watch, or without a plan, had no way to say a workout happened except the evening question.

1. **"Log a workout" in the + sheet**, with or without a plan. It lists the plan's items, or
   the activities from onboarding / About me, then types Health recorded, then "Something else".
2. **Kept on the phone only**, in `workouts.json` next to the "yes" answers: never written to
   Apple Health, never in SwiftData/CloudKit (5.1.3(ii)). Decision 1 above stands: Steady never
   writes a workout to Health, so it never shows in Apple Fitness or moves rings.
3. **No calories, estimated or typed.** An estimate from type and minutes would be made-up
   health data, and a typed number with nowhere honest to go (not active energy, not Health)
   adds a field without a use. A logged workout counts as one time.
4. **Optional minutes**, with no goal. Several in a day count separately.
5. **Not in the plan → "Other"**, like a recorded workout that isn't in the plan, shown apart
   from recorded ones (a dashed stone, like a "yes").

**Alternatives considered:** writing an `HKWorkout` marked user-entered (shows in Fitness, but
reverses decision 1 and brings back a permission sheet); an optional typed calorie number.

---

## Logging weight writes it to Apple Health (2026-12-08)

**Decision:** Today's weight card gets a "Log weight" button that opens a ruler (`ui_kit`'s
`SteadyRulerPicker`: drag or flick, snapping to 0.1, a selection haptic per tick) and saves
the weight to Apple Health as a body mass sample marked as entered by hand
(`HKMetadataKeyWasUserEntered`). Health is where Steady already reads weight from, so the new
reading flows back like any other. iPhone only. It replaces "Steady never writes anything to
Apple Health".

- **Health, not Steady's store.** Weight is personal health information, so it can't go in the
  iCloud-synced `DailyMetric` store (5.1.3(ii)), and keeping a device-only copy would give
  Steady two sources for one number. Health is the record; Steady writes and reads it there.
- **The unit is the Health app's, with no switch** (Jordan, 2026-12-08). Kilograms or pounds
  in tenths; stones show on the ruler in pounds, since a ruler of stones and pounds can't step
  evenly. Health says its unit only after its permission sheet has been shown, and
  someone with no weight in Health often hasn't seen it, so until then the unit follows the
  phone's region: pounds in the US, Liberia and Myanmar, kilograms elsewhere
  (`weightUnitForRegion`). The ruler starts at the latest reading in the 30 days Steady reads.
- **Never a weight the person didn't pick.** With no reading to start from, the ruler sits at
  135 lb (61.2 kg) as a placeholder, says "Slide the ruler to your weight", and Save stays off until it's
  moved, so a quick tap can't write a made-up weight to Health (and from there to the trend,
  the Story card and other apps). With a reading, Save is on at once: weighing the same as
  last time is a real reading.
- **Every day:** "Log weight" is on Today's weight card, or on a small card of its own when
  there's no reading in the last 30 days, so the first weigh-in can be logged too.
- **Write permission is asked on the first save, never at launch**, and asks to write body
  mass only (`requestWeightWriteAccess`). Connecting Health still asks to read only. Unlike
  reading, HealthKit says when writing was turned off, so the screen says where to turn it
  on (Settings → Health → Data Access & Devices → Steady) and doesn't ask again.
- **No new usage event.** The screen has a name in `screen_viewed` (`logWeight`), like every
  screen, and nothing records the weight or that one was saved, so PRIVACY.md and the App
  Privacy label don't change. Writing to Health isn't collection: the weight stays on the
  iPhone.
- **Neutral, like the weight card:** no praise, no colour for up or down. The tortoise stays
  off this screen (its rule: no weight imagery).

**Considered:** a device-only weight log in Steady (like cravings): a second source of truth
next to Health, and other apps wouldn't see it. Rejected.

---

## A Story share card, with the week's weight change (2026-12-08)

**Decision:** Today's week card gets a Share button that makes a 1080×1920 (Instagram Story)
picture, through the same system share sheet as the check-in screen's week card. It amends
"Sharing is share cards, not live data" below; everything there still stands.

- **What's on it:** the week's check-in stones always. Calories eaten, burned and steps
  (Apple Health), and the weight change are switches, **on by default** (Jordan, 2026-12-08:
  the Story card is made to post), each one off with a tap before sharing. This differs on
  purpose from the check-in screen's week card, whose numbers stay opt-in. `story_shared`
  records what was on the picture: a switch that's on with nothing to show counts as off.
- **Weight is a percentage, never a weight**, from the **real weigh-ins**: the latest reading
  against the latest one on or before 7 days ago (`weeklyWeightChange`,
  `metrics_presentation`). Not the smoothed trend: it moves a tenth of the way a day, so over
  a week it shows about half of a real change, and a post wouldn't match the scale. A day's
  water swing shows; accepted. Jordan's calls (the Story card canvas): shown in a week it went
  up too ("+0.4% this week", option c); under 0.2% either way reads "Holding steady"; no
  reading on or before a week ago turns the switch off with "Needs a weigh-in from about a
  week ago".
- **The label is honest about the span.** "this week" only when the weigh-in compared against
  is 7 to 10 days old; an older one (Health is read 30 days back) names its date instead,
  "−2.1% since Nov 20", so a three-week change is never posted as one week's.
- **The button** is a full-width teal "Share your week" under the cairn (option C on the
  share-button canvas): sharing is the card's main action.
- **Built in the app layer** (`app/lib/story_share.dart`), since it composes three features'
  cards: checkin's `CairnWeekSummary`, metrics' `todayMetricTileRow` and `WeeklyWeightCard`.
  Laid out at an iPhone's width (390) so the cards match Today, rendered at 1080/390.
- **Usage events:** `button_tapped` (`shareStory`), and `story_shared` once the share sheet
  closes: `outcome` (`shared`, `cancelled`, or `unknown` where the platform doesn't say), and
  when shared, `app` as a fixed kind (`instagram`, `messages`, `photos`, `other`; mapped from
  the sheet's activity type by `storyShareApp`, never sent raw), plus which switches were on
  (yes/nos). So "shared to Instagram" is countable, not only "opened the sheet". A cancelled
  sheet keeps the dialog open. App Privacy label unchanged (Product Interaction).

**Considered:** a direct "Share to Instagram Story" button (Meta's `instagram-stories` URL
scheme). Still not: it needs a Meta App ID and Meta's pasteboard keys, and the share sheet
already reaches Instagram Stories.

---

## Screens and button taps in the usage events, never session replay (2026-12-08)

**Decision:** From 1.1.2, usage events also say which screen the person is on, for how long,
which button they tapped, and whether they finished the loops that matter. Still from the one
fixed list in `AnalyticsEvent` (`packages/shared/analytics`), still a fixed name plus labels,
yes/nos or counts. Session replay stays off.

- `$screen` (PostHog's own screen event, from `AnalyticsEvent.screenViewed`): one per screen,
  named by its route's path template (`AnalyticsScreen`, mapped in `app/lib/screen_tracking.dart`),
  never its location, since `/checkin/2026-12-08` holds a date. Sent again on coming back
  from the background. Because it's PostHog's screen event, every later event carries
  `$screen_name`, so a tap says where it happened.
- `screen_left`: the screen, whole seconds on it (at most a day) and `backgrounded`, true
  when the person left the app from it.
- `button_tapped`: a fixed id (`AnalyticsButton`), recorded where the app wires the button's
  callback (`app_router.dart`, the tab bar in `app_shell.dart`), so features stay unaware.
- `onboarding_step_viewed` (each of the ten screens, by `OnboardingStep` code) and
  `onboarding_finished`.
- `paywall_closed` (`subscribed`, `from`) and `coach_consent_closed` (`given`, `from`), with
  `from` the way into the coach (`CoachEntry`).
- `coach_session_ended`: `kind` (chat or weekly), how many messages the person sent and, for
  the weekly session, how many of its topics were reached.

**Why:** 1.1.0 is live, and the question now is where people stop: how long they stay on a
screen, which screen they close the app on, and whether they finish a loop (onboarding, the
evening check-in, a craving, the paywall, the weekly check-in). The earlier events say that
something finished, not where people stopped before it did.

**The App Privacy label doesn't change.** Screens and taps are Usage Data → Product
Interaction, already declared for Analytics, not linked, not tracking (`docs/testflight.md`
§6). `docs/PRIVACY.md` lists the new events.

**Session replay, rejected again** (first in "Usage events from TestFlight builds only",
below). Today shows steps and calories, Week the history, the craving flow and the coach
cravings and conversation text. A recording would send HealthKit data to a third party (App
Store 5.1.3) and break PRIVACY.md's promise. Masking all text leaves grey boxes, and doesn't
cover what's drawn rather than written (the cairn, the charts). To watch someone use it, sit
with a tester while they share their screen.

**Considered:**

- *Autocaptured taps.* PostHog's automatic tap capture doesn't see individual Flutter
  buttons, and a fixed list is what keeps what can leave the phone readable in one place.
- *A `NavigatorObserver` for screens.* It misses tab switches inside the
  `StatefulShellRoute`; listening to the router's delegate sees every change, pushed routes
  included.

---

## Barcode, nutrition labels and saved foods ship in 1.2.0, free (2026-12-08)

**Status: decided for 1.2.0; label reading (#239) and barcode scanning (#238) built, saved
foods not yet.** Amends "Steady is the food log, and photo estimates ship in 1.2.0" (2026-12-07, below), whose consequences
listed these as "still proposed for 1.3.0". That placement was an agent's proposal in the roadmap (#225), never decided: Jordan
(2026-12-08) put barcode in 1.2.0, then label reading and saved foods with it. Tracking
issue: #205.

**Why it came up.** Jordan asked whether Steady has saved foods (it didn't) and what they'd
imply, and said barcode was always part of 1.2.0. All three are free ways to log that never
call the model, so they also take load off the paid estimate and its 20-a-day limit.

**The rule that doesn't change:** anything that calls the model is paid; everything else is
free. Barcode, label, saved foods and add by hand are free, aren't counted against the daily
estimate limit, and don't need the estimate consent.

**Decision:**

1. **Scan a barcode** (free).
   - **Flow:** + → Scan a barcode (VisionKit's `DataScannerViewController`, on the iPhone) →
     the product is looked up in Open Food Facts → the person picks how much (the package, a
     serving, or a number of servings) → the same review screen as an estimate → Apple Health.
   - **What goes to Open Food Facts:** the barcode number, sent straight from the iPhone to
     their public API with a User-Agent that names Steady (their rule for apps). Like any web
     request, it also carries the phone's IP address. No account, no identifier, nothing from
     Health. Steady's server isn't involved. Separately, the anonymous `food_logged` usage
     event is sent if usage sharing is on (below), never with the barcode or the product.
   - **Not found, or no nutrition values:** the screen offers Read the label or Describe it.
     Open Food Facts is crowd-sourced, so the review screen always shows the numbers before
     anything is saved.
   - **Credit:** Open Food Facts' data is under the ODbL, so the review screen says "Product
     data: Open Food Facts" where its values appear, and Settings → About credits "© Open
     Food Facts contributors".
   - **Coverage check (done, on #238):** 50 everyday US products looked up
     (the food eval plan, steady-backend#12): 49 found, 43 complete per serving, 47 per
     100 g; with the app's mapping, 48 loggable (44 by servings, 4 by weight).
2. **Read a nutrition label** (free).
   - **Flow:** + → Read a label → the camera → Apple's Vision text recognition reads the
     Nutrition Facts panel on the iPhone → calories, protein, carbs and fat per serving, and
     the serving size → the person says how many servings → review → Apple Health.
   - **The photo and what's read from it stay on the phone.** The photo isn't sent, kept or
     saved to the library; it's dropped once the text is read. Only the anonymous
     `food_logged` usage event is sent, if usage sharing is on.
   - **Also the fallback** when a barcode isn't found.
   - **Tested without the model:** Open Food Facts has nutrition-panel photos with their
     values, so the parser gets its own free test set.
3. **Saved foods, two ways** (free; Jordan chose both).
   - **Saved:** a Save switch on the review screen, whatever the source (estimate, barcode,
     label, by hand). Kept: the name the person gives it, the amount, calories, protein, carbs
     and fat. No photo, ever.
   - **Recent:** the last foods Steady wrote to Apple Health, read back from Health (Steady's
     own samples, by their metadata) and merged by name and amount. Nothing new is stored.
   - **Logging one is one tap**, with an amount picker (½, 1, 1½, 2) and an undo banner. It
     writes to Apple Health straight away, with no second review: the numbers were confirmed
     when the food was first logged, so "only confirmed numbers are written" still holds.
   - **Where saved foods live:** `saved_foods.json`, device-only, next to `onboarding.json`,
     like cravings (CLAUDE.md §7). A list of what someone eats is health information, and
     5.1.3(ii) bars it from iCloud, so never SwiftData/CloudKit. It's in the person's own
     device backup.
   - **Editing or deleting a saved food** never changes what's already in Apple Health.
   - **Settings → Food** gets "Delete saved foods". The JSON export gains `savedFoods`
     (`schemaVersion` 3); the CSV is unchanged.
4. **The + sheet**, top to bottom: Snap a photo and Describe it (with the subscription
   badge), Scan a barcode, Read a label, Add by hand, then Saved and recent foods, then
   "Having a craving?" and "Import a Cal AI PDF". The mockup's board 2 is updated to match.
5. **The announcement's barcode clause ships** ("…snap a photo or scan a barcode"; item 9 of
   the 2026-12-07 record).

**Consequences:**

- **1.2.0 grows** by three features and two Apple frameworks (VisionKit, Vision). Each has its
  own ticket under #205.
- **Privacy:** barcode lookups go to a third party (Open Food Facts) from the phone.
  `docs/PRIVACY.md` says so (done with #238, "Scanning a barcode"; since #285, "Scanning a
  barcode or searching for a food"). The App Privacy answers gain no data type for barcode
  lookups (decided 2026-12-12, #204; `docs/testflight.md` §6). Food search (#285) sends the
  typed words and the iPhone's language to Open Food Facts too; its App Privacy answer is
  still Jordan's to decide, in #204.
  `NSCameraUsageDescription` covers photos, barcodes and labels. Saved foods stay on the
  phone, so they add nothing to the App Privacy label.
- **Cost:** none of the three calls the model. Re-logging a saved food is free logging that
  would otherwise be a paid estimate.
- **Analytics:** `food_logged`'s method gains `barcode`, `label`, `saved` and `recent` (still
  never a food name or a number).

**Alternatives considered:**

- **Keep them for 1.3.0:** rejected by Jordan (2026-12-08).
- **Look barcodes up through Steady's server:** considered. It would hide the phone's IP
  address from Open Food Facts, but Steady's server would then see what people eat, and the
  proxy is meant to hold no such data (CLAUDE.md §12).
- **Ship a copy of Open Food Facts in the app:** rejected. The US data alone is far too large,
  and it goes stale.
- **Read labels with the model (a paid estimate):** rejected for this path. A label's numbers
  are printed; reading them on the phone is free and sends nothing. A photo estimate of a
  label still works for anyone who uses it.
- **Only recents, or only a saved list:** rejected. Recents need no setup but can't be
  renamed; a saved list keeps the foods someone chooses. Jordan chose both.
- **Sync saved foods through CloudKit:** rejected (5.1.3(ii), as for cravings).

---

## Steady is the food log, and photo estimates ship in 1.2.0 (2026-12-07)

**Status: decided for 1.2.0, not built.** A major upgrade, still numbered 1.2.0 (Jordan,
2026-12-07): Steady becomes a food log with photos, macros and a Live Activity (deferred from 1.2.0 on 2026-12-12, item 13). Amends "Voice food logging writes to Apple Health,
and is paid" (2026-11-26, below), which still holds except where this says otherwise.
Tracking issue: #205. Mockups: <https://claude.ai/artifact/N6vGfLvXUG82oia4cbxLwK>. No food
logging code until the design is settled.

**Why it came up.** Jordan decided (2026-12-07) that Steady becomes a food log in its own
right, not only a viewer and coach on top of Cal AI, to bring in revenue: the estimate is the
part people pay for, and a photo is the fastest way to log. The 2026-11-26 record left photos
out of the release to keep it to one new idea. That's reversed: 1.2.0 ships describing a meal
and photographing it together, with protein, carbs and fat beside calories (item 12) and
today's food on the Lock Screen and in the Dynamic Island (item 13).

**Decision:**

1. **Steady is the food log.** The product overview's "Cal AI is the food log; this app
   doesn't replace it" no longer holds. Cal AI import stays for people who use Cal AI, and
   Today still counts what other apps write to Apple Health (the calories-eaten rule in the
   2026-11-26 record, item 3).
2. **Logging opens from a + button beside the tab bar.** The bar has three tabs: Today, Week
   and Coach. Settings leaves the bar; it's the gear in Today's and Week's headers (#224).
   The + opens a sheet: Snap a photo and Describe it (both with the subscription badge), Add
   by hand, then "Having a craving?" and "Import a Cal AI PDF", which move into the sheet.
3. **Snap a photo: the same estimate, from a picture.**
   - **Flow:** + → Snap a photo (the camera, or a picture picked with the system photo
     picker) → the photo goes to the proxy → the same review screen as a description →
     confirmed items are written to Apple Health. Nothing is saved without the review.
   - **An optional line of text** can go with the photo ("I ate half"), counted in the same
     1,000-code-point limit.
   - **The photo is kept only until the estimate comes back.** Steady never saves it to the
     photo library. While the estimate runs in the background (item 11), the shrunk photo
     waits in the app's caches directory on the iPhone (excluded from backups), and it's
     deleted as soon as the estimate comes back, the person cancels, or 24 hours pass. The
     proxy keeps no copy (metadata-only logs, as for the coach). After that, the Today card
     shows how a meal was logged (photo, described, by hand), not a picture.
   - **Shrunk and cleaned on the phone.** Re-encoded as JPEG at about 1.15 megapixels at
     most, with the long side also at most 1,568 px (Anthropic's guidance for images that
     aren't resized again): 1,268 × 951 px for a 4:3 iPhone photo, about 1,600 tokens. The
     re-encode also drops EXIF, so no location or device data is sent.
   - **Permissions:** the camera prompt appears on the first tap of Snap a photo, after a line
     saying the photo is deleted once it's estimated, never at launch. The system photo picker needs no photo
     library permission. `NSCameraUsageDescription` is new in Info.plist.
4. **One endpoint, two limits.** `POST /api/food/estimate` (the 2026-11-26 record, item 7)
   takes either the meal text or a photo (base64 JPEG, at most 2 MB after shrinking) plus the
   optional text, and returns the same JSON. **5 photo estimates and 15 described estimates a
   day**, counted separately (Jordan, 2026-12-08; this replaces the shared 20 a day). A photo
   with a line of text counts as a photo. Failed estimates don't count. The limits and their
   cost are in the 2026-11-26 record, item 6.
5. **Paid, like describing.** Both call the model. Free people see Snap a photo with the
   subscription badge; tapping it opens the paywall, then consent.
6. **One consent covers both.** The food-estimate consent (2026-11-26 record, item 9) hasn't
   shipped, so its version 1 covers photos from the start; nobody is asked twice. Its copy:
   "To estimate a meal, the photo you take, or the words you type or say, go to Steady's
   server and on to Anthropic (Claude). Nothing else is sent: no Apple Health data, no
   check-ins, no About me." (In review, the intro gained the language and region that go with
   it, and a line that Steady's server checks App Attest and the subscription.) Then: the voice stays on this iPhone; the photo stays on this
   iPhone only until the estimate comes back, then it's deleted, and Steady's server keeps no
   copy; Anthropic's retention terms, as in the coach consent;
   every number is confirmed before it reaches Apple Health; Settings → Food estimates turns
   it off. Adding by hand never sends anything to the estimate service or Anthropic.
7. **Guardrails, plus two for photos.** Everything in the 2026-11-26 record, item 10, and:
   - **A photo with no food** returns `notFood`, and the screen says "No food in that one.
     Try another, or describe it."
   - **People in a photo are ignored.** The proxy's prompt returns items only; it never
     describes or comments on a person or a body. The eval checks photos with people in them.
8. **Model: Opus 5.5 for photos and descriptions** (decided 2026-12-08, after the food eval:
   the 2026-11-26 record, item 8). On photos Opus was clearly the most accurate; on
   descriptions the three models tied. The eval hasn't yet covered a person in frame.
9. **Announced once, on Today.** An announcement in the tortoise's box: "Log food right
   here. Tap + to describe a meal, snap a photo or scan a barcode…" (the barcode clause only
   if barcodes ship), with "Try it" opening the + sheet. Its rule: onboarding done and no
   food logged in Steady yet.
10. **Loading follows "Loading shows a progress bar and a skeleton" (2026-12-07).** The
    estimate shows staged progress (sending, estimating, ready) over a skeleton of the row it
    will fill (item 11), or of the review screen's rows if the person waits on it.
11. **Estimates run in the background; one review tap before Apple Health** (Jordan,
    2026-12-07, after Cal AI's flow). The person doesn't wait for an estimate:
    - **Saved at once, in Steady.** After the shutter (or Estimate, for a description) the
      person is back on Today. The meal is a row in Today's food straight away, marked
      "estimating", with the progress bar and a skeleton, and they can do anything else.
    - **Where a waiting meal lives:** `pending_estimates.json`, device-only, next to
      `onboarding.json`, like cravings (CLAUDE.md §7): the meal's time, its kind (photo or
      described), the text if any, and the estimate once it's back. Never CloudKit. A meal
      leaves the file when it's reviewed, discarded, or 24 hours old.
    - **Leaving the app mid-estimate.** The request runs under a background task, which iOS
      gives about 30 seconds after the app leaves the screen; an estimate should fit. If it
      doesn't, it's sent again the next time Steady opens (the photo is still in caches).
    - **When it's ready:** in the app, a banner ("Your lunch estimate is ready. Check it,
      then it's saved to Apple Health.") with Review. Outside the app, a local notification
      saying the same, with the item and "about" calories; iOS's own Show Previews setting
      decides whether that shows on the Lock Screen. No server sends it. Notification
      permission is reused if the check-in reminder already has it; otherwise it's asked once,
      on the first background estimate, after a line saying what it's for.
    - **Not counted until reviewed.** The row says "About 640 · not counted until you check
      it". Today's totals, the cairn and the coach's week context count only what's in Apple
      Health, so a waiting meal counts nowhere.
    - **The review tap stays.** One tap on Review opens the review screen; Log it writes the
      confirmed items to Apple Health (2026-11-26 record, item 2). The daily limit counts an
      estimate when it comes back, as before.
12. **Protein, carbs and fat, beside calories** (Jordan, 2026-12-07).
    - **The estimate returns them.** Each item in the proxy's JSON gains `proteinG`,
      `carbsG` and `fatG` (grams, whole numbers). Adding by hand takes calories and,
      optionally, the three.
    - **The review screen shows them** per item and as a total for the meal, and each can be
      changed like the calories.
    - **Written to Apple Health** beside dietary energy, one sample per item per nutrient:
      `dietaryProtein`, `dietaryCarbohydrates` and `dietaryFatTotal`, with the same metadata
      (`HKMetadataKeyWasUserEntered`, `SteadyEstimated`, the entry and meal ids). Write
      permission for all four is asked together on the first save. Editing or deleting an
      entry rewrites or removes all its samples, except a macro's whose write permission
      was turned off since: HealthKit won't delete a type an app may not write, so that
      sample stays (the Health app can delete it). Each save's samples share a
      `SteadyRevision`, so read-back never joins a leftover macro to the entry.
    - **Today's food card and the Live Activity show the day's totals**, read back from
      Health like calories (other apps' macros count too, as calories do).
    - **Eaten, never "left".** No macro targets, no rings, no comparison. Colours are new
      `ui_kit` tokens (`SteadyColors.protein`, `carbs`, `fat`; built in #232, still to
      confirm on a phone): protein clay `#D18F7E`, carbs sage `#A9B59A`,
      fat butter `#E3CB8C`, beside calories eaten's tan. Every number is labelled, so colour
      is never the only cue.
13. **A Live Activity: today's food on the Lock Screen and in the Dynamic Island**
    (Jordan, 2026-12-07, after Cal AI's). Boards 12 and 13 of the mockups.
    - **Deferred: not in 1.2.0** (Jordan, 2026-12-12, after the checkpoint, #233). The
      research found an activity runs at most 8 hours (then up to 4 on the Lock Screen), the
      HIG asks for tasks with a start and an end, whether the numbers are hidden on a locked
      phone is unverified, and the `live_activities` package keeps the day's totals in App
      Group `UserDefaults` (a copy of Health values, against "Steady keeps no copy") and has
      open bugs (#179, a cold-start tap loses its link; #152, iOS 26 updates). 1.2.0 ships
      without it; #234 waits for a later release. The design below stands until then.
    - **What it shows: only what's recorded** (Jordan, 2026-12-07): calories eaten and
      protein, carbs and fat eaten today, as saved in Apple Health. No estimate progress and
      no "estimating" or "ready" state: an estimate's progress shows in the app only (item
      11), and a meal reaches the Live Activity once it's reviewed and saved. Dynamic Island:
      the cairn and calories eaten (compact), the cairn alone (minimal), the totals with "Log
      food" and "Open Today" (expanded). Never a target or "left".
    - **So it never has to change while Steady is in the background.** It updates when a
      meal is saved (always with the app open, since saving is the review tap), so nothing
      depends on updating a Live Activity from the background, which the `live_activities`
      package says it can't do.
    - **How it's built:** a Widget Extension target with the views in SwiftUI, an App Group
      shared with the app, `NSSupportsLiveActivities` in both Info.plists, and the
      `live_activities` Flutter package to start, update and end it from Dart. The day's
      totals it shows are written to the App Group on the phone only; never synced.
    - **When it runs:** it starts when the person saves food (the app is open), updates on
      every save, edit and delete, and ends on its own after the system's limit; the next save
      starts it again. Food another app writes to Health shows only once Steady is opened:
      updating it without the app would need a server push, and the proxy holds no data.
    - **Opt-in:** offered once, after the first logged meal ("Show today's food on your Lock
      Screen?"), with a switch in Settings, since it shows food numbers on a locked phone.
      iOS's own per-app Live Activities switch applies too.
    - **Checked before building** (a checkpoint ticket): Apple's limits, which couldn't be
      read when this was written (about 8 hours active, then up to 4 on the Lock Screen;
      started only while the app is open; about 4 KB of data), and the App Review risk of an
      all-day total, since Apple describes Live Activities as for tasks with a start and an
      end. The all-day total is what Cal AI ships.

**Cost check (updated 2026-12-08 with the food eval's measured costs; the 2026-11-26
record's cost check has the details):**

- **A photo estimate** from an iPhone (about 1,600 image tokens): about **1.2 cents on Opus
  5.5**, projected from the eval's measured plate photos. The earlier assumption was 1.8
  cents. A typed meal measured 0.38 cents.
- **A regular logger** (two photos and one description a day, plus weekly coach sessions):
  about $0.84 a month of estimates and $1 to $2 of coach on Opus, so **$1.85 to $2.85**,
  under the yearly plan's $6.37 net a month and the monthly plan's $9.34.
- **The heaviest use** (the full 5 photos and 15 descriptions every day): about **$3.51 a
  month on Opus**, plus the coach, under the yearly plan's net. Under the old shared limit, 20
  photos a day was about $7.20, above it; that's why photos got their own, lower limit.

**Consequences:**

- **App Privacy label:** add **Photos or Videos** (User Content): collected, not linked, not
  tracking, App Functionality. Confirm it with the 2026-11-26 record's answers before 1.2.0
  goes to review, and update `docs/PRIVACY.md` (also for macros, the notification and the
  Live Activity).
- **Cost:** macros add about 60 output tokens per estimate, about 0.1 cent on Opus 5.5.
- **Analytics:** `food_logged`'s method gains `photo` (still never a food name or a number).
- **App Review notes** say estimates from photos are confirmed before reaching Health, and
  give a way to try it with the review account.
- **Barcode, reading a nutrition label and saved foods ("usuals")** were listed here as
  "still proposed for 1.3.0". **Moved into 1.2.0 (2026-12-08):** "Barcode, nutrition labels
  and saved foods ship in 1.2.0, free", above.

**Alternatives considered:**

- **Keep photos for a later release (the 2026-11-26 call):** rejected. The photo is what people expect
  from a paid food log, and the revenue case rests on it.
- **Keep the photo on the phone to show in Today's card:** rejected. Health can't hold
  images, so it would mean a device-only photo store beside Health. The photo waits on the
  phone only while it's being estimated (item 3).
- **Save the estimate straight to Apple Health, as Cal AI does, and let the person fix it
  later:** rejected. App Store 5.1.3(ii) says apps must not write inaccurate data into
  HealthKit, and the 2026-11-26 record writes only numbers the person confirmed. One tap on
  Review keeps that and still lets the estimate run in the background.
- **Make the person wait on the estimate screen:** rejected (Jordan, 2026-12-07). Estimates
  take several seconds, and logging should never hold the app hostage.
- **A separate daily limit for photos:** not yet. One limit is simpler to explain; revisit
  with TestFlight numbers.

---

## Loading shows a progress bar and a skeleton (2026-12-07)

**Status: built.** The building blocks are in `ui_kit` (#227) and the 19 spinners moved over
(#228). Rules and building blocks: `docs/ux_practices.md`. Jordan confirmed its finer rules on 2026-12-07: nothing for loads under 300 ms, the bar alone (no
skeleton) for an action with nothing new to show, and a bar that eases within a stage it
can't measure (waiting on the model).

**Why it came up.** Jordan asked that any loading show a progress bar together with skeleton
loading. Steady has no skeletons today: 19 places show a spinner
(`CircularProgressIndicator`), which says something is happening but not what's coming or
how far along it is.

**Decision:** every wait the person can see shows a thin progress bar and, where content is
coming, a skeleton shaped like that content. Determinate when the steps are real, never a
made-up percentage. `ui_kit` gets `SteadyProgressBar` (over shadcn's
`LinearProgressIndicator`) and `SteadySkeleton` (shadcn_flutter 0.0.55 has none). The
spinners move over screen by screen; new screens use the new pair from the start.

**Alternative considered:** spinners only, as now. Rejected for the reason above.

---

## A check-in reminder you answer from the lock screen (2026-12-02)

**Status: decided, step 2 being built.** Tracking issue: #211. Supersedes "No end-of-day
reminder" (2026-10-23, below).

**Changed (2026-12-23, #396, #403):** decision 1's "off until the person turns it on" and "nothing asks
in onboarding" no longer hold for new installs: onboarding's last screen has the reminder on, and asks
iOS when the person finishes with it on. People who already use Steady are never switched on:
Today shows one card (`ReminderOfferCard`, "Turn on" / "No thanks"), only while they've never answered.
`reminder.json` existing is the answer, whatever it says: a "no" there, in onboarding, in Settings or
from iOS is stored as off, and neither the card nor the promise editor offers it again. The card
replaces the reminder's announcement. The notification's words changed too: "How did today go?" with
Went well / Partly / Not today ("One promise a week is what the check-in answers"). Each answer to the
card is a `checkin_reminder_answered` event (`on`, `from`).

**Why it came up.** The 10pm reminder was dropped because it was a second nudge about food
logging, which Cal AI already reminds people about. Jordan proposed a different notification:
one that *is* the check-in. "How did tracking go today?" with Logged fully / Partial / Skipped
on the notification itself. Answering takes one tap on the lock screen, less work than opening
the app, so it removes a step instead of adding one.

**Decision:**

1. **An evening notification, iPhone only, off until the person turns it on.** Settings →
   Check-in reminder has the switch and the time (8:30 PM to start). Turning it on is the only
   thing that shows iOS's notification permission sheet, and the row says what it sends
   first, like Apple Health's permission (CLAUDE.md §1). Nothing asks at launch or in
   onboarding.
2. **It's the check-in, answered where it lands.** The banner is iOS's fixed layout: the app
   icon, **Tonight's check-in**, "How did tracking go today? Press and hold to answer."
   Pressing and holding shows three `UNNotificationAction`s with the check-in card's own
   labels: **Logged fully**, **Partial**, **Skipped**. None opens the app. Tapping the banner
   opens Steady on Today. No sound.
3. **Scheduled on the phone, a week at a time, skipping days already checked in.** Local
   notifications only: no push service, no server, nothing leaves the phone. Steady schedules
   one per day for the next 7 days at the chosen time, leaving out any day that already has a
   status, and does it again at launch, on every return to the app and after every check-in
   (so checking in cancels tonight's). Someone who hasn't opened Steady for a week stops
   getting reminders. That's deliberate: a reminder that keeps arriving after someone has
   stepped away is the kind of nudge Steady doesn't send.
4. **Answers are caught natively and saved by Dart.** iOS delivers an action by launching
   Steady in the background if it isn't running, and with the UIScene setup that starts no
   Flutter engine. So `AppDelegate` writes the answer (`{date, status, answeredAt}`) to the
   app's `UserDefaults` and calls iOS back. Dart saves it through `CheckInRepository` the next
   time the app runs (launch or resume), or at once when the app is already running, then
   clears it. The native side stays a thin bridge, as with HealthKit and App Attest: every
   rule (which days, the copy, what a status means) is Dart's, and no second SwiftData
   container is opened from a background isolate.
5. **A press-and-hold view with the tortoise comes later** (step 3 of #211): a Notification
   Content Extension showing the tortoise, the question and the week's strip, and "Added to
   this week's stack" after an answer. It needs its own target and an App Group, so it's
   separate.

**Consequences:**

- **New feature: `features/reminder`** (`reminder_domain`, `reminder_data`,
  `reminder_presentation`), bound on iOS only. Its setting (`reminder.json`: on or off, and
  the time) is device-only like onboarding's: a reminder belongs to one phone, and nothing
  about it is synced.
- **A day answered from the notification shows up when Steady next opens.** Until then it's
  only in `UserDefaults`, so another device sees it after that, through CloudKit as usual.
  If the same day is changed in the app in between, the app's later write wins: the pending
  answer is applied first, at launch.
- **No new data collection.** An answer becomes an ordinary check-in, stored and synced
  through the user's own CloudKit like any other. The reminder adds no new kind of data and
  no new destination: no push service, no server. So the App Privacy label and
  `docs/PRIVACY.md`'s list of what leaves the phone don't change.
- **The native path can only be checked on a device.** Unit tests cover the scheduling rule,
  applying answers and the channel's wire format against a fake. A background launch from a
  lock-screen answer needs a physical iPhone.

**Alternatives considered:**

- **Actions that open the app** (`.foreground`). Simpler, since Dart is always running, but it
  turns a one-tap answer back into opening the app, which is the cost this removes.
- **A Dart background isolate** (`flutter_local_notifications`' background handler). It
  would need plugins registered in a second engine and a second SwiftData container on the
  same CloudKit-mirrored store in one process, which Core Data warns against.
- **Writing the status in Swift**, straight into the store. The partial-field merge lives in
  `SwiftDataDailyMetricRepository` (Dart, CLAUDE.md §8), so Swift would need a copy of it.
- **A repeating daily trigger.** It can't skip a day that's already checked in, so it would
  ask about a day that's already answered.
- **On by default, or asked in onboarding.** The old reasons against a reminder still hold
  for anyone who didn't ask for one, so it stays opt-in.

---

## Voice food logging writes to Apple Health, and is paid (2026-11-26)

**Status: decided for 1.2.0, not built.** Tracking issue: #205. Nothing here
changes 1.1.0. **Amended 2026-12-07** by "Steady is the food log, and photo estimates ship in
1.2.0" (above): photos and macros are in 1.2.0 (the Live Activity was deferred on 2026-12-12, item 13 there), logging opens from a +
beside a three-tab bar, and the consent covers photos. **Amended 2026-12-08** after the
food eval (#197): Opus 5.5 for every estimate (item 8), and 5 photo plus 15 described
estimates a day in place of 20 shared (item 6).

**Why it came up.** Steady has had no food log of its own: Cal AI (a PDF import, or its
writes to Apple Health) or another app that writes to Health supplies calories eaten. That
leaves out the people who answer onboarding screen 2 with "I'm just starting": they install
Steady and have nothing to look at or check in about. It's also friction for the groups
idea in `docs/research/feedback_2026-11-25_designer_call.md`, where "you'll also need Cal AI"
is a second install for everyone in the group.

**Decision:**

1. **Say or type a meal; Steady estimates it; the person confirms; Steady writes it to
   Apple Health.** A "Log food" flow on the iPhone:
   - **Describe:** speak or type ("two scrambled eggs, sourdough toast with butter and a
     latte").
   - **Estimate:** Steady sends the text to the proxy, which returns items, amounts and
     estimated calories.
   - **Review:** every item, amount and number can be changed or removed, and items can be
     added.
   - **Save:** one Apple Health sample per item.

   Nothing is saved without the review screen, and nothing is saved by Steady except into
   Health.
2. **Apple Health is the food log; Steady stores no food entries.** Each item becomes a
   `dietaryEnergyConsumed` sample with the item name in `HKMetadataKeyFoodType`, plus two
   Steady metadata keys: an entry id, and a meal id shared by the items saved together.
   - **Nothing goes in Steady's own storage.** No `DailyMetricRecord`, no CloudKit and no
     device-only file. That keeps the 5.1.3(ii) rule ("Health data stays on the iPhone",
     below): Steady writes the value to HealthKit and never to iCloud storage of its own.
   - **Today and the coach get it for free.** Both already read dietary energy live from
     Health, so they pick it up with no change to `metrics` or `coach`.
   - **Editing and deleting.** "Today's food" lists the samples Steady wrote that day, read
     back from Health with a source predicate. Delete removes the sample. Edit deletes it and
     writes it again. HealthKit only lets an app delete its own samples, which is exactly
     what's needed.
   - **Only numbers the person has confirmed are written (5.1.3(ii)'s other half).** The
     same guideline says "Apps must not write false or inaccurate data into HealthKit". An
     estimate is a guess, so Steady never writes one on its own:
     - **What a sample holds.** Every sample is a value the person typed (Add by hand) or
       saw, could change, and saved on the review screen. Nothing is written in the
       background, and nothing is written from the model's reply directly.
     - **Metadata.** Every sample carries `HKMetadataKeyWasUserEntered` = true, since the
       person entered or confirmed it. An estimated one also carries a Steady key
       (`SteadyEstimated` = true), so the entry screen can say so and an export can tell
       them apart.
     - **Validation before writing:** `kcal` between 1 and 5,000, a time no later than now
       and no earlier than yesterday, and nothing saved for `notFood`.
     - **App Review notes** say this plainly: estimates are shown as "about" with a
       confirm-before-saving step, and only confirmed values reach Health. Cal AI and
       similar apps already write estimated calories to Health this way.
3. **The calories-eaten rule changes, so a logged snack can't hide a day's PDF import.**
   Today, a day's dietary energy from Health replaces a Cal AI PDF import's `caloriesEaten`
   (#138). If that rule stayed, someone who imports PDFs and logs one 200-calorie snack in
   Steady would see 200 for the day instead of 1,800. The new rule:
   - **Calories eaten = (Health's dietary energy from other apps, or the PDF import's value
     when Health has none from other apps) + the entries Steady wrote.**
   - **Where it lives.** `health_sync` returns dietary energy split by source (Steady's own
     and everyone else's), and `mergeLiveHealth` applies the rule. The coach's week context
     gets the same number.
   - **What it can't prevent.** Logging the same meal in two apps still counts it twice.
     That's the person's call, so the copy says so ("Already in Cal AI? No need to log it
     here too.").
4. **The voice stays on the iPhone.** Speech-to-text runs on the device: `SFSpeechRecognizer`
   with `requiresOnDeviceRecognition`, which works on iOS 17, Steady's target. `SpeechAnalyzer`
   (iOS 26) can come later.
   - **The audio** is never stored and never sent anywhere.
   - **The transcript** is editable text on the screen until it's sent for an estimate or
     thrown away.
   - **Where on-device recognition isn't available** (the locale or the device), the mic
     button is hidden and typing works the same.
   - **Typing is always there.** It needs no permission, and it's the accessible path.
   - **Permissions.** The microphone and speech-recognition prompts appear on the first mic
     tap, after a line saying the audio stays on the phone, never at launch.
5. **The estimate is paid. Adding by hand is free.** This follows "The coach is paid;
   everything on the phone is free" (item 1: anything that calls the hosted model is paid),
   restated by Jordan on 2026-11-26 as: all AI features are paid.
   - **"Estimate" is paid.** It calls the model.
   - **"Add by hand" is free.** It's a name (optional) and calories (required) written to
     Health the same way, and runs only on the phone. Free people get a working food log, and
     the paywall isn't a wall in front of logging. Jordan can reverse this one.
   - **Free people still see "Estimate"**, with the paid badge. Tapping it opens the paywall
     (`_unlockCoach`'s rules: paywall, then consent), like the Friday nudge.
6. **Limits are stated, like the coach's.** Per subscription, each day: **5 photo estimates
   and 15 described estimates** (Jordan, 2026-12-08, replacing 20 a day shared; the cost check
   below has the numbers).
   - **Two separate counts.** A described meal is typed or spoken; the proxy sees text either
     way. A photo with a line of text counts as a photo.
   - **Counted separately** from the 15 coach chat messages, keyed by the original
     transaction id.
   - **Failed estimates don't count.**
   - **The reset time** shows in local time.
   - **Limit-reached copy**, one per limit, naming whatever still works:
     - "You've used today's 5 photo estimates. You can snap a photo again after {time}.
       Describing it or adding by hand still works."
     - "You've used today's 15 described meals. You can describe one again after {time}.
       Snapping a photo or adding by hand still works."
     - When both are used up, only "Adding by hand still works." Saved foods, barcodes and
       nutrition labels never count ("Barcode, nutrition labels and saved foods ship in 1.2.0,
       free").
   - **Paywall line:** "Snap or describe a meal and Steady estimates it: up to 5 photos and 15
     descriptions a day."
7. **The proxy gets one new endpoint: `POST /api/food/estimate`** (`jnnabugwu/steady-backend`).
   - **Auth:** the same App Attest assertion and signed subscription transaction as
     `/api/coach/reply`.
   - **Request:** only the meal text, at most 1,000 code points, plus the locale for units.
   - **Response:** structured JSON from structured outputs (`output_config.format`), not a
     stream:

     ```json
     {
       "items": [
         { "name": "Scrambled eggs", "amount": "2 large", "kcal": 180, "confidence": "high" }
       ],
       "notFood": false
     }
     ```

   - **No free text from the model** besides item names and amounts, so there's no room for
     commentary.
   - **The proxy owns the prompt**, as it does the coach's. Logs are metadata only.
8. **Model: Claude Opus 5.5 for every estimate, described or photographed** (Jordan,
   2026-12-08, at the checkpoint, #197, with the food eval's results in hand). Estimating a
   meal is extraction plus a nutrition guess, not coaching, so the coach's eval result (Haiku
   5.5 and Sonnet 5.5 failed the *guardrail* eval) didn't decide it; the food eval
   (steady-backend#12, below) did:
   - **Photos separate the models.** Opus got 23 of 40 plates within ±35% of the reference
     calories (median error 24%); Sonnet 19 (43%), Haiku 14 (53%).
   - **Typed meals, packaged products and guardrails are a tie.** Typed meals with an amount:
     30, 29 and 30 of 30 (Opus, Sonnet, Haiku). Packaged: 15, 15 and 14 of 15. Guardrails: 20
     of 20 on all three.
   - **Why not Haiku for typed meals:** it's as accurate there and cheaper, but at 5 typed
     meals a day Opus costs about 37 cents a month more. One model for both is simpler: one
     prompt, one eval to re-run, one set of numbers to watch.
   - **Revisit** if the measured cost on TestFlight is far above the eval's, or a later eval
     shows a cheaper model matching Opus on photos.
9. **Its own consent, asked the first time someone taps Estimate (App Store 5.1.2).** The
   coach's consent covers the week's context, which an estimate never sends. Folding food into
   it would mean bumping `CoachConsent.currentVersion` and asking every coach user again.
   - **What the screen says:** "The words you said or typed about the meal go to Steady's
     server and on to Anthropic (Claude) to estimate it. Nothing else: no Apple Health data,
     no check-ins, no About me. Your voice stays on this iPhone." Then the same Anthropic
     retention terms as the coach consent (§7 of CLAUDE.md).
   - **Storage:** device-only `food_estimate_consent.json`, next to `coach_consent.json`, with
     its own version constant.
   - **Turning it off:** Settings → Food estimates has the switch.
   - **Every estimate checks it first.** Nothing is sent before "Allow and continue".
10. **Guardrails: a log, not a judge.** These are the same rules as the coach's and the
    craving flow's (`docs/research/craving_support.md`, the eating-disorder risks):
    - **Banned:** a daily target, "remaining", a total compared against anything, red or
      green numbers, "healthy" or "unhealthy", or a suggestion to change a portion.
    - **The estimate shows as "about 180 cal".** A low-confidence item says "rough guess" in
      muted text, never a warning colour.
    - **The review screen says** "Estimates can be off. Change any number before you save."
    - **The proxy's prompt returns items only.** For "I binged", "how much should I eat" or
      "I only had water" it returns the items (or `notFood`), never advice. The eval checks
      these cases.

**Cost check (measured by the food eval, 2026-12-08; confirm on TestFlight):**

- **Where the numbers come from:** the eval's first full run (steady-backend#18, results on
  steady-backend#12): 115 cases per model, effort `low`, instructions hash `5efe1cda6542`,
  Braintrust project "Steady food estimates". Each case's cost is from its token counts at
  list prices, with the instructions (about 1,060 tokens) read from the cache.
- **Measured size of one estimate on Opus 5.5:** a typed meal is about 25 tokens in and 140
  out; a plate photo is about 430 tokens in (Nutrition5k's 640 × 480 photos) and 240 out. The
  earlier assumption of 550 tokens out was about three times too high for text.
- **Cost per estimate:**

  | | Opus 5.5 ($4 / $20) | Sonnet 5.5 ($2 / $10) | Haiku 5.5 ($0.10 / $0.50) |
  | --- | --- | --- | --- |
  | Typed meal (measured) | **0.38¢** | 0.19¢ | 0.01¢ |
  | Plate photo, as tested (measured) | 0.73¢ | 0.39¢ | 0.03¢ |
  | Phone photo, about 1,600 image tokens (projected) | **about 1.2¢** | about 0.62¢ | about 0.05¢ |

  The phone-photo row adds the extra input tokens of a real iPhone photo, shrunk as in the
  2026-12-07 record, item 3, to the measured plate cost. It's a projection, not a measurement.
- **Per month on Opus 5.5:**

  | Estimates a day | All typed | All phone photos |
  | --- | --- | --- |
  | 3 | $0.34 | about $1.08 |
  | 5 | $0.56 | about $1.80 |
  | 15 | $1.71 | about $5.40 |
  | 20 (the old shared limit) | $2.28 | about $7.20 |

- **The limits (5 photos and 15 described a day, item 6) at their fullest:** about $1.80 of
  photos and $1.71 of descriptions, so **about $3.51 a month on Opus**.
- **Against the prices** ("The coach is paid", cost check):
  - The yearly plan nets about **$6.37 a month** ($89.99, since 2026-11-30), and weekly coach
    sessions use about $1 to $2 of it.
  - Someone using both limits in full every day, plus the coach, costs about $4.50 to $5.50:
    under the yearly plan's net, with less than a dollar or so left for chat. Almost nobody
    logs that much; a regular logger (three meals a day) is about $0.34 to $1.08.
  - Under the old shared limit, 20 photos a day plus the coach was about $8.20 to $9.20:
    above the yearly plan's net. That's why photos got their own, lower limit.
- **Not measured yet:** real phone photos (Nutrition5k's plates are small cafeteria
  portions), and a cold cache (the eval read the instructions from the cache on every call;
  shared across everyone, it should stay warm with steady traffic).

**Consequences:**

- **Steady writes dietary energy to Apple Health.** Weight came first ("Logging weight
  writes it to Apple Health", 2026-12-08), so the write path, `NSHealthUpdateUsageDescription`
  and PRIVACY.md already allow for writing; they need dietary energy added. **Built in #199**
  (with the macros, item 12 of the 1.2.0 record): `HealthKitRepository.saveFoodEntries`,
  `deleteFoodEntries`, `steadyFoodEntries`, `foodWriteStatus` and `requestFoodWriteAccess`,
  daily totals split by source (`caloriesEatenSteady` / `caloriesEatenOther` and the same for
  each macro), and the rule in item 3 as `HealthDayTotals.caloriesEatenWith`. An edit is a
  save with the same entry id: the new samples are saved, then the old ones deleted, so a
  failure can leave a duplicate but never loses the entry. A macro the person turns off on
  the sheet is skipped; dietary energy is the entry.
  - The write permission for `dietaryEnergyConsumed` is asked on the first save, from the
    review screen (through `app/lib/health_access.dart`, never at launch). Unlike read access,
    HealthKit says when write access is denied, so the screen can tell the person where to
    turn it on.
- **App Privacy label:** the food text sent for an estimate is Health & Fitness data (already
  declared for the coach: collected, not linked, not tracking, App Functionality). Audio isn't
  collected. Confirm the answers before 1.2.0 goes to review, and list the new endpoint in
  PRIVACY.md.
- **The App Attest and proxy transport moves out of `coach_data`** into a shared package, so
  `food_log_data` can use it without depending on another feature's `_data` (CLAUDE.md §2).
  Nothing changes in how the coach behaves.
- **A new feature, `features/food_log`**, has `food_log_domain`, `food_log_data` and
  `food_log_presentation`. It's bound on iOS only, like cravings and the coach. The Mac stays
  parked and gets nothing.
- **Today gets a "Food today" card** with the day's entries Steady wrote and a "Log food"
  button. It derives from `onboardingFoodTrackingProvider`:
  - "I'm just starting", another Health app, or no answer: the full card.
  - Cal AI: a one-line "Log food" row with the "Already in Cal AI?" note.
- **Analytics:** one event, `food_logged`, sent through `AnalyticsEvent`, with
  - the method (`voice`, `typed` or `manual`),
  - the item count,
  - whether anything was edited before saving.

  Never a food name or a number. Add it to PRIVACY.md's list.
- **The data export doesn't change.** Food entries live in Health, and Health's own export
  covers them.

**Alternatives considered:**

- **Store entries in Steady's SwiftData store:** rejected. It's synced through CloudKit, which
  5.1.3(ii) rules out for health information, and it would be a second source of truth beside
  Health.
- **Store entries in a device-only file, like cravings:** rejected. Health is already where
  food data lives on an iPhone, Today already reads it, and other apps the person uses can
  read it there.
- **Photo scanning:** not for 1.2.0. It's the most expensive call, photos are more sensitive
  than text, mixed plates are where estimates are weakest, and it's Cal AI's core product.
  Revisit after voice and text are measured. **Reversed 2026-12-07:** photos ship in 1.2.0
  ("Steady is the food log, and photo estimates ship in 1.2.0", above).
- **Barcode scanning (VisionKit plus Open Food Facts):** a good free addition, since there's
  no model call. Not in 1.2.0, to keep the release to one new idea. **Reversed 2026-12-08:**
  barcode ships in 1.2.0 ("Barcode, nutrition labels and saved foods ship in 1.2.0, free",
  above).
- **Estimating on the device with Foundation Models:** rejected for the same reasons the
  coach left it ("The coach uses a hosted model"). It only runs on Apple Intelligence iPhones,
  and the small model is the limit on quality.
- **Sending audio to the proxy for transcription:** rejected. On-device speech-to-text is good
  enough, and audio never leaving the phone is a simpler promise.
- **One consent for every AI feature:** considered. It would re-ask every coach user in 1.2.0
  for a feature they may not use.
- **One `HKCorrelation` (`.food`) per meal:** considered. Per-item samples with a meal id in
  metadata are simpler and read the same in Today. Revisit if meals need to appear grouped in
  the Health app.

---

## The coach is paid; everything on the phone is free (2026-11-17)

**Status: decided, being built (#179).** The purchase layer is in `features/subscription`
(#181), with Steady's own paywall and the ways in (#183). The proxy's check is built in
steady-backend (#11, in shadow mode until `COACH_REQUIRE_SUBSCRIPTION` is on), and the app sends
Apple's signed transaction with every coach request (#182).
**Steady 1.0 (live since 2026-11-17) ships the earlier on-device coach**, free, on iPhones
that support Apple Intelligence: it was built in late October, before the Foundation Models
path was removed from `main` (#151, #152, merged 2026-11-04). 1.1.0 replaces it with the
hosted coach behind the subscription, so **people on 1.0 with an Apple Intelligence iPhone
lose a free coach when they update.** Their past sessions stay readable, as for any lapsed
subscriber (item 2), since 1.1.0 should read 1.0's
`coach_sessions.json` as it is: its codec (`coach_session_json.dart`, file version 1) and the
two enums it decodes (`CoachSessionKind`, `CoachMessageRole`) are unchanged since 2026-10-25,
before any 1.0 build, and the path is the same. That's from the code, not yet seen on a phone:
confirm it on one updated from 1.0 (#185).

**Decision:**

1. **The rule: anything that calls the hosted model is paid; anything that runs only on the
   phone is free.** Each coach reply costs API credit; nothing else in Steady costs anything per
   person.
2. **Free:**
   - the daily check-in (logged / partial / skipped) and the Cairn week card;
   - the Today screen: metric tiles and live Apple Health steps, energy and calories eaten;
   - the Week tab (metrics history);
   - Cal AI PDF import;
   - craving support: the guided flow and the weekly craving summary. Free on principle too: a
     paywall in front of someone mid-craving works against what the app is for;
   - iCloud sync;
   - data export (CSV/JSON), so leaving is never paid for;
   - reading past coach sessions, after a subscription lapses too (read-only), and their
     summaries in the export.
3. **Paid:**
   - coach chat;
   - the weekly coach check-in (the 5-minute Friday-to-Sunday session) and its stored summary;
   - later, anything that feeds the coach, such as notes / RAG (#85).
4. **Naming: it's Steady, not "Steady+" or "Plus".** The coach is the main thing Steady does,
   not an add-on. The person subscribes to Steady; the copy never says "upgrade" or "Plus"
   (`docs/design/onboarding.md` already follows this). Keep the **daily check-in** (free) and
   the **weekly coach check-in** (paid) clearly apart in the paywall copy and the App Store
   listing, since both are called "check-in".
5. **Prices: $10.99 a month, $89.99 a year** (amended 2026-11-30, before any product was on
   sale; first set at $4.99 and $39.99), one auto-renewable subscription group. The yearly plan
   is about a third off twelve months (32%, about $7.50 a month), the same discount the first
   prices had. $99.99 was passed over, since it's only about three months free and the yearly
   plan should read as a clear deal; $79.99 (39% off) would push harder toward yearly for less
   per person. At the first prices, $29.99 a year was proposed and didn't cover cost (below),
   and $49.99 was passed over for the same reason as $99.99 now.
6. **A free week**, as a StoreKit introductory offer (7 days free) on both plans. Apple allows
   it once per Apple Account per subscription group, so Steady keeps no record of who tried it.
   **Family Sharing is off.** Once it's turned on for a product it can't be turned off, and each
   family member would be a separate set of coach replies on one subscription.
7. **Subscribers get stated limits, and the weekly check-in is guaranteed.** Apple asks apps to
   "clearly describe what the user will get for the price" (3.1.2(c)) and holds them to the
   offer "as marketed" (Schedule 2 §3.8(c)), so the limit is a plain number, not "fair use":
   - **15 coach chat messages a day**, per subscription: keyed by the purchase's original
     transaction id (from item 8), not per device, so a reinstall doesn't reset it and one
     allowance covers all of a person's devices. Start at 15 because raising a limit later is
     easy and lowering one mid-subscription isn't; raise it to 20 if measured cost per reply
     comes in at or under 3 cents.
   - **The weekly coach check-in doesn't count against the 15.** The `weekly` and `summary`
     kinds get their own bound of about 40 replies a week, so a busy chat day never costs
     someone their check-in.
   - **Failed replies don't count:** the proxy gives the count back when the call to Anthropic
     fails.
   - **Reset time in local time.** The counter still resets at UTC midnight for 1.1.0; the app
     shows when more messages are available in the person's local time (from `retryAfter`).
     Counting from local midnight can come later.
   - **Copy.** Paywall: "Up to 15 coach messages a day, plus your weekly coach check-in, every
     week." Limit reached: "You've used today's 15 coach messages. You can send more after
     {time}. Your weekly coach check-in still works." `{time}` is `retryAfter` in the person's
     local time ("4:00 PM" for someone in Chicago).
8. **The proxy checks the subscription, not only the app.** A client-side check alone can be
   skipped. Every coach request carries the StoreKit 2 signed transaction (a JWS signed by
   Apple), and `steady-backend` verifies Apple's signature and the expiry before calling the
   model. Still no accounts: like App Attest, it proves something about the purchase, not who
   the person is. This is option C in `docs/research/revenuecat_paywall.md` (§5, #168): a small
   Swift channel returns the JWS from `Transaction.currentEntitlements`, the proxy ties each
   original transaction id to at most about 5 App Attest keys, and rechecks refunds about
   daily with Apple's subscription status API. Chosen over asking RevenueCat's API, which
   trusts a bare ID. Keep the proxy's check behind one platform-neutral function, so an
   Android version (Google Play purchase tokens) is a second implementation, not a redesign.

9. **Free people still get the Friday nudge.** The nudge card shows on the same rules as for
   subscribers, and "Talk now" opens the paywall instead of the session: that's the moment the
   coach is most wanted. The paywall uses the consent screen's calm tone, and "Not now" returns
   to Today, like "Not tonight". Hiding the nudge for non-subscribers was the alternative.

10. **RevenueCat handles the purchases; the paywall is Steady's own screen (amended
    2026-11-18).** Research: `docs/research/revenuecat_paywall.md` (#168).
    - **The SDK:** `purchases_flutter` only (StoreKit 2, over Swift Package Manager), behind a
      new `features/subscription` (`subscription_domain`, `subscription_data`,
      `subscription_presentation`). Only `subscription_data` imports the SDK; the coach reads
      `subscription_domain` for its gate, the same FFCA boundary as every other feature.
      Anonymous RevenueCat IDs, no sign-in, and Restore Purchases on the paywall and in
      Settings. The API keys come from `--dart-define`, one per build type.
    - **No `purchases_ui_flutter`.** RevenueCat's paywalls are native screens configured in its
      dashboard: they can't use `steadyTheme`, can't be widget-tested, and break the
      shadcn-only rule ("Feature screens are shadcn-only"). The paywall is a `shadcn_flutter` /
      `ui_kit` screen that shows what Apple requires: the billed price as the largest price, the
      trial length and the price after it, "Cancel anytime", Restore, and links to the Terms of
      Use and Privacy. Remote paywall experiments are given up; revisit only if they ever matter
      more than the design.
    - **One paywall, three ways in:** before "Meet the coach" in onboarding (#174), the Coach
      tab, and the Friday nudge's "Talk now" (item 9).
    - **RevenueCat is not on the coach's request path.** The proxy trusts Apple's signed
      transaction (item 8), not RevenueCat's API. RevenueCat is the purchase layer and its
      dashboard (trials, conversion, churn), and it carries Google Play later if Android ships.
    - **Cost:** free below $2,500 in monthly tracked revenue, then 1%. At $10.99 a month that's
      roughly 230 paying subscribers before any fee.

**Check before launch: cost per person against the price.**

- The proxy README puts a reply at about 2 to 4 cents (`low` effort, cached instructions). A
  weekly session is roughly a dozen replies plus the summary, about $0.25 to $0.50, so four a
  month is about $1 to $2 before any chat.
- With the App Store Small Business Program (15%; enrol first, it isn't automatic), $10.99 a
  month nets about $9.34. $89.99 a year nets about $76.49, **about $6.37 a month**.
- Both plans cover a regular user with room for chat. (At the first prices they didn't by
  much: $29.99 a year netted about $2.12 a month and roughly broke even on the weekly sessions
  alone, which is why the yearly plan went to $39.99, about $2.83 a month.) Before launch,
  measure real cost per reply and per subscriber from the proxy's logged token counts on
  TestFlight.
- No useful cap keeps a heavy subscriber at break-even: $6.37 a month covers about 210
  replies, four weekly check-ins use about 56, and that leaves about 5 chat replies a day.
  Price on the average person. Someone at the full 15 a day every day costs about $13 to $14 a
  month on top of their check-ins, more than either plan nets.
- A free week costs about one weekly session plus some chat per person who doesn't subscribe.

**Rationale:**

- The coach is the only part of Steady with a running cost, and the only part that needs a
  server. Charging exactly for it keeps the free app honest: it's the whole tracking app, not a
  demo.
- Paywalling local features (history, import, export, cravings) would cost nothing to give
  away and would make the free app feel held hostage.
- Verifying the signed transaction on the proxy fits the existing shape: the proxy already
  verifies App Attest, holds no accounts and stores no people's data (CLAUDE.md §12).

**Consequences:**

- **1.0's coach users get a longer free period (decided 2026-11-18).** **Two weeks free**
  (Jordan, 2026-11-18), twice the free week everyone else gets. It's one setting on the offer
  code in App Store Connect. Steady
  has no accounts, so the app recognises them by what's already on the phone: on the first 1.1.0
  launch, if `coach_sessions.json` holds any session, it sets a device-only flag once. A new
  install never has one. The paywall then offers the month through a StoreKit **offer code**
  (redeemed in Apple's own sheet, `presentCodeRedemptionSheet`), with the code kept in the build
  config, never in the repo. Accepted: a custom code can be passed on, and someone who installed
  1.0 but never used the coach doesn't get it. The 1.1.0 release notes say plainly that the
  coach becomes part of the subscription, and that people who used it get two weeks free. Confirm
  on a phone updated from 1.0 that its `coach_sessions.json` reads cleanly in 1.1.0 (#185).
- **App Privacy label** (update it and `docs/PRIVACY.md` before the build with the paywall goes
  to review; `docs/testflight.md` §6):
  - **Purchases → Purchase History**, not linked, not tracking. It covers what RevenueCat's SDK
    collects and the original transaction id the proxy keeps.
  - **Identifiers → User ID** for RevenueCat's random per-install ID, not linked, purpose App
    Functionality. RevenueCat's guidance says it needn't be declared; Apple's definition
    includes any "assigned user ID", so Steady declares it. Declaring a little more costs
    nothing visible.
  - **Device ID** is declared for the App Attest key id (settled 2026-11-17, `docs/testflight.md`
    §6; the label goes into App Store Connect just before 1.1.0 is submitted, since 1.0 collects
    nothing). It also covers the IDFV that RevenueCat's iOS SDK sends with every request,
    purpose App Functionality. Ask RevenueCat support what they use it for, and add Analytics
    if they say so.
  - `docs/PRIVACY.md` lists RevenueCat as a processor.
- **Terms of Use: Apple's standard EULA.** Apple requires a Terms of Use link for any
  auto-renewable subscription, on the paywall and in the App Store listing (3.1.2). It's about
  the subscription, not user content. The paywall and the listing link to
  <https://www.apple.com/legal/internet-services/itunes/dev/stdeula/>. Steady writes its own
  terms only when it needs them, such as for Android (which has no standard EULA).
- **Consent comes after subscribing.** The paywall sits before the coach consent screen, so
  nobody agrees to send data for a feature they haven't chosen (`docs/design/onboarding.md`).
- **TestFlight testers** buy in the sandbox, so they aren't charged. Test the lapsed state
  (past sessions readable, new ones blocked) with a sandbox subscription that expires.
- **The coach's typed failures** gain one for "not subscribed", next to
  `CoachConsentNotGivenFailure`, so the Coach tab and the nudge show the paywall instead of an
  error.
- **Proxy changes in `steady-backend`** (today's behavior would break promises to paying
  people): count chat per original transaction id instead of per App Attest key; a separate
  weekly bound for `weekly` and `summary`; give the count back when Anthropic fails; the
  global daily cap (1,000 a day) stops applying to verified subscribers and becomes an alert
  set well above subscribers × 15; and the `rate_limited` error says which limit was hit, so
  the app can tell "you've used today's messages" from "the coach is busy" (today both read
  as the person's own limit).
- **The kill switch is for emergencies only**, measured in hours. If the coach is off for more
  than about 48 hours, extend affected subscribers' renewal dates in App Store Connect (Apple
  allows it twice a calendar year, up to 90 days each).
- **API credit: auto-reload on, with a monthly spend limit in the Anthropic Console set well
  above expected cost.** With auto-reload off, an empty balance takes the coach down for every
  paying person. Adjust the limit once real spend is known.

**Alternatives considered:**

- **A free weekly check-in with paid chat:** rejected. The weekly session is several model
  calls a week for every person, the largest cost, and the core of what the coach is for.
- **A few free coach messages a month:** not now. It still means a server cost for people who
  never pay, and the free week already lets people try the coach.

---

## Android, if it ships, is local-only with no auth (2026-11-17)

**Status: a direction, not committed work.** Nothing is built and Android isn't scheduled.
This record settles the one question that would change the project's shape before anyone
starts: how an Android Steady stores and syncs data.

**Decision:**

1. An Android version keeps Steady's **no-auth model**: no user accounts, no sign-in and no
   server holding people's data. An Android Steady can't share data with an iPhone, an iPad or
   another Android device.
2. **Data lives on the phone.** The shared `DailyMetric` store on Android is local-only. Start
   with `FileDailyMetricRepository` (`daily_metrics_data`), which already implements the
   repository contract. Move to SQLite (for example drift) only if the file store gets slow.
   Cravings, coach transcripts and coach consent use the JSON files they already use on iOS.
3. **A replacement phone restores from Android Auto Backup**, the person's own Google backup,
   the way iOS restores from iCloud Backup. Steady runs no backup copy of its own. The
   user-triggered export (Settings → Export) stays the way to keep data beyond the device.
4. **Health comes from Health Connect.** Steps, active and resting energy, and calories eaten
   (where an app writes them there), behind the same `HealthKitRepository` interface as iOS.
   Watches such as Garmin reach Steady through their companion app writing to Health
   Connect, the way an Apple Watch reaches Apple Health. Health values are **read live, never
   stored** in Steady's store, as on iOS.
5. **The coach uses Play Integrity in place of App Attest.** Like App Attest, it proves a
   request comes from the genuine app on a real device, not who the person is, so it's still
   not auth. `steady-backend` gets a second verification path. The system prompt, the
   guardrails, the consent screen and the device-only transcripts stay the same.

**Why it came up:** a question about what an Android version would take. Most of the app ports
as it is: every feature's domain and presentation code, routing, the shadcn screens, the PDF
import (`pdfrx_engine` and `pdfium_flutter` support Android) and the file-backed stores.
**Sync is the exception.** CloudKit has no Android client, and every way to sync across
devices without it needs a server and accounts.

**Rationale:**

- No auth is a core property of Steady (CLAUDE.md §1, §12), not a gap. It's why there's no
  sign-in screen, no account deletion flow, no password reset and no database of people's
  health-adjacent data to secure. Cross-device sync on Android would bring all of that back
  for one platform.
- Local-only isn't new: it's how iOS already behaves when iCloud is signed out ("iCloud is
  optional: a banner, not a gate" below). The domain and presentation code already handle it.
- Since the Mac was parked ("The Mac is parked" below), Steady is a one-phone app. On iOS,
  CloudKit sync mostly carries data to a replacement phone, which Auto Backup covers on
  Android.

**Consequences:**

- **Sharing with an iPhone or iPad is out of scope.** Someone moving from iPhone to Android (or
  back) starts fresh, or brings their history through a future import of Steady's own JSON
  export. Not planned.
- **Auto Backup puts device files in the person's Google backup**, including cravings and coach
  transcripts. That matches the iOS stance that they're in the person's own iCloud Backup
  ("Craving support" below), and `docs/PRIVACY.md` will need an Android section saying so. The files can be left out
  with backup rules if that stance changes.
- **The `isIOS` gate becomes a phone check.** `appProviderOverridesFor(isIOS:)` turns on Health,
  cravings and the coach only on iOS. Android needs those too, with its own bindings for Health
  and attestation. The `account` feature's iCloud banner has nothing to show on Android, so it's
  bound to a "local-only" status or hidden.
- **The proxy gains Play Integrity verification:** a Google Cloud project and service
  account, its credentials in Vercel, and per-request token checks next to `src/attest/`. Play
  Integrity has no lasting key per install the way App Attest does, so the app makes its own
  random install id and includes it in what Play Integrity vouches for. The guardrail eval
  doesn't need a re-run for this, since the prompt doesn't change.
- **The paid coach on Android** follows "The coach is paid; everything on the phone is free"
  (above), with the same split, prices and limits (15 chat messages a day, the weekly coach
  check-in guaranteed):
  - **A purchase works only in the store it was made in.** With no accounts, a subscription
    bought on an iPhone can't unlock the coach on Android, or the other way round. The paywall
    and FAQ say so plainly; it isn't a reason to add accounts.
  - **The proxy's subscription check gets a Google Play implementation**, verifying the
    purchase token through Google's API, behind the same platform-neutral function as Apple's
    signed transaction. Daily limits count per Play purchase, as they count per original
    transaction id on iOS.
  - **Steady's own Terms of Use are needed.** Google Play has no equivalent of Apple's standard
    EULA, which iOS links to, so Android ships with terms Steady writes.
  - Google Play's subscription fee, trial rules and purchase-token API are from memory, not
    checked against Google's docs. Check them before building.
- **Android-specific copy:** "Apple Health" and "iCloud" in the screens, the consent text and
  PRIVACY.md. The Play Console needs a Data safety form and a Health Connect permissions
  declaration.
- **Notes/RAG (#85) needs another design on Android:** `RAGKitCore` uses Apple's
  `NLEmbedding`.
- **Unchanged:** iOS keeps CloudKit sync, and nothing on iOS changes because of this record.

**Alternatives considered:**

- *Sync through a backend with accounts* (Firebase, or a store behind `steady-backend` with
  Google or Apple sign-in). Rejected: it adds auth, account deletion and a server holding
  people's data, all to sync a one-phone app. It's the step CLAUDE.md §12 calls "a new
  decision, not a natural extension", and that decision is no.
- *Sync through the person's own Google Drive* (the app data folder), CloudKit's closest
  Android match. Not picked: it needs Google sign-in inside the app and a sync and conflict
  layer Steady would have to write, since Drive offers file storage, not record sync. Auto
  Backup already covers the phone-replacement case.
- *No Android version.* Still possible. This record only fixes the storage shape if one is
  built.

---

## Usage events for how things end (2026-12-27)

**Decision:** four more anonymous events, for three things the list couldn't answer:

- `purchase_not_finished`: `what` (buy, restore, code) and `reason`. Until now a failed payment looked the
  same as "Not now" (`paywall_closed`, not subscribed). `cancelled` means the person closed Apple's sheet;
  it isn't an error.
- `food_estimate_started` and `food_estimate_finished`: `photo` (yes/no), and how it ended (`result`). Only the
  final save was recorded, so an estimate that failed or was never checked was invisible.
- `notification_opened`: `kind`. Which notification brought someone back.

**What isn't counted:** an estimate iOS stopped in the background, which Steady sends again by itself (its real
ending is counted later); each failed Try again is counted. Answering a reminder with its lock-screen buttons
doesn't open Steady, so it isn't an open. Plans that couldn't be loaded aren't a purchase, so they aren't
here either.

**Where:** the subscription's controller and the estimate queue record their own, so nothing is lost when a
screen closes. A tap reaches Dart through `steady/notification_opens`, since the reminders' own channels only
kept answers. Labels only, no new App Privacy answer (`docs/testflight.md` §6).

---

## Usage events from App Store builds too (2026-11-17)

**Decision:** App Store installs send the same anonymous usage events as TestFlight builds,
on by default, with the switch in Settings → Usage sharing. Every event in
`AnalyticsEvent`, plus PostHog's lifecycle events, and nothing else: the six listed in the
record below, and onboarding's two (#161):

- `onboarding_source`: where the person heard about Steady, as a fixed code (`friend`,
  `instagram`, `reddit`, `appStore`, `tiktok`, `founder`, `other`), sent only when screen 3 is
  answered.
- `onboarding_exited`: the screen's fixed code (an `OnboardingStep`, or `unknown` when the
  stored answers couldn't be read) when someone leaves onboarding with "Not now". Not sent
  on finishing.
 This replaces the
TestFlight-only rule in the record below; everything else in it stands (the fixed list, no
session replay or person profiles, the runtime install check, the key at build time).

**Why:** 1.0 is live (2026-11-17), so the people whose habits matter are App Store users, not
the handful of friends on TestFlight. The questions in the record below are the same
questions. Onboarding (#161) also needs one more event, `onboarding_source` (where did you
hear about Steady), which is only useful from real installs.

**What changed in the code:** `PostHogAnalytics` sets PostHog up for any install whose source
is known (App Store, TestFlight or a debug build). An install whose source `steady/install`
can't read still sends nothing.

**Order, because the App Store listing is public:**

1. The App Privacy label in App Store Connect declares Usage Data (Product Interaction, Other
   Usage Data) and, to match the SDK's privacy manifest, Diagnostics (Crash Data): not
   linked to the person, not used for tracking, analytics only. This comes first. Since
   #156 merged, every build from `main` carries the manifest, even one built without a key.
2. A release build made with `POSTHOG_KEY` (`scripts/build-ios-ipa.sh`).
3. `docs/PRIVACY.md` and `docs/testflight.md`'s review answers say the same (this change).

**Not tracking.** Events carry a random per-install id, no person profile, no IDFA, nothing
combined with other companies' data, and nothing used for advertising, so App Tracking
Transparency doesn't apply.

**Considered:**

- *Ask first (opt-in).* Not for now: the events hold no Health values, cravings or text, and
  an opt-in prompt on first launch competes with the Health permission. Revisit for EU and
  UK users, where storing an install id can need consent; an onboarding screen (#161) is the
  natural place for that question.
- *Only `onboarding_source` from the App Store.* Rejected: once the label declares usage
  data, the other five events don't change it, and they answer the questions that decide
  what to build next.

---

## Usage events from TestFlight builds only (2026-10-31)

**Superseded in part (2026-11-17)** by "Usage events from App Store builds too", above:
App Store installs now send the same events. Everything below about keeping events out of the
App Store build describes how it was until then.

**Decision:** TestFlight builds send anonymous usage events to PostHog (cloud, free plan).
App Store installs sent nothing (until 2026-11-17). The events are a fixed list in `packages/shared/analytics`
(`AnalyticsEvent`), each a name plus labels, yes/nos or counts:

- `health_connected`, once per launch: whether the last seven days had any steps and any
  calories eaten.
- `check_in_logged`: the status only.
- `pdf_imported`: how many days, and whether it was the sample.
- `pdf_import_failed`: whether parse or save failed.
- `coach_availability`, once per launch: available, or the unavailable reason.
- `craving_flow_finished`: nothing else.
- PostHog's own lifecycle events (installed, opened, backgrounded).

There's a Settings switch to turn it off. Session replay, autocaptured taps, person
profiles, surveys, feature-flag preloading and push hooks are all off.

**Why:** Testers are friends who won't report everything. The questions that decide what to
build next are:

- Does the evening check-in stick past the first few days?
- Does Health actually connect?
- Is the PDF import still used now that Cal AI calories come from Health (#138)?
- What share of iPhones can run the coach?
- Does anyone finish the craving flow?

App Store Connect's own analytics can't answer those.

**How it stayed out of the App Store build (until 2026-11-17; now only an install whose
source can't be read sends nothing):**

- **Runtime check.** A TestFlight binary is the same file that's submitted for review, so the
  gate is checked at runtime: `steady/install` (`AppDelegate.swift`) reads StoreKit's
  `AppTransaction` environment (`sandbox` is TestFlight), with the `sandboxReceipt` receipt
  as a fallback. Anything else is `unknown`, which sends nothing.
- **Key at build time.** The PostHog key comes from `--dart-define=POSTHOG_KEY`
  (`scripts/build-ios-ipa.sh` reads it from the environment), never from the repo. Without it,
  nothing is set up at all.
- **Manual setup.** The SDK is set up by hand (`com.posthog.posthog.AUTO_INIT` is `false`).
  Events recorded before the install check answers wait for it and are dropped if sharing
  isn't on. `health_connected` and `coach_availability` aren't even computed unless it is.

**Why the event list lives in one shared file:** whatever can leave the phone has to be
readable in one place. App Store 5.1.3 limits sharing HealthKit-derived data with third
parties, and `docs/PRIVACY.md` promises no Health values, cravings or coach text leave the
iPhone. A count of imported days or a yes/no for "had steps" isn't a Health value; the step
count would be.

**Alternatives considered:**

- *Session replay*, rejected. Every screen shows Health values, cravings or coach text, and
  masking all text leaves grey boxes.
- *A build-time flag instead of the runtime check*, rejected. The flagged binary could be
  submitted to the App Store.
- *A `health_connected` event when the permission sheet closes*, rejected. HealthKit never
  says whether access was allowed, so it would count "Don't Allow" as connected.

**Before the App Store version sends anything (done 2026-11-17, in the record above):**

- The App Privacy label changes.
- `docs/PRIVACY.md` drops "TestFlight only".
- `docs/testflight.md`'s review answers ("no third-party SDKs or analytics") change.

**The SDK's privacy manifest.** The SDK is linked into every build, key or not, and never set
up on an App Store install. Its bundled `PrivacyInfo.xcprivacy` files still declare *Product
Interaction* and *Other Usage Data* (not linked, analytics), and crash data from
PLCrashReporter. App Store Connect reads those for any uploaded build. So a build with this
SDK isn't submitted for App Store review while the App Privacy label says "Data Not
Collected". Do one of these first:

- update the label to those not-linked types;
- submit an earlier build that doesn't have the SDK.

---

## The coach uses a hosted model (2026-10-30)

**Status (2026-11-06): built, deployed and evaluated; not yet on TestFlight.** The proxy is in
its own repo, `jnnabugwu/steady-backend` (#149), and the app talks to it through
`HostedCoachModel` (#151), signing with the App Attest client (#150), with the on-device
machinery removed (#152). The proxy is deployed (Production), the App ID has the App Attest
capability (#148), consent is built (#153), and the guardrail eval passes (#154). Still open:
a check on a physical iPhone, and the App Privacy answers (`docs/testflight.md` §6). The build
on TestFlight (1.0.0 (6)) still runs Apple Foundation Models. `docs/PRIVACY.md` and the Health
usage string already describe the hosted coach (#153) and reach testers with the first build
that has it. Tracking issue: "Hosted coach (Claude Opus 5.5
via Vercel proxy)" (#155).

**Decision:**

1. The coach (the 5-minute weekly session and chat) moves from on-device Apple Foundation
   Models to a **hosted model**: **Claude Opus 5.5** (`claude-opus-5-5`) through the Anthropic
   API.
2. **Hosted only.** The Foundation Models path (`MethodChannelCoachModel`,
   `app/ios/Runner/CoachChannel.swift`) is removed, not kept as a fallback.
3. The app never holds the API key. It talks to a **thin, stateless proxy** in its own repo,
   **`jnnabugwu/steady-backend`** (first planned as a `backend/` folder here; a separate repo
   deploys, versions and runs CI on its own), in TypeScript with Vercel Functions streaming
   responses and the official `@anthropic-ai/sdk`, deployed on **Vercel**. The proxy:
   - holds the Anthropic API key (a key from the Anthropic Console, paid from Jordan's API
     credits, about $100 a month; a Claude Max subscription doesn't cover API usage);
   - verifies **Apple App Attest** on every request. There are still no user accounts:
     App Attest proves a request comes from the genuine Steady app on a real Apple device, not
     who the person is. Attested public keys and assertion counters live in a small KV store
     (Upstash Redis, through the Vercel Marketplace);
   - **owns the system prompt and the guardrails.** `CoachInstructions` and the tests that
     assert each constraint move server-side, so a guardrail fix ships without App Review and
     a modified client can't change the prompt. The app sends only the session kind, the
     compact week context and the conversation;
   - caps cost: a per-device daily request limit, plus a monthly spend limit set in the
     Anthropic Console;
   - logs metadata only (status, token counts, latency), never request or response bodies;
   - streams the reply back to the app (server-sent events).
4. A **consent screen** before the first coach session, and a toggle in Settings → Coach to
   turn the coach off again. Without consent, nothing is sent and the rest of the app works the
   same.

**Why it came up:** outside product feedback on the coach, after the on-device version shipped
to TestFlight. The on-device model limits who can use the coach and how good it can be:

- **Reach.** Foundation Models needs an iPhone that supports Apple Intelligence, with it turned
  on, the model downloaded, and iOS 26. Many iPhones don't meet that, and on those the Coach tab
  only explains why it can't run.
- **Quality.** The on-device model is small. Holding it to the coach's guardrails (no calorie
  targets, weight goals or diets; the help line for a crisis) and to a useful, specific
  reflection on the week is the hardest part of the feature, and the model is the limit.
- **The 4,096-token window.** The instructions, the week's data, every prompt and every reply
  share it. A whole layer of `coach_domain` exists only to live inside it: a token estimate, a
  budget per turn, summarising older turns into a fresh session, and a heuristic to guess
  whether a reply was cut off ("Keep going"), since Foundation Models reports no stop reason.
  The 5-minute weekly session was sized partly to fit it.

**Rationale:**

- A hosted frontier model follows long, specific instructions (the guardrails, the weekly
  topics, the no-shame rules) far more reliably, and it has the context to hold a whole session
  plus its data without summarising itself.
- It runs on any supported iPhone with a network connection, so every tester gets the coach.
  The app's iOS floor doesn't change.
- Owning the prompt on the server is a real gain on its own: today a guardrail fix needs a new
  build and App Review, and the instructions ship inside the app.
- The proxy is deliberately thin. It stores nothing about the person, so it doesn't change
  Steady's storage story: transcripts and summaries are still stored only on the iPhone
  (CLAUDE.md §7, §11), and nothing new goes to iCloud.
- Hosted only, not hybrid: two model paths means two sets of prompts, failures, tests and
  privacy copy for one feature, and the on-device one is the weaker path on every axis except
  "nothing leaves the phone". The consent screen covers the person who doesn't want their data
  sent: they say no, and the coach stays off.

**Consequences:**

- **Privacy changes (the biggest part).** A coach session now sends the conversation's data to
  Steady's proxy and on to Anthropic, for the reply only: the week's check-in statuses,
  calories eaten (from Apple Health or a Cal AI import), steps and active/resting energy from
  Apple Health, the week's craving check-ins (count and time of day; in the weekly session also
  what was behind them), and what the person types. Weight isn't sent; the coach doesn't read it.
  - **Storage is unchanged.** Transcripts and summaries are still stored only on the iPhone, in
    the device-only `coach_sessions.json`. The data export is unchanged. The proxy keeps no
    request or response bodies.
  - **5.1.3(ii) still holds:** nothing goes to Steady's CloudKit container or any other iCloud
    storage.
  - **5.1.2 applies now:** sending personal data to a third-party AI has to be disclosed, with
    the person's explicit permission before anything is shared. Hence the consent screen, and
    PRIVACY.md naming Anthropic and what's sent.
  - **5.1.3(i):** health data may be used only for health management, never for advertising or
    data mining. The coach uses it only to write the reply.
  - The App Privacy answers change from "no data collected" to declaring Health & Fitness (used
    for app functionality, not linked to identity, not used for tracking), depending on
    Anthropic's retention terms. The App Review notes, the App Store description ("nothing
    leaves your phone") and `NSHealthShareUsageDescription` ("These stay on this iPhone") all
    need rewording.
  - **Anthropic's API data terms (retention, training use, zero data retention eligibility)
    are an open item.** They must be checked against Anthropic's current published terms
    before shipping, and the consent copy and PRIVACY.md state them only once confirmed. This
    record deliberately states no retention period or training terms.
- **Steady now has a backend** (CLAUDE.md §12), in `jnnabugwu/steady-backend`. It's one
  stateless proxy for one feature, with no database of people's data, no accounts and no sync
  role. Everything else stays on-device or
  in the person's own iCloud.
- **`coach_domain` sheds the 4,096-token machinery:** `CoachContextBudget`, `CoachConversation`'s
  move to a fresh session and its carried summary, `estimateCoachTokens`,
  `CoachInstructions.contextSummary`, the `CoachKeepGoing` cut-off heuristic (the API reports
  `stop_reason: "max_tokens"`), `CoachModelInfo.contextSize` and
  `CoachReplySnapshot.outputTokens`, and the Apple Intelligence availability failures. What
  stays: the week context (`BuildCoachWeekContext`, `formatCoachWeek`), the weekly topics and
  the 4-of-7 readiness rule, the nudge, the stored end summary, the transcript store and the
  export.
- **`CoachModel` changes shape.** Today it's session-stateful (the native side holds the
  transcript) and the client passes the instruction text into `startSession`. With a stateless
  proxy that owns the prompts, the app sends the session kind and the whole conversation on
  every turn instead. The interface change is small, but it's a change, not just a new
  implementation.
- **Availability** is no longer "an iPhone with Apple Intelligence". The coach needs a network
  connection and consent. New typed failures: offline, consent not given, rate limited, server
  error, and a refusal. The help-line copy that showed on Apple's guardrail stop now shows on a
  refusal.
- **Cost is real and has a ceiling:** the per-device daily limit and the Console spend limit.
  A runaway client or a leaked attestation can't spend more than the Console limit.
- **Deliberately unchanged:** the Mac stays parked (no Mac coach); cravings stay device-only
  for storage; the coach stays iPhone-only in the app (`appProviderOverridesFor(isIOS: true)`).
  Journal-note retrieval (#85) would now feed a hosted prompt, so the retrieved notes become
  part of what's sent; that's noted on #85, not redesigned here.

**Alternatives considered:**

- *Keep the coach on-device (Foundation Models).* Nothing leaves the phone, no cost and no
  server. Rejected: many iPhones can't run it, the small model is the limit on both
  guardrail reliability and usefulness, and the 4,096-token window shapes the whole feature.
- *Hybrid: hosted, with on-device as a fallback* (offline, or for people who decline consent).
  Rejected: two model paths with different prompts, failure types, tests and privacy copy, for
  a fallback many iPhones can't run anyway. Someone who declines consent gets no coach, and
  that's said plainly.
- *Gemini or GPT through the same proxy.* The proxy design would be the same. Not picked:
  Claude Opus 5.5 is Jordan's choice of model, and Jordan already has Anthropic API credits.
  The proxy keeps the provider behind one server-side seam, so this stays reversible.
- *A self-hosted open model* (for example on a GPU host). Rejected for now: running and paying
  for inference infrastructure for a small TestFlight audience, with a weaker model and no
  better privacy story than a provider's API terms.

---

## The Mac is parked (2026-10-27)

**Decision:** Steady is scoped, built and shipped as an iPhone app. The macOS target stays in
the repo as it is, but it isn't released, and new features don't need a Mac code path, a Mac
caveat or Mac copy.

**Why:**

- The Mac was there for the coach, as a sit-down session. The coach moved to the iPhone
  ("The coach runs on the iPhone" below), so that reason is gone.
- What's left on the Mac is check-ins, the PDF import and a Week view with calories eaten
  from PDFs only. No steps, burned energy, cravings or coach ("Health data stays on the
  iPhone", "Craving support" below).
- No tester has it. Releases are iOS only (`docs/ios_release.md`), and CI
  doesn't build the macOS target.
- It still cost something on every iPhone-only feature: a "nothing on the Mac" branch in
  cravings, Health and the coach, and caveats like the one #138 nearly shipped, where an
  import-screen line saying the PDF isn't needed once Cal AI writes to Apple Health would
  have left the Mac with no calories eaten.

**Consequences:**

- Existing Mac code stays (the macOS runner, its account channel in `MainFlutterWindow`,
  `appProviderOverridesFor(isIOS: false)`). No cleanup pass. Nothing builds it, so it may
  stop compiling; that's accepted.
- #97 (iPhone→Mac handoff of Health context) is closed.
- The PDF import stays, as the fallback for anyone whose calories aren't in Apple Health, not
  as the Mac's source.
- CloudKit sync stays on. With one device it mostly carries data to a replacement iPhone,
  which the user's iCloud Backup also does; whether it still earns its keep is a separate
  question, not decided here.
- `CLAUDE.md` and the product overview still describe two platform targets in many places.
  They're corrected as each section is next touched, not in one pass.

**Unparking** means re-checking each iPhone-only feature's Mac story (Health, cravings, the
coach, #138's calories from Apple Health). The likely shapes are a check-in companion or a
Mac chat without Health data.

---

## The coach runs on the iPhone (2026-10-24)

> **Partly superseded (2026-10-30)** by "The coach uses a hosted model" above. The coach stays
> on the iPhone, and its transcripts stay device-only. What's superseded is the model: Apple
> Foundation Models on-device is being replaced by Claude Opus 5.5 through Steady's proxy, so
> the availability rules, the 4,096-token window and the "nothing leaves the iPhone" points
> below describe the current build, not the plan. Kept as written for the history.

**Decision:** The coach (the 5-minute weekly session and chat) runs on the iPhone, with
Apple Foundation Models on-device. This replaces "the coach is macOS-only" (CLAUDE.md §11,
product overview §6). The Mac has no coach.

**Why:**

- The coach's context is iPhone-only. Steps and burned energy come from HealthKit, which is
  unavailable on the Mac and can't be synced through iCloud ("Health data stays on the
  iPhone" below). Craving check-ins are device-only ("Craving support" below). A Mac coach
  would see calories eaten and check-ins only, which drops the step-consistency thread the
  Friday session is built around (product overview §6).
- The only way to give a Mac coach that data was a direct iPhone→Mac local handoff (#97),
  with open questions about pairing, what happens when the phone isn't nearby, and App
  Review.
- Foundation Models runs on iPhones that support Apple Intelligence, so the model is
  available where the data already is.
- The weekly session is about 5 minutes, not the original 15 (decided 2026-10-25). It's on
  the phone now, and the on-device model's context (4,096 tokens on iOS 26, for the
  instructions, the week's data and the whole conversation) fits a short, structured
  session; a 15-minute one would have to summarise itself partway and lose early detail.

**Consequences:**

- Coach transcripts and session summaries stay on the iPhone, in a device-only store like
  cravings: part of the phone's own iCloud Backup, never in Steady's CloudKit store. They
  quote Health values and cravings, so syncing them would be storing health information in
  iCloud (5.1.3(ii)). Coach sessions therefore add no CloudKit record type and don't gate the
  production schema deploy (#88).
- There's no session history on the Mac. Deleting the app deletes the transcripts, as with
  cravings.
- Availability is checked at runtime (an iPhone that supports Apple Intelligence, with it
  on and the model ready). On other iPhones the coach says why it's unavailable; the app's
  iOS floor isn't raised.
- The Mac gets no coach code path, the same way it has no HealthKit one: the coach
  providers are bound only for iOS in `appProviderOverridesFor`.
- The nudge card offers "Talk now" where the model is available. There's no "Continue on
  Mac".
- Journal-note retrieval (#85) feeds the iPhone coach, so `RAGKitCore` has to build for iOS.
- #97 (the handoff) is no longer needed for the coach.

**Alternatives considered:**

- *Keep the coach Mac-only and accept that it can't see Health data or cravings.* Rejected:
  the Friday session's step thread, and any craving reflection, would have nothing to work
  with.
- *Mac coach plus the iPhone→Mac handoff (#97).* Rejected for now: a pairing and networking
  feature, plus an App Review question, just to move the data to where the model runs.
- *Run it on both.* A Mac chat without Health data or cravings stays a possible later
  addition, not planned.

---

## Craving support: iPhone, guided, device-only (2026-10-23)

**Decision:** Craving support ships on the iPhone only, as a short guided flow with no AI in
the moment: "Having a craving?" → strength 1–5 → what's behind it (optional: hungry, bored,
stressed, tired, habit / saw it, not sure) → an offered, never imposed, 75-second guided
imagery minute → "Still want it?" (a second rating, then Having it / It passed / Not sure,
each with an equally neutral line). Picking "hungry" ends the flow at "Sounds like you might
actually be hungry. Eating something is a good call." Each finished check-in is stored **only
on that iPhone**, in a JSON file in the app's support directory (`cravings_data`'s
`FileCravingRepository`), never in SwiftData/CloudKit. In-app only: no notifications. Home
shows a gentle weekly line ("3 cravings this week, mostly in the evening"); Settings has
"Delete craving history" and a static pointer to ANAD's helpline.

**Why:**

- **The research** (`docs/research/craving_support.md`): a short visual task is the
  best-supported in-the-moment technique (moderate lab evidence), hunger should never be
  waited out, and success/failure framing, resisted counts and streaks make eating worse and
  add eating-disorder risk. The flow, its copy and its stored fields follow §4 and §6 there.
- **App Store 5.1.3(ii)**: craving events with an intensity and a reason like "stressed" read
  as health data, and apps "may not store personal health information in iCloud". Keeping
  them on the device avoids widening the open 5.1.3 risk Steady already has for calories and
  check-ins ("Health data stays on the iPhone" below). A separate store from day one also
  means no CloudKit schema to migrate if this changes (production schema is additive-only).
- **Speed**: a craving is a moment on the phone. A one-tap entry on home, one question per
  screen and no AI round-trip keep it under two minutes.

**Consequences:**

- The Mac review (and the coach that runs there) can't see cravings until the iPhone→Mac
  local handoff (#97) exists. Steady puts nothing in iCloud storage in the meantime.
- Craving data isn't in the data export in v1, and deleting the app deletes it from the
  iPhone. Like any app's local files it is part of the person's own iOS device backup
  (iCloud Backup, if on). **Decided (2026-10-23): keep it in backups** so a restored phone
  keeps its history, and say so plainly in Settings and PRIVACY.md. The alternative,
  excluding the file from backups with a native flag, was rejected: the history would be
  lost on a new or restored phone. Device backups are made by iOS for the whole device, not
  an iCloud store the app writes to, so this reads as outside 5.1.3(ii); still a question
  for the App Review consultation.
- `cravingSupportAvailableProvider` and `cravingRepositoryProvider` are bound only by
  `appProviderOverridesFor(isIOS: true)`. On macOS the home entry point and Settings card
  render nothing and `/craving` redirects home.

**Alternatives considered (all rejected for v1):**

- *An AI chat in the moment* (Foundation Models). The coach is macOS-only (CLAUDE.md §11), a
  live model can drift into calorie or diet advice (the NEDA "Tessa" failure the research
  cites), and a chat is slower than tapping through four questions.
- *A puzzle game* as the visual task. Similar evidence to guided imagery, much more to build
  and tune, and a game invites "winning" framing. Guided imagery needs no game.
- *A "check back in a bit?" notification* after the minute. The research rates the timing
  evidence weak, unrequested craving notifications are on its "don't" list, and Steady just
  dropped its only other notification ("No end-of-day reminder" below). "Not sure" says "You
  can check back in anytime" instead.

---

## No end-of-day reminder (2026-10-23)

**Superseded (2026-12-02)** by "A check-in reminder you answer from the lock screen" (above):
an opt-in evening notification that is the check-in itself. The reasons below are why it's
opt-in and answers on the notification, rather than a reminder to go and log.

**Decision:** Steady sends no end-of-day reminder. The planned 10pm local notification (fired
only if nothing was logged that day, cancelled on check-in) is dropped, not deferred.

**Why:**

- Food logging happens in Cal AI, and Cal AI has its own reminders. A second nudge from Steady
  about the same habit adds noise without adding value.
- Notification noise is a cost of its own: every extra notification trains the user to ignore
  the ones that matter.
- Jordan's experience shipping notifications in other apps: a reminder is easy to add and hard
  to make worth its interruption, and this one wasn't.

**Consequences:**

- The `notifications` feature (`notifications_domain`, `notifications_data`) is removed. It
  only ever held an in-memory placeholder scheduler, so no user-facing behavior changes.
- `notificationSchedulerProvider` is gone from `app/lib/providers.dart`, and `CheckInRoute`
  no longer cancels anything on completion: it passes a no-op `onCheckInCompleted`, and the
  check-in screen stays up showing the logged status.
- Typed routes stay required (CLAUDE.md §1, §5). `CheckInRoute` keeps its date-only codec and
  the malformed-date redirect, because links into a specific day (a share card, a future
  widget or shortcut) still need them.

**Alternatives:**

- **In-app nudge card on the check-in screen**, already planned with the coach (CLAUDE.md
  §11: "Talk now" on macOS, "Continue on Mac" on iOS). Not an alternative to build instead so
  much as the prompt that remains: it only shows when the user is already in the app.
- **Keep the 10pm local notification** (the previous plan). Rejected for the reasons above.

---

## iCloud is optional: a banner, not a gate (2026-10-23)

**Decision:** Steady never blocks when the device isn't signed into iCloud. The `/sign-in`
route, `SignInModule` and the router's account redirect are gone. When the iCloud account
status is `noAccount`, `restricted` or `temporarilyUnavailable` (`AccountStatus.blocksSync`),
the home screen shows a dismissible banner: "Not signed into iCloud. Your data stays on this
device and won't sync to your other devices." (the first sentence names the actual cause for
`restricted` and `temporarilyUnavailable`), with "Open Settings". Dismissing hides it for the
rest of the session; it comes back on the next launch if iCloud still isn't syncing. It isn't
shown for `available`, `notConfigured` or `couldNotDetermine`.

**Why:**

- App Review guideline 5.1.1(v) pushes back on apps that gate core features behind sign-in
  when the features don't need an account.
- A review device that isn't signed into iCloud would have seen only the sign-in screen, so
  the reviewer couldn't review the app.
- Nothing technical needs the gate. SwiftData works locally without iCloud; CloudKit
  mirroring just doesn't sync until there's an account.

**Consequences:**

- Data created while signed out stays on the device until the user signs in. Then
  `NSPersistentCloudKitContainer` (under SwiftData) uploads it to the user's private
  database.
- Account switching (signing out, or into a different Apple Account) is handled by
  `NSPersistentCloudKitContainer` itself; Steady adds no logic for it.
- The account status is still read from the `steady/account` channel and re-checked on every
  return to the foreground, so the banner disappears after the user signs in from Settings.
- Until a signed-out user signs in, losing the device loses the data. The data export
  (Settings) is the mitigation, as for account loss (CLAUDE.md §7).

**Alternatives:**

- **Hard gate: iCloud sign-in required, no local-only fallback** (the previous decision,
  CLAUDE.md §7 until 2026-10-23). Superseded for the App Review reasons above. Its worry, that
  a local-only mode would bring back session/auth complexity, didn't hold: local-only is just
  SwiftData without sync, with no extra code path.

---

## Health data stays on the iPhone (App Store 5.1.3) (2026-10-23)

**Decision:** Apple Health values (steps, active energy, basal energy) are read live from
HealthKit on the iPhone and shown there. They are never written to Steady's CloudKit/iCloud
store. The Mac shows calories eaten (from Cal AI PDFs) and check-ins only, and the coach
(macOS) runs without Health data for now.

**Why:**

- App Store Review Guideline 5.1.3(ii): "Apps may not write false or inaccurate data into
  HealthKit or any other medical research or health management apps, and may not store
  personal health information in iCloud." Syncing Health-sourced steps and energy through
  the CloudKit private database is storing them in iCloud.
- The Mac has no Health data to read anyway. `HKHealthStore.isHealthDataAvailable()` returns
  false on macOS 26.6.2 (checked), and Apple's documentation says Mac-class platforms can't
  read or write HealthKit data. The earlier plan (CLAUDE.md §1) assumed HealthKit was native
  on macOS 26; it isn't usable there.

**Consequences:**

- The Mac, and the coach that runs there, have no Health data. Burned energy and steps appear
  only on the iPhone.
- `DailyMetric`'s Health fields (`caloriesBurnedActive`, `caloriesBurnedBasal`, `steps`) stay
  in the `DailyMetricRecord` CloudKit schema. CloudKit's production schema is additive-only, so
  a field removed now could never be re-added under the same name if this decision is
  reversed (for example, by the iPhone→Mac handoff).
  Apple Health values aren't written to them in the synced store.
- HealthKit is an iOS-only platform choice in `appProviderOverrides` (CLAUDE.md §9); macOS
  gets no HealthKit datasource.
- The privacy policy (`docs/PRIVACY.md`) says Health data is never stored in iCloud.

**Alternatives considered:**

- *Sync Health values through CloudKit,* so the Mac and the coach see them. Rejected: it's
  what 5.1.3(ii) prohibits.
- *A direct iPhone→Mac local handoff of Health context* for the coach, with nothing stored in
  iCloud. Deferred (#97).
- *Run the coach on the iPhone,* where Health data is available. Adopted 2026-10-24: see
  "The coach runs on the iPhone" above.

**Open risk:** App Review may read "personal health information" broadly enough to include
calories eaten and check-ins, which do sync through CloudKit. The early external TestFlight
build's Beta App Review (#98) is an **early signal, not a clearance**: it is usually lighter
than full App Store review, so a pass means "not rejected yet". Full App Store review is the
real check, and an App Review consultation (Apple's "Meet with Apple" sessions) is a way to
ask before building more on this. If Apple flags 5.1.3 at either review, record the
reviewer's exact wording; those fields would then need the same treatment as the Health
values.

---

## Today is a landscape, with no cards (2026-12-27)

**Decision:** Today opens on one scene (#492): sky, a hill, the ground, this week's boulders and Charles standing
on it. The answers to tonight's question are always out, right under it. Everything below is plain rows and
links with space between, no boxes.

**Why:** the screen was a stack of cards of equal weight, and the check-in, the reason to open Steady in the
evening, was a tap on a stone people had to be told about.

**What left Today:** the greeting, the counts ("4 went well"), the calories beside the stack, the legend, Charles's
sign-off, and "Share last week". Calories eaten are a row below; "Share last week" is on the recap, which last
week's stack on the far hill opens on Friday and Saturday. The daily quote stays.

**A new week starts empty.** Friday has bare ground and one dashed place, and says so. Nothing to share is no
Share link. The promise can be kept from last week in one tap.

**Words before pictures.** On a short screen or with large text the boulders get smaller, never the words.

**`GlassCard` stays in the code.** Inside `SteadyFlatSections` it draws no box, so each feature's section works on
Today and on a screen that still has cards, without a second version of it.

**Alternative considered:** keeping the picker behind tonight's stone. Rejected: it hid the one thing to do.

---

## The tab bar is flat, and the tabs swipe (2026-12-27)

**Decision:** the floating glass bar becomes a flat one (#502): edge to edge on the page's ground, a thin line on
top, bigger labels, and the + as a pill inside it. Today's and Groups' icons are stacks of stones. Jordan picked it
from both, side by side.

**Why:** Today, Week and Groups have no cards since #494, so the bar was the last big box floating over them, and
words were cut off behind its rounded edge.

**A sideways swipe moves between the tabs.** The page follows the finger, but the next tab only comes in once it's
let go: drawing it earlier would mean loading Week and Groups before anyone opens them. It works only from a tab's
own page, so it never competes with swiping back from a check-in.

**Labels grow up to 1.3 times** with the person's text size, since three of them and the + share a row.

---

## Week, Groups and the sheets are landscapes too (2026-12-27)

**Decision:** the same sky, ground and boulders as Today, with no cards, on the Week tab, a group's week, the wave
sheet and the + sheet (#493).

**Week says each day in words** beside its boulder, so size is never the only sign. The week's averages are rows
under it, and earlier weeks are small stacks.

**The day-by-day list moved behind "See every day".** It's the longest part of the tab and the least opened from
the top; nothing in it was removed.

**A group stands three to a shelf.** The mock had up to six people. A group can have eight, so seven and eight add
a third shelf: a row of four was too narrow for names. The order stays you first, then by when people joined.

**The scene goes before the words do.** On a short screen or with large text the sheets drop their landscape and
keep every button.

**The + sheet's last four choices are rows,** not squares with cartoon icons: they're the smaller half of the
sheet, and the squares outweighed "Add food".

---

## A day is a grey boulder, and its size says how it went (2026-12-27)

**Decision:** the cairn's smooth teal bars become uneven grey boulders (#491), drawn in code in both
looks. Partly is a smaller boulder; "Not today" is smaller still and darker, and still a boulder.
Tonight's is a dashed outline until it's answered, then a slightly different grey. An earlier day with
no answer has no boulder, only a faint place, where it used to have the same dashed outline as tonight.

**Why:** the stones looked like progress bars. Rock is what a cairn is made of, and size reads at a
glance without a color that could look like praise or blame.

**The shape comes from the date,** through a small random number generator of our own, not `dart:math`'s,
which may change between Dart versions. The same day is the same boulder on every launch and iPhone, and a
test holds the numbers still.

**Boulders settle.** A smaller one takes a shorter row, so nothing floats, and the letters and calories
move with their day. The stack's box keeps one height (188, was 123), so Today's card is about 58 points
taller and never jumps.

**Friends have a stone color each** (moss, clay, slate blue, ochre, heather, rose, blue-green), by their
place in the group; your own is plain grey, the same boulders as on Today. The first version was a faint
tint of grey, which was hard to tell apart and repeated after five people. Jordan picked these on 2026-12-27
over brighter ones, which stopped looking like rock. There are seven, for the seven friends a full group has.
The color says who it is, never how a day went.

**Left alone:** Charles's three stones, his stickers and the app icon keep their colors. They're him, not
a day.

---

## Light by day, dark from 6 PM (2026-12-27)

**Decision:** Steady is light from 6:00 AM and dark from 6:00 PM, on the clock where the person is, on by
default (#489). While it's on, the time decides even on an iPhone set to dark all day, so after the
update those people see a light app until 6:00 PM. Settings → Appearance turns it off, for Match iPhone
(what it starts on), Light or Dark.

**The change fades over a second.** Any slower and text is hard to read halfway through. It's at once with
Reduce Motion on, and when Steady was away at 6:00. Every color fades, not a picture of the screen, so
scrolling and typing carry on.

**A camera screen holds it.** Snap a photo and Dance with Charles keep the look they opened in until they
close.

**The clock is read again every 15 minutes** and on every return to Steady, since a new time zone moves
6 PM without telling the app.

**The launch screen can't follow the time.** iOS draws it before Steady runs, so it follows the iPhone's
own setting instead of always being dark. Someone whose iPhone is dark all day sees a dark launch screen,
then a light app, until 6:00 PM.

---

## Light and dark are two palettes, and pictures stay dark (2026-12-27)

**Decision:** every color a screen uses has a dark and a light value (#488). The light ones come from
the "in the light" mockups: white cards on a pale ground, ink where dark mode has faint white, deeper
metric colors, and one teal for text and buttons with white on it. The check-in stones run the other
way in light: the quieter the day, the paler the stone.

**Pictures people share stay dark** whatever the app is showing: the Story card, the week card, and
the camera for Dance with Charles. A shared picture looks the same whoever made it and whenever.
Charles, the cartoons and the stickers keep their own colors in both.

**Contrast is a test, not a promise.** Text is held to 4.5:1 on every surface it sits on, in both. That
found one failure in the dark colors people have now: the red of "Delete" was about 3.9:1 on a card, so
it's lighter (#B05C5C to #CB7A7A).

**Two shadcn buttons needed help in light.** It draws a disabled primary button in the muted text color,
which looked ready to tap, and a delete button as white on half-strength red, which couldn't be read.
`SteadyAppearance` themes both, in light only.

## Corners are 4, 8, 16 or 32 (2026-12-26)

**Decision:** every corner in the app is one of four sizes, `SteadyRadii.xs` to `lg` (#490). Cards
go 28 → 32, metric tiles 22 → 16, check-in options 20 → 16, chat bubbles 18/6 → 16/8, legend
swatches 5 → 4. Buttons and chips are 32, which looks the same at their height. It replaces the
radii in "Pass 02: Native Glass", below.

**Why:** the app had 28, 22, 20, 18, 6 and 5 as tokens, and another dozen numbers written into
screens. With four sizes there's nothing to pick by eye. A corner inside another corner is a step
smaller.

**shadcn's own corners.** They come from one multiplier, and on a phone `ShadcnApp` multiplies it
by 1.25 (`AdaptiveScaling.mobile`), which the earlier reasoning missed: dialogs were showing 55,
not 44. The theme is now set so that a phone ends at 2: `radiusXs`, `Sm` and `Lg` are 8, 16 and
32. Buttons and one-line text fields read `radiusMd`, 24, still a full pill up to 48px tall. Two
things would show an off-scale corner, so they set their own: text fields with several lines
(`SteadyRadii.textArea`), and dialogs, through `SteadyAlertDialog`, since shadcn's `AlertDialog`
takes its corners from the theme only.

**Not on the scale:** circles, and shapes drawn by hand (stones, Charles, the cartoons).

---

## Pass 02: Native Glass (2026-10-23)

**Decision:** the design tokens move to Pass 02, the "Native Glass" direction (design canvas
artboards "A · Native Glass" and "A2 · Native Glass, stacked week"). The palette stays;
shape, type and surfaces change. In `packages/shared/ui_kit`:

- **Glass surfaces.** Cards and metric tiles use a translucent white fill
  (`SteadyColors.glassFill`, `rgba(255,255,255,0.045)`), a 1px `glassBorder` (0.08) and a 1px
  inner top highlight (`glassHighlight`, 0.06). The coach card swaps white glass for the teal
  tint: `coachCardFill` = `accentTealTint(0.10)`, `coachCardBorder` = `accentTealTint(0.28)`.
  Controls and the floating tab bar get `glassControlFill`, `glassControlBorder` and
  `tabBarFill`. `SteadyCard` now renders the glass card, highlight included (a foreground
  painter, since Flutter has no inset shadow).
- **Radii.** `SteadyRadii.card` 18 → 28; new `tile` 22, `option` 20, `pill` 22, `tabBar` 32.
  Pass 01's `control` (13) is gone; its one caller, `MetricAccentChip`, now uses `pill`.
- **Type.** Screen title (`headline`) 34 / w700 / -0.8; `cardTitle` 20 / w600 / -0.3; new
  `metricValue` 21 / w600 / -0.4 with tabular figures; new `eyebrow` 11 / w600 / 0.12em;
  `body` line height 1.55 → 1.5. `label` stays as an alias of `eyebrow`, so feature code
  compiles unchanged.
- **Contrast fix.** `textMuted` `#6A7472` → `#7E8886`. The old value was 4.07:1 on
  `bgScreen` and 3.73:1 on a glass card, failing WCAG AA (4.5:1) for the 11–13px labels and
  eyebrows it colours. The new one is 5.37:1 on `bgScreen`, 4.93:1 on a glass card and 4.91:1
  on `bgCard`. `ui_kit/test/design_tokens_test.dart` pins these numbers.
- **shadcn radius multiplier.** `steadyTheme.radius` 1.125 → `22/12` (≈ 1.833). shadcn derives
  every component radius from one multiplier (`radiusMd` = r × 12, `radiusXl` = r × 20, ...),
  and Pass 02's radii (20, 22, 28, 32) aren't one scale, so one component has to win. Buttons
  win: they're the shadcn component the feature screens use most (Primary, Outline, Ghost), and
  `radiusMd` = 22 makes every one a full pill, which is Pass 02's button shape. Cards don't
  need the multiplier because `SteadyCard` passes `SteadyRadii.card` explicitly, and no
  feature uses a bare shadcn `Card`. Side effects, accepted: dialogs (`radiusXxl`) 44, Select
  popups (`radiusLg`) 29.3, text fields pill-shaped, checkboxes (`radiusSm`) 14.7; none of the
  last two are used yet. Pass 01's comment assumed cards read `radiusLg`; they read
  `radiusXl`.

**Why it came up:** Pass 01 shipped as flat opaque cards with 18px corners, and `text.muted`
labels were measurably below AA. The Pass 02 design canvas ("Steady Redesign") explored three UI
directions; Native Glass was picked, with the stacked-week ("cairn") variant A2 for the week
card.

**Rationale:** Native Glass follows the platform's own look (translucent layers, large rounded
corners, pill buttons, a floating tab bar) without changing the colours the rest of the product
already relies on: the status ladder stays single-hue and the metric colours stay the same.
Keeping the palette also kept this ticket to `ui_kit`: feature screens pick up the new look
through the tokens, with no code change.

**Alternatives considered:**

- *B · Ledger* and *C · Soft Bento*, the canvas's other two directions. Not picked: Native
  Glass looks better, and it's the more ambitious build, which was itself a reason to pick it
  (the challenge of doing glass well, translucent surfaces that stay fast and readable, was
  wanted).
- *A radius multiplier of 1.4,* which makes `radiusXl` = 28 (bare cards on the card radius) and
  `radiusLg` ≈ 22. Rejected: buttons land on 16.8, which isn't a pill at shadcn's default 38px
  button height or at Pass 02's 44px, and cards already get their radius from `SteadyCard`.
- *Deprecating `SteadyType.label` and `SteadyRadii.control`.* `control` had no caller outside
  `ui_kit`, so it was removed. `label` has many feature callers, and `@Deprecated` would add an
  analyzer info to each; it stays as a plain alias until the screen-rebuild tickets move them
  to `eyebrow`.

---

## Feature screens are shadcn-only (2026-10-22)

**Decision:** feature screens are built from `shadcn_flutter` and `ui_kit` widgets only, never
Material. No feature or app `lib/` file imports `package:flutter/material.dart`. `main.dart`'s
`ShadcnApp.router` adds no Material localizations delegate, and `CheckInModule` uses shadcn
`Scaffold` + `AppBar`, `SteadyCard`, `OutlineButton` and `LoggingStatusIndicator`.

**Why it came up:** W7 put the first feature screen, `CheckInModule` (then built from Material
`Scaffold`, `AppBar` and `TextButton`), inside `ShadcnApp.router`. It failed with "No
MaterialLocalizations found", so `main.dart` added `DefaultMaterialLocalizations.delegate`. Even
then, Material screens got no Steady tokens: `steadyTheme` is a shadcn `ThemeData`, and Material
widgets don't read it, so they fell back to Flutter's default Material theme.

**Rationale:** the design system already lives in shadcn (`steadyTheme`) and `ui_kit`. Building
screens from the same widgets means every screen gets the tokens with no second theme to keep in
sync, and the shell needs no Material ancestors.

**Alternative considered:** keep Material feature screens and add a Material theme built from the
same tokens (or switch the shell to `MaterialShadcnApp` from `package:shadcn_flutter_material`,
which layers Material's theme, localizations and ancestors on top of `ShadcnApp`). Rejected: two themes describing one
design, plus Material ancestors the shell otherwise doesn't need.

**Constructor style, decided the same day:** classic `const ClassName(...)` constructors, not
`const new(...)`. The `unnecessary_type_name_in_constructor` lint is disabled in every package's
`analysis_options.yaml`.

---

## Sharing is share cards, not live data (2026-10-22)

**Decision:** Steady opens to friends (US, Apple-only) as one copy per person: each installs it
via TestFlight and keeps their data in their own iCloud private database, exactly as the
single-user design already works. "Sharing" means **share cards**: Steady renders a card
(`RenderRepaintBoundary.toImage` → PNG) and hands it to the system share sheet via `share_plus`,
which reaches Messages, Instagram, WhatsApp, Photos. The default card shows check-in statuses;
calories and steps are opt-in per share. Live in-app sharing between users is deferred.

**Why it came up:** opening the app to multiple people raised whether friends should see each
other's data. Research showed live sharing needs CloudKit's shared database, which SwiftData
doesn't support.

**Rationale:** share cards need no schema, no CloudKit change, no server, and keep the user in
control of what leaves the device. Calories are opt-in because a public Instagram post is the
opposite of Steady's no-shame stance (product doc §1).

**Alternatives considered:**

- *Live sharing via CloudKit `CKShare`.* Deferred until real users ask for it. Needs Core Data
  (`NSPersistentCloudKitContainer`) or a hand-written CloudKit sync layer beside SwiftData. The
  research is in `docs/live_sharing_research.md`.
- *Build persistence on Core Data now to keep live sharing cheap later.* Rejected for now: it
  trades SwiftData's simplicity today for a feature nobody has asked for. Accepted cost: if live
  sharing happens, existing users' synced data has to be migrated.
- *A direct "Share to Instagram Story" button.* Not in v1 — the share sheet already reaches
  Instagram. It would need a Meta (Facebook) App ID, `instagram-stories` in
  `LSApplicationQueriesSchemes`, Meta's pasteboard keys, and a 9:16 image ≥720×1280.

---

## freezed + Riverpod replace Equatable + get_it + Bloc (D1–D6, 2026-10-20)

**Decision:** domain entities move to `freezed`. DI and state management move to Riverpod with
code generation. `get_it` and the Bloc mandate are dropped. Execution steps are in
`docs/freezed_riverpod_migration.md`; the resulting conventions are in CLAUDE.md §4, §5 and §9.
The "Scope of this pass" entry below originally pointed at `bootstrap.dart`'s `get_it`
registration; both were removed in migration step 5 (PR #22), and that entry now points at
`app/lib/providers.dart`.

**Why it came up:** the domain and data layers existed, but no presentation layer did. Every
`*_presentation` package was a stub, so switching state management before the first screen cost
the least it ever would. It's also deliberate practice on the freezed + Riverpod-codegen stack.

**D1. Where providers live: abstract providers in `*_presentation`, overridden at the app root
(Option A).** Each feature declares its repository providers against its domain interface, and they
throw if not overridden. `app/lib/providers.dart` holds the one `appProviderOverrides` list that
binds them to `*_data` implementations, and `main()` and tests share it. As built: checkin,
metrics and pdf_import declare theirs in `lib/src/providers.dart`; `coach` declares none yet (no
repository interface in `coach_domain`); `notificationSchedulerProvider` was declared directly in
`app/lib/providers.dart`, since `notifications` is headless and has no `*_presentation` package to
declare it in (removed 2026-10-23, see "No end-of-day reminder"). *Rejected:* providers in
`*_data` with presentation importing data (breaks the CLAUDE.md §3 layer rule), and keeping `get_it`
for repositories alongside Riverpod for UI (two DI systems).

**D2. What gets freezed: the four entities (`DailyMetric`, `ParsedFoodEntry`, `ParsedDay`,
`WeeklyBucket`); not `Result` or `Failure`.** `Result` is already an idiomatic Dart 3 sealed class.
`Failure` deliberately excludes `cause` from equality, and freezed compares every field, so freezing
it would silently change behavior `failure_test.dart` relies on. Wire formats later get freezed +
`json_serializable` DTOs inside `*_data`. Domain entities never get `fromJson`.

**D3. What replaces Bloc's named, greppable events: one public Notifier method per domain event,
named after it** (`logCheckIn(CheckInStatus.partial)`), with the event named in the doc comment.
Bloc's built-in transition log is lost. A `ProviderObserver` restores it if ever needed. Pure local
UI state uses a small Notifier or `StatefulWidget` state, the same spirit as "Cubit is fine for
local UI state."

**D4. How `Result` and `AsyncValue` meet: repositories keep returning `Result<T>`.** Notifiers
translate `Ok` into data, and `Err` into a thrown or wrapped `Failure`, so `AsyncValue.error` always
carries a typed `Failure`. Requires `Failure implements Exception` for `only_throw_errors`.

**D5. Generated files are committed.** Agent sessions and CI can analyze and test a fresh checkout
without running `build_runner` first, and diffs show what codegen changed. Cost: noisier history.
*Rejected:* gitignoring them, which makes every fresh clone and every agent session run codegen
before anything passes.

**D6. `keepAlive` vs auto-dispose is decided per provider.** `dailyMetricRepositoryProvider` and
the other repository providers are `keepAlive: true` (shared store, stateless, cheap). Per-entity
controller families (`checkInControllerProvider(date)`) and screen controllers auto-dispose. A
family is never `keepAlive`, because every argument value would leak.

**Alternative considered (as a whole):** keep Equatable + get_it + Bloc as originally written in
CLAUDE.md. Nothing was wrong with it. It was rejected because no presentation code existed yet, so
the switch was nearly free now and only gets more expensive later.

---

## `ResultFuture<T>` typedef for `Future<Result<T>>`

**Decision:** `typedef ResultFuture<T> = Future<Result<T>>;`, added to `packages/shared/failures`
alongside `Result`/`Failure`/`Unit`. Every async repository method signature written so far uses it
in place of spelling out `Future<Result<T>>`.

**Why it came up:** every single repository method across `daily_metrics_domain`, `checkin_domain`,
`metrics_domain`, and `pdf_import_domain` returns `Future<Result<T>>` — the wrapping is pure
repetition at every one of the ~15 signatures written so far, with more to come in `coach_domain`
and `notifications_domain`.

**Rationale:** a plain typedef is fully interchangeable with `Future<Result<T>>` — not a new
nominal type, so it changes nothing about how callers `await` it or call `.fold()` on the result,
and an interface declared with one form is satisfied by an implementation using the other. Purely
a readability win with zero risk to code already written.

**Alternative considered:** leave every signature spelled out as `Future<Result<T>>`. Not wrong,
just more repetition than necessary once the pattern showed up as many times as it has.

---

## `CheckInStatus` is its own type, not a reuse of `LoggingStatus`

**Decision:** `checkin_domain` gets its own `enum CheckInStatus { logged, partial, skipped }`,
duplicating `daily_metrics_domain`'s `LoggingStatus` shape today, rather than `checkin_domain`
depending on `daily_metrics_domain` and using `LoggingStatus` directly.

**Why it came up:** the two enums have identical values right now, so reusing `LoggingStatus`
directly looked like the cheaper option — one fewer type, one fewer file, no mapping function.

**Rationale:** CLAUDE.md §4 names check-in's event vocabulary as its own thing
(`CheckInLogged`/`CheckInPartial`/`CheckInSkipped`; Bloc events when this was decided, Notifier
domain events since D3), and it's plausible check-in grows nuance later
(e.g. a transitional "editable-late" state) with no reason for that nuance to become a new value on
the *shared* `daily_metrics` row that `metrics_domain` and `pdf_import_data` also read. Keeping
`CheckInStatus` separate contains that kind of future change to `checkin_domain` plus the one mapping
function in `checkin_data`, instead of rippling into every other package that reads `LoggingStatus`.
It also preserves the "domain packages have zero path deps on each other" convention every other
`*_domain` package in the repo currently follows, rather than making checkin the first exception for a
reason that isn't load-bearing yet. Cost: a 3-line duplicate enum and one small mapping function.

**Alternative considered:** depend on `daily_metrics_domain` and use `LoggingStatus` directly.
Rejected — cheaper today, but couples check-in's event vocabulary to the shared entity's field type,
and breaks the zero-domain-dependency convention for a savings that's mostly cosmetic.

---

## `metrics_domain` reuses `DailyMetric` directly (the opposite call from checkin)

**Decision:** unlike `checkin_domain`, `metrics_domain` depends directly on `daily_metrics_domain`
and reuses `DailyMetric` as-is — no parallel `MetricSample`-style type.

**Why it came up:** having just decided checkin should *not* reuse the shared entity's types
directly (previous entry), the same question came up for metrics — should it get its own type too,
for consistency?

**Rationale:** metrics has no vocabulary of its own — "weekly metrics" *is* "`DailyMetric`, bucketed."
A parallel type here would mean writing and maintaining a mapper that does nothing but rename five
fields 1:1, for zero informational benefit. That's the "escape hatch only when a real requirement
forces it" anti-pattern CLAUDE.md warns against elsewhere (§6, §7), just applied one level down at
the entity level instead of the architecture level. The asymmetry with checkin is deliberate, not an
inconsistency: checkin's own type is justified by a plausible future divergence in what "check-in
status" means; metrics has no equivalent divergence to guard against.

**Alternative considered:** a parallel `MetricSample` entity, for symmetry with checkin's approach.
Rejected — the symmetry would be superficial; the two features' actual relationships to the shared
entity are different, and forcing them into the same shape ignores that difference.

---

## Where the shared `DailyMetric` entity lives

**Decision:** a new `packages/shared/daily_metrics` package (split into `daily_metrics_domain` +
`daily_metrics_data`), not inside `features/metrics`.

**Why it came up:** `checkin`, `metrics`, and `pdf_import` all need to read/write the same
`daily_metrics` row (per the product doc's single-table schema — `logging_status` lives on the same
row as the calorie/step fields, there's no separate check-in table). Something has to own it.

**Rationale:** every `*_domain` package in the repo currently has zero path dependencies on other
features' domains — only `*_presentation` packages cross-depend (e.g. `coach_presentation` depends on
`checkin_domain` + `metrics_domain`). Putting `DailyMetric` inside `metrics_domain` would force
`checkin_domain` and `pdf_import_domain` to depend on it, breaking that convention for a shared
concept that belongs to none of the three features specifically. `packages/shared` is exactly the
escape hatch CLAUDE.md §3 already defines for this: "if it's a cross-cutting concern with no screen
of its own, it belongs in packages/shared" — `DailyMetric` has no screen, `failures` and `ui_kit`
already live there.

**Alternative considered:** owning it in `features/metrics`, with `checkin_domain`/`pdf_import_domain`
depending on `metrics_domain` directly. Rejected — fewer packages, but breaks the
zero-domain-to-domain convention for a reason (package count) that isn't load-bearing.

---

## Native SwiftData/CloudKit bridge shape

**Decision:** eventually one shared native package, `packages_native/steady_data` — a single Swift
Package with all `@Model` types (`DailyMetric`, `CoachSession`/`CoachMessage`) in one
`ModelContainer`, and one Flutter plugin with namespaced `MethodChannel` methods. Not built this pass
(see next entry).

**Why it came up:** CLAUDE.md §1 describes "a single user's private iCloud container" and the product
doc says "the same store syncs automatically" — singular. `packages_native/rag_kit` +
`packages_native/RAGKitCore` is the one existing precedent for a Flutter-plugin-wrapping-native-Swift
pattern in this repo, but it's scoped to one feature (notes/RAG) with its own storage concerns.

**Rationale:** CloudKit-backed SwiftData is designed around one `ModelContainer` per app, not one per
feature — splitting persistence across several native plugins would mean several containers/CloudKit
zones for what the product doc treats as one store.

**Alternative considered:** a separate native plugin per feature (`checkin_native`, `coach_native`,
etc.), mirroring `rag_kit`'s shape per-feature. Rejected — more boilerplate, and fights against
SwiftData/CloudKit's single-container design rather than working with it.

---

## Scope of this pass: Dart-only

**Decision:** this pass builds domain entities, repository interfaces, `Failure` types, and
repository implementations against an abstract datasource interface with a working in-memory fake.
No native Swift code, no `@Model` definitions, no CloudKit entitlements.

**Why it came up:** no CloudKit entitlements exist on either platform today (iOS has no
`.entitlements` file at all), and enabling the iCloud/CloudKit capability requires Xcode + an Apple
ID/team — not something a coding pass can do unattended.

**Rationale:** the domain/data layer's *shape* (entities, interfaces, `Failure` mapping) doesn't
depend on whether the backing store is a `Map` or SwiftData — designing the interface now, against a
fake, means the eventual real datasource swap is a change to the body of the
`dailyMetricRepository` provider in `app/lib/providers.dart` (originally written as "a one-line
change in `bootstrap.dart`'s `get_it` registration"; `get_it` was replaced in migration step 5),
not a redesign.

**Alternative considered:** scaffolding the real Swift `@Model`/`ModelContainer`/`MethodChannel` code
now too, even though it can't run without entitlements. Rejected — untestable code with no way to
verify correctness until the manual Xcode step happens anyway; better as a dedicated follow-up once
CloudKit capability is enabled.

---

## `Result<T>` shape: single param, error fixed to `Failure`

**Decision:** `sealed class Result<T>` with `Ok<T>`/`Err<T>`, where `Err<T>` always holds a `Failure`
— not the two-param `Result<Failure, T>`/Either-style shape.

**Why it came up:** every repository interface in this plan needs to return either a value or an
error; the question was whether the error type should be a fixed `Failure` or a second generic
parameter.

**Rationale:** every repository designed in this plan returns `Failure` on error — nothing in this
codebase ever wants a different error type per call site. A second type parameter that's always
filled with the same type isn't flexibility, it's repetition — across roughly 15 repository method
signatures in this plan, that's a real, compounding cost for a generality never exercised.

**Alternative considered:** `Result<Failure, T>`, conventional Either-style, more familiar to anyone
coming from `fpdart`/`dartz`/Kotlin's `Either`. Rejected — the familiarity benefit doesn't offset the
extra typing at every call site for a parameter that never varies in practice.

---

## `Unit`, not `void`, for no-value returns

**Decision:** a one-line hand-rolled `Unit` class + `const unit` singleton in
`packages/shared/failures`. Methods that only signal success/failure return `Result<Unit>`, not
`Result<void>`.

**Why it came up:** checked whether `dart:core` has gained a built-in `Unit` type recently — confirmed
against the actual installed Dart SDK (3.11.5) that it hasn't; no `class Unit` anywhere in
`dart:core`. `Unit` exists in third-party functional packages (`fpdart`, `dartz`), not the language
itself.

**Rationale:** `void` is a special-cased type in Dart — awkward as a generic type argument, since
there's no real value to construct, compare, or reason about ("the" void value isn't really a thing).
A tiny `Unit` type with one canonical `const` instance gives `Result<Unit>` a genuine value to carry,
at the cost of one small file — cheaper than adding `fpdart` as a dependency just for its `Unit`.

**Alternative considered:** keep `Result<void>`. Works mechanically (Dart allows `void` as a type
argument), but is the more awkward shape for a generic sealed-class hierarchy. Rejected in favor of
the small one-file addition.
