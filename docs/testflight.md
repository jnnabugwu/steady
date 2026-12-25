# TestFlight: first external build

Steps to get Steady 1.0 (build 1) to external testers through Beta App Review. The point of
going external early is an early read on 5.1.3(ii) (see `docs/technical_decisions.md`, "Health
data stays on the iPhone (App Store 5.1.3)"). Beta App Review is usually lighter than full
App Store review, so a pass is a good sign, not a guarantee. If a reviewer mentions 5.1.3 or
iCloud, copy their exact wording into issue #98. Contact details (feedback email, phone) are entered
in App Store Connect only, never in this repo, since it's public.

## 0. Before you archive

- [ ] The build under review should be the configuration being asked about: the HealthKit
      read (Health values live on the iPhone, never persisted) and the debug-only full-schema
      initializer merged to `main`. Archiving earlier means Beta App Review sees no HealthKit
      at all and says nothing about 5.1.3.
- [ ] Once HealthKit is in: the App ID `com.jmagic.steady` has the HealthKit capability
      (Xcode automatic signing adds it when the entitlement is present), and
      `NSHealthShareUsageDescription` in `app/ios/Runner/Info.plist` says what's read, why,
      and that it stays on the iPhone.
- [ ] **Deploy the CloudKit schema to production before inviting any tester.** TestFlight
      and App Store builds use the CloudKit *production* environment; with no production
      schema, sync fails for testers. Run the schema initializer on a development build,
      check every `DailyMetricRecord` field in CloudKit Console, then **Deploy Schema
      Changes**. Details: [`docs/cloudkit_schema.md`](cloudkit_schema.md). Production is
      additive-only, so check the field list first.

## 1. App Store Connect app record

My Apps → **+** → New App:

| Field | Value |
| --- | --- |
| Platforms | iOS (macOS can be added to the same record later; same bundle ID) |
| Name | Steady |
| Primary language | English (U.S.) |
| Bundle ID | `com.jmagic.steady` (team UXZV3C926U) |
| SKU | `steady-001` (any unique string; never shown to users) |
| User access | Full access |

If "Steady" is taken (app names are unique across the store, max 30 characters), try
"Steady: Daily Check-in", "Steady – Calorie Check-in" or "Steady Daily". The name on the
home screen stays "Steady" (`CFBundleDisplayName`) whatever the store name is.

## 2. Version and build

`app/pubspec.yaml` has `version: 1.0.0+1`, so the build is **1.0.0 (1)**. Both Info.plists
read it through `FLUTTER_BUILD_NAME` / `FLUTTER_BUILD_NUMBER`. Every later upload of the
same version needs a higher build number (`1.0.0+2`, ...).

The iOS target is iPhone-only (`TARGETED_DEVICE_FAMILY = 1`), so no iPad screenshots or iPad
review.

## 3. Archive and upload

Build with `scripts/build-ios-ipa.sh`, then upload `app/build/ios/ipa/*.ipa` with the Transporter
app. Keys, signing and the provisioning profile: [`docs/ios_release.md`](ios_release.md). A plain
`flutter build ipa` leaves out the coach proxy's address, so its coach says it's off.

The entitlements say `aps-environment: development`; App Store distribution signing switches
it to production. In Organizer, check the signed entitlements before uploading if unsure.

Processing takes 5–30 minutes; the build then appears under TestFlight → iOS Builds.

## 4. Export compliance

Both Info.plists set `ITSAppUsesNonExemptEncryption` to `false` (Steady uses only Apple's
built-in encryption, such as CloudKit's HTTPS transport). App Store Connect then
doesn't ask. If it does: **No**, the app doesn't use non-exempt encryption.

## 5. TestFlight Test Information

TestFlight → Test Information:

- **Beta App Description:** "Steady pairs what you ate (from Cal AI, through Apple Health
  or a PDF export) with what you burned, your steps and your weight trend (read from Apple
  Health), a simple end-of-day check-in (logged, partial or skipped), a guided check-in for
  cravings, and a coach for a short weekly look back. No account: your data stays on your
  iPhone and in your own iCloud. The coach is off until you turn it on; then its
  conversations go to Anthropic (the maker of Claude) only to write its replies."
- **Feedback email:** enter in App Store Connect (not in the repo). Testers can also send
  feedback and screenshots from the TestFlight app.
- **Marketing URL:** optional; `https://github.com/jnnabugwu/steady` works.
- **Privacy Policy URL:** `https://github.com/jnnabugwu/steady/blob/main/docs/PRIVACY.md`
  (`docs/PRIVACY.md` must be merged to `main` first, or the link 404s).
- **Beta App Review information:** contact name, phone and email in App Store Connect.
  **Sign-in required: off** (no account).
- **Usage sharing (builds with a PostHog key):** App Store and TestFlight installs send
  anonymous usage events to PostHog, on by default (`docs/PRIVACY.md`, "Anonymous usage
  events"). Turn it off in Settings → Usage sharing.
- **Review notes:** Apple asks every new app from a new account for the six answers
  below, as a **2.1.0 App Completeness** rejection ("Information Needed") that pauses review
  until you reply. It happened on Steady's first App Store submission (October 2026). Paste
  this into App Store Connect → App Review Information → Notes **before** submitting (it fits
  the 4,000-character limit), and attach the screen recording below to the submission's
  reply. The same text serves TestFlight's Beta App Review. If it comes back anyway: reply
  under Messages with this text and the recording, update Notes, then **Resubmit to App
  Review**. The build doesn't change. Keep every button name matched to the app; plain text
  only (App Store Connect shows no Markdown).

  ```text
  1. Screen recording: attached. Recorded on an iPhone running the latest iOS, starting from launching the app. Steady has no account registration, login or account deletion (there are no accounts), no user-generated content shared with other users (coach conversations go only to Anthropic, to write the coach's replies, after the user's consent), and no paid content or in-app purchases.

  2. Purpose and audience: Steady is for adults who already log food in a tracker such as Cal AI and want a calm, judgment-free view of their week. Food trackers show one day at a time; Steady shows calories eaten beside calories burned, steps and weight trend, plus a one-tap end-of-day check-in (logged fully, partial or skipped) so people can see their tracking pattern without streaks or red marks. It also offers a short guided check-in for food cravings and an AI coach (Claude, by Anthropic) for a short look back at the week. The coach is off until the user turns it on: a consent screen says what it sends to Anthropic and why, and nothing is sent until the user taps Allow and continue. It can be turned off any time in Settings > Coach. It is not medical advice and never gives calorie targets, weight goals or diets.

  3. Setup: no login or credentials needed. Open the app to the Today tab.
  - Sample data: open Settings (the gear at the top right of Today) > Cal AI import > Import Cal AI PDF > Try a sample export > Import 7 days > Done. This adds seven made-up days from January 2025, visible in the Week tab. Settings > Sample data > Remove sample days removes them. The sample file is also at https://github.com/jnnabugwu/steady/blob/main/docs/sample/cal_ai_sample_export.pdf
  - Apple Health: Settings > Apple Health > Connect Apple Health (or Allow Apple Health on Today). Steady reads steps, active and resting energy, weight and dietary energy, live, and never stores Health data in iCloud. It writes to Health only what the user saves: a weight they log (Today > weight card > Log weight) and, from 1.2.0, food they log (calories, and protein, carbs and fat when given and the user allows writing each), each asked for on the first save.
  - Check-in: on Today, tap tonight's stone, then Went well, Partly or Not today.
  - Cravings: Today > Having a craving?
  - Coach (called Charles in the app; he's an AI, and every coach screen says so): + > Talk to Charles > Turn on your AI coach > read the consent screen > Allow and continue (Not now leaves it off and sends nothing) > Start a chat. Needs a network connection. Settings > Charles has the switch to turn it off again. The weekly check-in appears Friday to Sunday once 4 of the previous 7 days have a check-in, so the January sample won't show it.
  - Settings also has data export, the privacy policy, and Delete conversations (with the coach) / Delete craving history.

  4. External services: HealthKit (reads steps, active and resting energy, weight and dietary energy; writes only a body mass sample the user logs on the Log weight screen and, from 1.2.0, the food the user saves: a dietary energy sample, plus protein, carbohydrate and fat samples where the user allows writing each, never changing other apps' data), iCloud/CloudKit private database (optional sync of the user's own check-ins and imported calories), and, for the coach only and only after the user's consent, the Anthropic API (Claude), reached through Steady's own small proxy on Vercel. The proxy holds the API key, checks Apple App Attest on every request (DeviceCheck App Attest), sets daily limits, keeps no message content (metadata-only logs) and passes each request to Anthropic for the reply. Anthropic deletes API inputs and outputs within 30 days, except when its automated safety systems flag a conversation (up to two years) or the law requires longer, and doesn't train on them. Anonymous usage analytics through PostHog (no Health values, cravings or coach text; turned off in Settings → Usage sharing). No ads, authentication or payment services. Steady does not connect to Cal AI and is not affiliated with it; users import their own Cal AI PDF export, or Cal AI writes to Apple Health.

  5. Regions: the app works the same in every region. The coach needs a network connection; without one it says it can't reach the coach and the rest of the app works. The help lines shown (ANAD and 988) are US services.

  6. Regulation: Steady is not a regulated medical device (declared No in App Store Connect), does not diagnose or treat anything, and contains no protected third-party material. Cal AI is named only as a compatible data source.
  ```

- **Add to the review notes, from the build with #308:** "The subscription is on the paywall
  (+ > Talk to Charles, or Settings → Subscription → See plans). Sandbox builds, including review, also
  show a 'Continue free (test build)' button under it; App Store installs don't." Change
  answer 1 above too: it still says there are no in-app purchases, which hasn't been true
  since 1.1.0.
- **Screen recording** (Apple requires it for 2.1 and it must start with launching the app):
  record on a physical iPhone updated to the latest iOS, with Control Center → Screen
  Recording, 2 to 4 minutes, starting on the Home Screen:
  1. Tap the Steady icon.
  2. Today: tap tonight's stone, then **Went well**.
  3. **Settings → Cal AI import → Import Cal AI PDF → Try a sample export → Import 7 days → Done**.
  4. **Settings → Apple Health → Connect Apple Health**, through the permission sheet, back
     to Today's numbers.
  5. **Having a craving?**, through the whole guided check-in.
  6. **+ → Talk to Charles → Turn on your AI coach**: the consent screen, **Allow and continue**, then **Start
     a chat**: one message, the reply, then end the session.
  7. Settings: the **Talk to Charles** switch (off and on again, through the consent screen),
     **Privacy policy**, **Export**, **Delete conversations**, then **Sample data → Remove
     sample days**.

  Your own Health numbers and any real craving or coach history appear in it; Apple is the
  only viewer, but clear the histories first if you'd rather not show them.
- **What to Test** (per build): "Import a Cal AI PDF export, do the end-of-day check-in,
  grant Apple Health access and check today's steps, energy, weight and calories eaten,
  try the coach (+ → Talk to Charles → Turn on your AI coach, then Start a chat; needs a connection), log a
  craving, and
  export your data from Settings." For each build's own notes, use the `what-to-test`
  skill.

## 6. App Privacy questionnaire

App Store Connect → App Privacy. Answers that match `docs/PRIVACY.md`. **Decided
2026-11-17, amended for the paywall (User ID, Purchase History) and 1.2.0 (Photos or Videos).
Entered and published in App Store Connect on 2026-12-12**, every row below (User ID a few
minutes after the rest: this table hadn't listed it until then). Until
2026-12-12 the published label was 1.0's "Data Not Collected", while 1.1.x on the App Store
already sent coach data, usage events and purchases. The App Privacy section can be edited at
any time, without a new build: change it here first, then in App Store Connect, whenever what
leaves the phone changes.

> **Usage analytics (PostHog, 2026-11-17) adds three data types**, at the end of the table,
> with a different purpose: **Analytics**, not App Functionality. Set them before submitting
> any build from `main` after #156: every such build carries PostHog's privacy manifest.

**Data collection: "Yes, we collect data from this app"** from the next build from `main`,
which has both the hosted coach and usage analytics.

Apple's definition: "collect" means transmitting data off the device in a way that lets the
developer **or third-party partners** access it for longer than needed to service the request
in real time. Steady's proxy keeps no message content, but Anthropic, a third party, keeps API
inputs and outputs for up to 30 days (longer if its safety systems flag a conversation, or by
law). That is longer than real time, so the coach's data counts as collected even though it's
sent only after consent and used only for the reply. Calories eaten and check-ins in the
user's own CloudKit **private** database still aren't collected (the developer can't read
them).

The answers (all **not linked to the user's identity** and **not used for tracking**; purpose
**App Functionality** for the coach's data, **Analytics** for the usage events):

| Data type | Declare? | Why |
|---|---|---|
| **Health & Fitness → Health** | Yes | Calories eaten and active/resting energy from Apple Health (and an imported Cal AI total) go into the coach's week context, and so do the craving check-ins (counts, time of day, and the reason picked from a fixed list). |
| **Health & Fitness → Fitness** | Yes | Steps from Apple Health, in the same context (App Functionality). **Also Analytics, from the first build that records the workout events** (decided 2026-12-14): the `workout_answered` yes/no (whether a planned workout was marked done), the item count in `workout_plan_saved` and `workout_logged` (a workout logged by hand: where from, what it was picked from, whether minutes were given; never its name, minutes or day). Not linked, not tracking. |
| **User Content → Other User Content** | Yes | What the person types to the coach. Apple's "Other User Content" covers user-generated content not in the other categories. |
| **Identifiers → Device ID** | Yes | The App Attest key id is a per-install key the proxy keeps (with its counter, in Upstash Redis, up to 180 days unused) to verify requests and count the daily limit. The key id itself isn't the IDFA or IDFV and isn't tied to the person. Declared because the proxy keeps it longer than real time; fraud prevention and security are App Functionality in Apple's definitions. The narrower reading (a per-install attestation key isn't a "device-level ID") was considered and not taken: under-declaring is the riskier mistake. Once the paywall ships, the same answer also covers the IDFV that RevenueCat's iOS SDK sends with every request (`docs/technical_decisions.md`, the paywall decision's consequences); add Analytics as a purpose if RevenueCat support says they use it for that. |
| **Usage Data → Product Interaction** | Yes: **Analytics**, not linked, not tracking | The anonymous usage events (a check-in saved, an import finished, and so on). |
| **Usage Data → Other Usage Data** | Yes: **Analytics**, not linked, not tracking | PostHog's lifecycle events (installed, opened, backgrounded). Declared in the SDK's privacy manifest. |
| **Diagnostics → Crash Data** | Yes: **Analytics**, not linked, not tracking | Declared in the SDK's privacy manifest (PLCrashReporter), so the label matches it even though Steady doesn't turn PostHog's crash reporting on. |
| **Identifiers → User ID** | Yes: App Functionality, not linked, not tracking | RevenueCat's random per-install ID. RevenueCat's guidance says it needn't be declared; Apple's "User ID" includes any assigned user ID, so Steady declares it (`docs/technical_decisions.md`, "The coach is paid; everything on the phone is free"). |
| **Purchases → Purchase History** | Yes: App Functionality, not linked, not tracking | RevenueCat's SDK (purchase records) and Steady's proxy (the signed transaction and its original transaction id, kept with App Attest key hashes up to 30 days unused). Its "not linked" is a judgment call: see below the table. |
| **User Content → Photos or Videos** | Yes: App Functionality, not linked, not tracking | From 1.2.0: a meal photo, shrunk and with EXIF and GPS dropped, sent through the proxy to Anthropic for an estimate (`docs/PRIVACY.md`, "Food estimates"). A described meal's text is under Health, with the rest of the food data. |
| **Contact Info, Location, Financial Info, etc.** | No | Nothing else leaves the phone. |

"Not linked to identity": there are no accounts, no email, no name. The proxy keeps the App
Attest key id and its daily counts, but no message content, so the two are never stored
together. Anthropic, which does keep the content (up to 30 days, longer only if its safety systems flag
a conversation or the law requires it), gets **no identifier from Steady**: no per-device id
or anything else the proxy adds. (What the person types goes as written, so it can contain
whatever they choose to say.) The proxy sent a hash of the key id as `metadata.user_id` until steady-backend#10
(2026-11-17) removed it, precisely so this answer holds. Adding any per-device id to
Anthropic requests again means changing Health, Fitness and Other User Content to "Linked to
you" first. An IP address is seen in transit only, never kept, and not used for location.

Purchase History "not linked" is a **judgment call**: the original transaction id is a stable
purchase id, and Apple's "User ID" includes an assigned id. It's declared not linked for the
same reason as the rest: no accounts, no name or email, and the proxy never stores the purchase
id with message content (it keeps none). RevenueCat's ids are anonymous, with no customer
attributes. If that reading changes, Purchase History becomes "Linked to you".

**Settled 2026-11-17** (formerly open questions):

- Device ID for the App Attest key id: declared (above). It covers RevenueCat's IDFV too.
- Craving check-ins: under Health (they read as health data, the same reason they stay off
  iCloud). Their reasons are a fixed list, not free text, so they aren't "Other User
  Content"; typed coach messages are.
- Check-in statuses (logged, partial, skipped): under Health with the rest of the week
  context; there's no closer Apple category.
- "Collected" rests on Anthropic's 30-day retention. If Steady ever moves to zero data
  retention with Anthropic, revisit.

**Checked 2026-12-14 (workout week, #296): decided; the answer must be entered before the workout week ships.**
Workouts are read from Apple Health on the iPhone, and the plan, links and "yes" answers stay in
device-only files. None of that goes to the proxy or Anthropic, and the reminders are local
notifications. What does go to PostHog, if usage sharing is on: `workout_plan_saved` (`items` 1 to 5,
`from`, a label for where it was saved), `workout_answered` (`yes`) and
`workout_reminders_changed` (`morning`, `evening`, yes/no each) and `workout_logged` (`from`, `source`,
`minutes` yes/no; #343). Never a workout's type, name, time
or day. The App Privacy answers in App Store Connect haven't been changed yet (see below).
- **Decided 2026-12-14: keep `workout_answered` and declare Fitness for Analytics** (not linked
  to identity, not used for tracking). `workout_answered` says whether a planned workout happened,
  and `workout_plan_saved` carries how many items a plan has, so both count as Fitness data
  collected for Analytics. The table above has the row. It applies from the first build that
  records the workout events; until then nothing about workouts is collected.
- **Entered 2026-12-19, by Jordan:** Fitness is Analytics and App Functionality in App Store
  Connect (App Privacy). `workout_logged` is the same kind of data (a yes/no and fixed labels), so it
  needs no new row.
- **Checked 2026-12-21 (My meals, #371): no new answer.** `meal_saved` (`items`, `from`) and
  `meal_logged` (`items`, `portion`, `from`) are counts and fixed labels, the same kind of Product
  Interaction data already declared for Analytics (not linked, not tracking), like `food_logged`. A
  meal's name, items and numbers never leave the phone (not the proxy, Anthropic, Open Food Facts or
  CloudKit) and nothing is sent that isn't already covered. Nothing to enter in App Store Connect.
- **Checked 2026-12-23 (weekly promises, #407): no new answer.** `promise_saved` (`how`: made, kept,
  fresh or edited) and `story_shared`'s `promise` (yes/no) are fixed labels, Product Interaction data
  already declared for Analytics. The promise's words never leave the phone (not the proxy, Anthropic
  or CloudKit). Nothing to enter in App Store Connect.
- **Checked 2026-12-23 (reminder answer, #396): no new answer.** `checkin_reminder_answered` (`on`,
  `from`) is a yes/no and a fixed label, Product Interaction already declared for Analytics.
- **This holds only while workouts stay out of the coach's week context.** If they go in, change
  Health and Fitness here, `docs/PRIVACY.md`, the consent copy and `CoachConsent.currentVersion` first.

**Decided 2026-12-23 (Groups, #408): not entered yet.** Enter these when the first version with
Groups is submitted, not before: until then nothing about Groups is collected. Groups stores data with
a member ID and a name, so what it collects is **Linked to you**. All of it is App Functionality and
none is used for tracking.

| Data type | Today | With Groups | Why |
|---|---|---|---|
| **Contact Info → Name** | Not declared | **Linked** | The name someone chooses. |
| **Contacts → Contacts** | Not declared | **Linked** | Who is in a group with whom. Apple's definition includes a "social graph". Steady never reads the address book. |
| **Identifiers → User ID** | Not linked | **Linked** | The member ID. |
| **Identifiers → Device ID** | Not linked | **Linked** | The push token for waves. |
| **Health & Fitness → Health** | Not linked | **Linked** | Stones are check-in statuses, already declared as Health. |
| **User Content → Other User Content** | Not linked | **Linked** | Group names, waves and reports. |
| **Other Data → Other Data Types** | Not declared | **Linked** | The time zone, for quiet hours. |

- Everything else stays as it is: Fitness, Photos or Videos, Purchase History and the usage events
  aren't linked. Usage events about Groups must never carry a name, member ID or group ID.
- The label is per data type, so Health, User ID, Device ID and Other User Content will read "Linked
  to you" for the coach and food estimates too, though they aren't linked. Declaring them "not linked"
  because only one feature links them would be under-declaring.
- The coach's "not linked" reasoning above still holds, and depends on the App Attest key never being
  stored or logged with a member.

**Settled 2026-12-12** (1.2.0, #204):

- Food estimates: a described meal's text and the estimate are Health, like the rest of the
  food data; the photo is Photos or Videos. Audio is never collected (speech-to-text runs on
  the iPhone).
- Barcode lookups (Open Food Facts) add no data type. The number identifies a product, not the
  person, and what it says about the person (what they ate) is already declared as Health.
- Read a label and saved foods stay on the phone, so they add nothing.
- Health, Fitness (steps), Other User Content and Photos or Videos are App Functionality only: no
  Health value or anything the person wrote reaches the usage events.

## 7. External testers and Beta App Review

- [ ] TestFlight → External Testing → **+** → new group (for example "Friends"), add testers
      by email or enable a public link.
- [ ] Add build 1.0.0 (1) to the group → **Submit for Review**. The first build of a version
      goes through Beta App Review (usually within a day or two); later builds of the same
      version often don't.
- [ ] Record Apple's response on the TestFlight issue, especially anything about guideline
      5.1.3.

## 8. App Store submission

App Store Connect → the app → **+ Version** (1.0.0), then:

- **Build:** the latest build from freshly pulled `main` (`scripts/build-ios-ipa.sh --pull
  --bump`), uploaded and processed.
- **Screenshots:** the 6.9-inch iPhone set (1320×2868), showing the app in use. iPhone
  only (`TARGETED_DEVICE_FAMILY = 1`), so no iPad set.
- **Promotional text / description / keywords:** a starting point, edit freely:
  - **Name:** Steady (30 max). **Subtitle:** "Track calmly, see your week" (30 max).
  - **Keywords** (100 max): `calorie,tracking,check-in,steps,weight trend,cravings,coach,
    habit,health,food log`. Never another app's name (guideline 2.3.7): "Cal AI" belongs in
    the description, as what Steady imports, not in the keywords.
  - **Description:** "Steady sits next to the food tracker you already use. Connect Cal AI
    to Apple Health, or import a Cal AI PDF export, to see what you ate beside what you
    burned, your steps and your weight trend from Apple Health. Each evening, a one-tap check-in records how tracking went:
    logged, partial or skipped. No streaks, no red marks. When a craving hits, a short
    guided check-in helps you pause. And if you turn it on, Charles, an AI coach powered by Claude, looks
    back on your week with you; its conversations go to Anthropic only to write its
    replies, and are saved only on your iPhone. No account: everything else stays on your
    iPhone and in your own iCloud."
- **With 1.4.0, change by hand in App Store Connect** (#433): the description's coach line (above),
    the review notes' way to the coach (§5), and the subscription group's and both plans'
    descriptions, which say "coach" ("Charles, your AI coach"; keep "AI coach", so it's clear what's
    sold). Then match them in `app/ios/Products.storekit`. Any screenshot showing the Coach tab.
- **Support URL:** `https://github.com/jnnabugwu/steady/issues`. **Privacy Policy URL:**
  as in §5 (the same address as Settings → Privacy).
- **App Review Information:** sign-in required **off**; contact details in App Store
  Connect only (never in this repo); notes as in §5 (the six 2.1 answers), with the §5
  screen recording attached. Without them, a new app gets a 2.1.0 rejection asking for
  exactly these.
- **App Privacy:** as in §6.
- **Age rating:** answer the questionnaire as it applies: health and wellness topics yes
  (calories, weight, cravings, with help lines), no medical treatment, no user-generated
  content shared with others, no web access. The coach is a hosted AI chat assistant
  (Claude, by Anthropic, through Steady's proxy) limited to the person's own tracking, with
  guardrails on the proxy: if the questionnaire asks about AI chatbots or AI-generated
  content, answer yes and describe it that way. Unrestricted chat with an AI can push the
  rating up; the coach is scoped to the person's tracking and refuses off-topic or unsafe
  requests (#154 evaluates that), which is the case to make.
- **Content rights:** no third-party content (the Cal AI export is the user's own file).
- **Pricing and availability:** as you choose; nothing in the app depends on a storefront.

A new account's first review can sit in "Waiting for Review" for several days. Release
"Manually" if you want to pick the day it goes live after approval.

