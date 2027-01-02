# Steady — Roadmap

What each version of Steady changed for the person using it, and what's next. Versions
run oldest first: what's shipped, then what's in TestFlight, then what's planned. For
what's built in the code, see `docs/BUILD_CHECKLIST.md`; for why, see
`docs/technical_decisions.md`. Keep this file to what a person sees or what the store
listing has to say; implementation detail belongs in those two.

Labels used below:

- **Released:** on the App Store.
- **In TestFlight:** built and with testers, not yet released.
- **Planned:** decided, with a decision record. Not built yet unless it says so.
- **Proposed:** being designed, not decided. No code until it is.

---

## 1.0.0 — Released 2026-11-17

The first App Store release. iPhone only (the Mac is parked, 2026-10-27). Its App Privacy
label is "no data collected".

The build number that went live isn't recorded in the repo, and git history alone can't
tell which build it was.

- **Today and Week.**
  - Today has tonight's check-in, the week as a cairn of stacked days with calories eaten
    beside each stone (#142), and tiles for calories eaten, burned and steps (#70).
  - Week is the metrics history (#68).
- **The end-of-day check-in:** Logged fully, Partial or Skipped. No streaks, and a
  single-hue status ladder with no red or green.
- **Cal AI PDF import, parsed on the phone** (#42, #44), with "Try a sample export" for App
  Review (#104) and a Settings card that removes the sample days (#105).
- **Apple Health, read live and never stored in iCloud** (#74, #75): steps, active and
  resting energy, calories eaten (Health wins over a PDF import's value, #138) and weight
  (#128).
- **iCloud sync through SwiftData and CloudKit**, with a banner instead of a sign-in gate
  when iCloud is off.
- **Cravings:** a guided craving flow, kept on the iPhone only and never synced.
- **Share your week as an image**, through the share sheet.
- **Export** to CSV or JSON from Settings.
- **The coach, on the device:** Apple's on-device model (Foundation Models), free, on
  iPhones that support Apple Intelligence. A chat, a weekly session with the Friday nudge,
  and past sessions (#80, #81). It was built before #151/#152 replaced it with the hosted
  model, so it isn't on `main` any more.

## 1.1.0 — Released 2026-12-04

The coach moves to a hosted model and becomes paid. First launch gets onboarding. The App
Privacy answers for it (`docs/testflight.md` §6) weren't entered in App Store Connect until
2026-12-12: until then the label still said 1.0's "Data Not Collected".

- **The hosted coach** (#155): Claude Opus 5.5 through Steady's own proxy
  (`jnnabugwu/steady-backend`), on any supported iPhone with a network connection, not only
  Apple Intelligence ones.
  - Only the genuine app can call the proxy: App Attest (#150).
  - The app side is `HostedCoachModel` (#151), with the old on-device code removed (#152).
  - Its guardrail eval passes (#154).
- **Coach consent** (#153): a screen before anything is sent, and an on/off switch in
  Settings → Coach.
- **The coach is paid; everything else on the phone stays free** (decision 2026-11-17).
  - Steady's own paywall over RevenueCat (#179, #181, #183), with Restore and Settings →
    Subscription.
  - The proxy checks the store's signed transaction itself (#182, #209).
  - Prices: $10.99 a month or $89.99 a year (since 2026-11-30, #217), with a 7-day free
    introductory offer.
  - The two-weeks-free offer for 1.0 coach users (#188) was dropped; its code is still in
    the repo, unused.
- **Onboarding** (#161, #165, #166, #171, #177): ten screens on first launch, once,
  including the people who had 1.0. Apple Health is asked for only on the screen that
  explains why.
- **Settings → About me** (#172, #178): every onboarding answer can be changed later, and
  Today follows each change straight away.
- **The mascot** (#176, #190, #192): the tortoise carrying the cairn's stones, on
  onboarding's first and last screens.
- **Anonymous usage events** (#156, #163), with a switch in Settings → Usage sharing.
  Never a Health value, a craving or coach text.
- **Weight trend fix** (#207): a gap between weigh-ins counts for its length.

## 1.1.1 — Released

- **A check-in reminder you answer from the lock screen** (#211, #212, #213): an opt-in
  evening notification. Press and hold it to answer Logged fully, Partial or Skipped
  without opening Steady. This reverses the 2026-10-23 "No end-of-day reminder" decision,
  on purpose.
- **Announcements** (#214): something new, said once on Today in the tortoise's box. The
  first one is the reminder's.
- **A dark launch screen with the tortoise** (#216).
- **The reminder's time picker** opens as a centered dialog, clear of the tab bar (#220).
- **Onboarding's "where did you hear about Steady?"** has "Jordan, who made Steady" as an
  answer (#223).
## 1.1.2 — Released

- **Usage events say where people stop:** which screen, for how long, which screen the app
  was closed on, button taps by name, each onboarding screen reached, and whether the paywall,
  the coach's consent and coach sessions were finished. Still anonymous, still never a Health
  value, a craving or coach text, and still no session replay. The App Privacy label doesn't
  change; `docs/PRIVACY.md` lists the new events. Decision record: "Screens and button taps
  in the usage events, never session replay" (2026-12-08).
- **Share your week as an Instagram Story:** Share on Today's week card makes a 1080×1920
  picture of the week (the check-in stones, and if switched on: calories eaten, burned and
  steps, and the week's weight change as a percentage, never the weight). It goes to the
  share sheet, where Instagram Stories is. The switches start on; any can be turned off
  before sharing (#244, #264).
- **Log weight** (#265): a ruler on Today (iPhone), saved to Apple Health as a body-mass
  reading. The first thing Steady writes to Health; write access is asked on the first save.
- **A Settings gear replaces Today's import button** (#224). Importing a Cal AI PDF stays on
  the Week tab.

## 1.1.3 — Released 2026-12-11

A hotfix for Log weight.

- **Log weight asks to write even when Health says denied** (#274). iOS 27 reports a write
  as denied before its sheet was ever shown, so Log weight said Steady wasn't allowed without
  ever asking. It now asks whenever the write isn't allowed.

---

## 1.2.0 — Planned: Steady becomes a food log

A major upgrade, still numbered 1.2.0. Until now Cal AI (or another app that writes to Apple
Health) has been the food log, and Steady showed and coached on what it logged. From 1.2.0
Steady logs food itself, and the estimate is part of the
subscription. Jordan decided on 2026-12-07 that this change in what Steady is, is fine: it's
meant to bring in revenue.

Decision records: `docs/technical_decisions.md`, "Voice food logging writes to Apple Health,
and is paid" (2026-11-26), amended by "Steady is the food log, and photo estimates ship in
1.2.0" (2026-12-07, #226). Tracking issue: #205.

**Where it stands (2026-12-12):** everything below is built and merged. The Live Activity
was moved to a later release (2026-12-12, #233). Before review: the privacy checkpoint
(#204), checks on a physical iPhone, and the release work (#236).

- **Snap a photo of a meal** (decided 2026-12-07). Steady estimates the plate, and it goes
  through the same review screen as a description.
  - Paid: up to 5 photo estimates a day, counted apart from the 15 described meals.
  - The photo stays on the phone only while its estimate is waiting (a day at most), then
    it's deleted. It never goes in the photo library, and the proxy keeps no copy. It's
    shrunk on the phone and location data is stripped before it's sent.
  - Opus 5.5 for every estimate (decided 2026-12-08, after the food eval): about 1.2¢ per
    photo and 0.4¢ per described meal, so the daily limit stays.
- **Estimates run in the background.** After the photo or description, the person is back
  on Today at once; the meal shows as "estimating" with the progress bar. When it's ready, a
  banner in the app or a notification outside it says so, and one tap on Review saves it to
  Apple Health. Nothing counts until it's reviewed.
- **Protein, carbs and fat** beside calories: estimated per item, shown on the review screen
  and Today's food card, and written to Apple Health. Eaten, never "left".
- **Log a meal by describing it.** Say or type it ("two scrambled eggs, sourdough toast
  with butter and a latte"). Steady estimates the items and calories, the person checks
  and changes any of them, and only then is anything saved.
  - Speech-to-text runs on the iPhone. The audio is never stored or sent.
  - The estimate is paid: up to 15 described meals a day per subscription, apart from the 5
    photos.
- **Add by hand is free:** a name and calories, no model involved.
- **Apple Health is the food log.**
  - Each confirmed item becomes a dietary energy sample in Health.
  - Steady keeps no food entries of its own: no CloudKit and no file.
  - Today and the coach already read calories eaten from Health, so they pick it up.
- **The calories-eaten rule changes**, so a logged snack can't hide a day's PDF import:
  - other apps' Health value, or the PDF's when Health has none;
  - plus what Steady wrote.
- **Today gets a "Food today" card** with the day's entries, to edit or delete.
- **Its own consent screen**, the first time someone asks for an estimate, covering photos
  and descriptions. It's separate from the coach's, so coach users aren't asked again. It
  can be turned off in Settings.
- **Loading shows a progress bar and a skeleton** (decided 2026-12-07,
  `docs/ux_practices.md`): the estimate shows its real stages (sending, estimating, ready)
  over a skeleton of the review screen. The app's spinners move over to the same pair.
- **Nothing that judges.** No targets, nothing "remaining", no red or green, and nothing
  called healthy or unhealthy.
- **New, decided 2026-12-07** (recorded in "Steady is the food log, and photo estimates ship
  in 1.2.0", items 2 and 9, #226):
  - Food logging opens from a **+ button beside the tab bar**.
  - The tab bar goes to **three tabs: Today, Week and Coach**. Settings leaves it and is
    reached from the header gear on Today and Week.
  - An announcement on Today introduces food logging.
- **Store and privacy work before review:**
  - Steady writes food to Apple Health (weight came first, 1.1.x).
    `NSHealthUpdateUsageDescription` and `docs/PRIVACY.md` say so (#199).
  - The App Privacy answers: food text under Health, Photos or Videos for the photos,
    nothing new for barcodes. Entered in App Store Connect on 2026-12-12.
  - `NSCameraUsageDescription` is new, and the ready notification shows food numbers
    outside the app.

- **Free ways to log, decided 2026-12-08** (recorded in "Barcode, nutrition labels and saved
  foods ship in 1.2.0, free"). None calls the model, so none is counted against the daily estimate limits:
  - **Scan a barcode:** VisionKit on the iPhone, looked up in Open Food Facts. Open Food Facts
    gets the barcode number and, as with any web request, the phone's IP address.
  - **Read a nutrition label:** Apple's text recognition, on the iPhone. The photo and what's
    read from it stay on the phone.
  - **Search foods** (decided 2026-12-12, #285): type a food or brand. Saved and recent foods
    that match show at once, on the phone; Search looks in Open Food Facts too, and a product
    picked goes through the same amount step and review as a barcode. Open Food Facts gets
    the words searched, the iPhone's language and, as with any web request, the phone's IP
    address.
  - **Saved and recent foods:** save any reviewed food, or tap one Steady logged recently, to
    log it again in one tap. Saved foods stay on the phone, never in iCloud sync (CloudKit);
    like cravings, they're in the phone's own backup.

---

## 1.3.3 to 1.3.7 — Released

The workout week shipped before this (its plan, Health links and reminders, #291 to #297);
these are the changes from 1.3.3 on. 1.3.7 is the version on the App Store (Jordan, 2026-12-23).
Which of the versions before it reached the App Store, and on what dates, isn't recorded here.

- **Charles dances.** The Story card's tortoise dances (Shimmy is picked first; Two-step and
  Hop too), and Charles shimmies after each saved check-in. With Reduce Motion on he stays still.
- **Film with Charles.** From Share your week, film a short video with him on screen, or
  choose one, then share it or save it to Photos. Temp files only, never sent anywhere.
- **A metric's week and month.** Tap Eaten, Burned, Steps or Weight to see the week or the
  month, a bar a day, the average, and the week before. Nothing is called a goal or a miss.
- **"Nothing from Apple Health this week"** shows when Health looks switched off, and opens
  the Health app. "Not now" hides it for 14 days.
- **Today redesigned.** Charles stands on the week card with the greeting, and tonight's stone is
  the check-in button. He says a **quote of the day** first (bundled, nothing fetched), then
  asks the question, and signs off "Steadily stacking days." once you've checked in.
- **Check-in screen:** its week card has the same Share button as Today's.
- **Log a workout by hand** (#341, #343). From the +, pick it from your plan, from what Health
  recorded, or name your own, with a day (today or yesterday) and optional minutes. It shows as
  a stone, can be deleted from the Week tab, has no calories, and is never written to Apple
  Health. The "Plan your workout week" invite steps aside once anything is logged. One new
  anonymous usage event, `workout_logged` (where from, what it was picked from, minutes given
  yes/no); Fitness for Analytics was entered in App Store Connect on 2026-12-19.

Decision records: `docs/technical_decisions.md`, "A workout week" and "Addendum: logging a
workout by hand".

---

## 1.3.8 — Released 2026-12-26

Build 26, uploaded to App Store Connect on 2026-12-23. The release date is the App Store's own.

- **My meals** (#367 to #371; not tried on a phone). Create a meal from saved foods, recent
  foods, a food search or by hand, then log it in one tap from the + sheet's chips or from
  **See all** (now "Saved foods and meals": search, All / My meals / Foods, a + on each row).
  Today shows a logged meal under its name. A meal stays on the phone, in the phone's own
  backup, and is in the JSON export (`schemaVersion` 4); logging one saves its foods to Apple
  Health. Two anonymous usage events, `meal_saved` and `meal_logged` (counts and fixed labels,
  never a name or a number); no new App Privacy answer.
- **One promise a week** (#398). Make one small promise for the Friday to Thursday week, and
  the evening check-in answers it: Kept it, Partly or Not today. On a new week Today says how
  many days it was kept, and offers the same one, a new one or sharing last week. Onboarding
  ends with it, the reminder shows it, and Charles announces it on Today (#425).
  - It can go on the Story picture (#405): the "My promise" switch starts on, and the preview
    shows it before anything is shared.
  - The words stay on the phone, and are in the JSON export (`schemaVersion` 5). The coach
    isn't told them, so it now says "check-ins" instead of "logging" (#407).
  - One anonymous usage event, `promise_saved` (made, kept, fresh or edited; never the words).
  - Decision record: "One promise a week is what the check-in answers".
- **"How did today go?"** (#426). With no promise, the check-in and the reminder ask this
  instead of how logging went: Went well, Partly or Not today. Past weeks without a promise
  show the new words too.
- **The evening reminder is offered once** (#396, #423). A card on Today for people who have
  never answered: Turn on or No thanks. On first launch it's on by default, and iOS still
  asks. One anonymous usage event, `checkin_reminder_answered` (yes/no and where, never the
  time); no new App Privacy answer.
- **Tapping outside a text field closes the keyboard**, on every screen (#382; not tried on a
  phone).
- **The Cal AI import moved** to Settings → Cal AI import (#370).

---

## 1.4.0 — Released 2026-12-31, as part of 1.4.1

Not released on its own: the App Store went from 1.3.8 to 1.4.1, which has this section and its own.

- **Groups** (#416; not tried on a phone against the real server). Up to 8 friends see each other's
  stones for the week, and can wave at each other once a day. Joined with an invite code or link, on
  their own tab, free, with no sign-up. A skipped day is never sent, and neither is anything about food,
  Health, cravings, the coach or the promise's words. Off until the person agrees: names and stones are
  kept on Steady's server, and "Delete my group data" in Settings removes them. Someone can report a
  name; whoever runs a group can remove people. Four anonymous usage events, and new App Privacy
  answers to enter before release. Decision records: the four "Groups" sections.
- **Cravings: a breathing exercise with Charles** (#434; not tried on a phone). "Take a minute"
  is now a choice of In and out (1:00) or Box breathing (1:36). Which one is never stored, and
  the app makes no claim that it works. Decision record: "Cravings: a choice of two breathing
  exercises".
- **The + sheet: "Add food"** (#432; not tried on a phone). Camera, Describe and Search on top, then Log a
  workout, Create a meal, Talk to Charles and "Having a craving?", each with its own drawing (rows since
  1.4.1, #493). One anonymous usage event for the new button, `addCoach`.
- **Coach becomes Talk to Charles** (#433; not tried on a phone). Same coach, model, price and
  limits. It opens from the + sheet instead of a tab, his face sits beside his replies, and he
  answers in his own voice. Every coach screen, the consent screen and the paywall say he's an
  AI. Needs steady-backend#34 live first. Decision record: "The coach is Charles, opened from the
  + sheet".

## 1.4.1 — Released 2026-12-31

The release date is the App Store's own.

- **Notifications** (#480; not tried on a phone). A bell beside the gear on Today opens one list of what
  happened: friends' waves, with "Wave back", changes to your groups, estimates ready to check, the weekly
  recap and past announcements, which open again in full. A small stone marks it when something is new, never a number. In no group,
  it invites you to start one. Decision record: "A notification center, for what happened".
- **A line or a sticker with a wave** (#468; not tried on a phone). Waving at a friend can carry one of
  eight set lines, or one of Charles's stickers: ten Better together ones for everyone in a group, and one
  more for every seven stones, however long they take. The first week with a stone every day brings Full
  cairn. A cozy pack of five comes after the first ten (#475). Everyone in a group is asked to agree again, since the server keeps something new. Decision
  record: "Groups: a line or a sticker with a wave".
- **A new look** (#494; not tried on a phone). Each day is a grey boulder, and Today, Week, Groups and the
  + sheet are one landscape instead of a stack of cards. Light by day and dark from 6 PM, with a switch in
  Settings → Appearance. Today's answers are always out, one tap to log. Week says each day in words, and its
  day-by-day list is behind "See every day". The tab bar is flat, and a sideways swipe moves between the
  tabs (#502). Decision records: "A day is a grey boulder, and its size says how
  it went", "Light by day, dark from 6 PM", "Today is a landscape, with no cards", "Week, Groups and the sheets
  are landscapes too", "The tab bar is flat, and the tabs swipe".
- **The weekly recap** (#453; not tried on a phone). On Friday and Saturday, last week's stack and promise, the
  averages for eaten, burned and steps, and weight from Friday to Friday, read live from Apple Health. Opened
  from last week's stack on Today or "How last week went" on the Week tab. Its "Share last week" makes a picture
  with those averages and the weight change as a percentage only (#458).
- **The Week tab's averages follow the Friday to Thursday week** (#457), like the stones. Today is left out, so
  a Friday has none yet. The tab is titled "Week" instead of "History" (#466).
- **Friends see the whole week someone joins in** (#477), from its Friday. This and what a wave can carry are why
  people already in a group agree again. No new App Privacy answer.
- **Fewer boxes and plainer words on every screen** (#507; not tried on a phone). Each fact is said once, and where
  data is kept is in Settings → Export. The workout plan no longer lists linked Apple Health types (they're on
  "What counts"), the Week tab no longer adds up workout time and calories, and promises have two suggestions.
- **The Story picture has no bars** on its Eaten, Burned and Steps tiles (#505).
- **Asking for a review** (not tried on a phone). Apple's own review prompt, after the third stone and once
  more 27 stones later, never after "Not today". Settings → Rate Steady opens the App Store's review page any
  time. Decision record: "Asking for a review, after three stones".
- **Usage events for how things end:** a purchase that didn't go through, how a food estimate ended and which
  notification was tapped. Labels only. Decision record: "Usage events for how things end".

## 1.4.2 — Not released yet

- **Year and All** (#529; not tried on a phone). Weight, Eaten, Burned and Steps can each show a year or
  everything Apple Health has, next to Week and Month. Weight is one line through every weigh-in, with the change
  since the first. The others are a bar per month with its daily average, or per year once there are more than two
  years, and leave today out, since it isn't over (#531). Read live from Apple Health and never stored. No new App Privacy answer.
- **A calorie calculator** (#532; not tried on a phone). A button at the top of the Week tab and a row under Weight open it: a few questions, then a
  rough range to stay around your weight. Nothing entered is saved or sent, and Steady never compares a day with it.
  No new App Privacy answer.

---

## Later, not scheduled

- **Today's food on the Lock Screen and in the Dynamic Island** (a Live Activity, #234):
  designed for 1.2.0, then moved out after its checkpoint (#233, 2026-12-12): an activity
  lasts at most 8 hours, Apple's guidelines ask for a start and an end, and the Flutter
  package stores a copy of the day's totals. A Lock Screen widget is worth weighing too.
- **Notes (RAG) feeding the coach** (#85): designed, not built (product doc §8).
- **Android:** if it ships, it's local-only, with no accounts and no sync server (decision
  2026-11-17).
- **The Mac:** parked since 2026-10-27. The target stays in the repo and isn't released.
- **The adaptive-TDEE ("confidence") engine:** prototyped, then parked until food logging
  is consistent enough to trust (product overview §1).
- **The mascot elsewhere** (#176): Today's empty states, the share card, App Store
  screenshots (`docs/BUILD_CHECKLIST.md`).
