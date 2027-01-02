# Steady Privacy Policy

Effective 27 December 2026.

Steady is an app for iPhone and Mac that shows your daily calories and a simple end-of-day
check-in. This policy describes what the app does with your data.

## The short version

- Steady has no accounts of its own. Your Apple ID and iCloud are the only account.
  Groups, if you join one, uses a name you choose and a random ID, with no email or password.
- Your data stays on your devices and in your own private iCloud storage. The developer
  can't see it. Groups is different: see "Groups".
- There are a few exceptions, each described below. The first is the coach, and only if you turn it on. Then what a conversation needs
  goes through one small Steady server, which keeps none of it, to Anthropic, the company
  that makes the Claude model the coach uses, only to write the coach's replies. See
  "Coach" below. From version 1.2.0, food estimates work the same way, and only if you allow
  them: see "Food estimates".
  Reading a workout plan, planned for version 1.4.2, will too: see "Reading a workout plan".
- The second is anonymous usage events, on unless you turn them off: that something
  happened, such as "a check-in was saved" or "the Week screen was opened", with a few
  yes/no answers, labels or counts (such as seconds spent on a screen), so the developer can
  see what's used. Never a Health value or a calorie amount, what a craving was about, or
  anything you write (see "Anonymous usage events").
- From version 1.2.0, scanning a barcode on iPhone sends the barcode's number to Open Food
  Facts, a free, open food database, to look the product up, and searching for a food sends
  the words you search for; each with what any web request carries (the app's name and your
  IP address) and no account or ID. See "Scanning a barcode or searching for a food".
- The coach is a subscription. If you subscribe, the purchase goes through Apple and
  RevenueCat, a purchase service, under a random ID with no sign-in, and Steady's coach server
  checks Apple's signed record of it. Neither RevenueCat nor Steady's server gets your name,
  email or Health data. See "Subscription".
- From version 1.4.0, if you join a group, your friends in it see the name you choose and your
  stones for the week, and Steady's server keeps them. It's off until you agree. See "Groups".
- No ads and no tracking. Nothing is ever used for advertising.

## What Steady stores

- **Calories eaten.** When you import a Cal AI PDF export, Steady reads each day's total
  calories eaten and saves those daily totals. The PDF itself isn't kept. On iPhone, calories
  eaten can also come from Apple Health (see below); those aren't saved by Steady, and
  neither is food you log in Steady (from version 1.2.0), which goes into Apple Health.
- **Check-ins.** Your end-of-day status for each day (logged, partial or skipped).

This data is stored on your device and in your own private iCloud storage (the CloudKit
private database for your Apple ID), so your iPhone and Mac stay in sync. Only you can access
your private iCloud data; the developer can't. If your device isn't signed into iCloud, your
data stays only on that device until you sign in.

From version 1.2.0, on iPhone, a meal waiting for its estimate (when you logged it, the words
you typed or said about it, and the estimate once it comes back) is kept **on that iPhone**
only, like craving check-ins: not in iCloud storage, and not synced to your other devices.
iOS includes it in an iCloud Backup of the phone like any other app data. It's deleted when
you save the meal to Apple Health or throw it away, and after 24 hours at the latest.

From version 1.2.0, on iPhone, the foods you save to log again (each one's name, amount,
calories, protein, carbs and fat, whether its numbers were an estimate, and when you saved it)
are kept **on that iPhone** only, in the same way: not in iCloud storage, not synced to your
other devices, and included in an iCloud Backup of the phone like any other app data. Editing
or deleting a saved food never changes food already in Apple Health. You can delete them all
in Settings → Saved foods. The recent foods shown next to them aren't saved anywhere: Steady
reads them from the food it wrote to Apple Health in the last 30 days.

From the version with My meals (after 1.3.3), on iPhone, the meals you create (each one's name, the
foods in it with their amounts, calories, protein, carbs and fat, whether each number was an estimate,
and when you saved it) are kept **on that iPhone** only, the same way as saved foods: not in iCloud
storage, not synced to your other devices, and included in an iCloud Backup of the phone like any other
app data. Nothing about a meal is sent anywhere. Logging one saves its foods to Apple Health, with the
meal's name, so Today can show it as one meal; changing or deleting a meal never changes food already
in Apple Health. You can delete them all in Settings → Saved foods and meals.

## Weekly promises

From the version with weekly promises, on iPhone, the one promise you write for a week is kept **on
that iPhone** only: not in iCloud storage, not synced to your other devices, and included in an iCloud
Backup of the phone like any other app data. It isn't sent to the coach, to Anthropic or to Steady's
server. If the evening reminder is on, the notification shows your promise, so it can appear on your
lock screen. Your daily answer is saved as that day's check-in, like before. If usage sharing is on,
saving a promise is one anonymous event that says only whether it's your first, last week's again, a new one
or a change to this week's, never the words. The JSON data export includes them. Deleting the app removes them.

## Getting started

The first time you open Steady on iPhone, a short introduction asks a few questions, each of
which you can skip: how you track what you eat, what your week looks like, what gets in the
way of logging, how you'd like the coach to talk to you, and anything else the coach should
know. If you're updating from an earlier version of Steady, you see it once too, on the
first launch after the update.

Steady keeps your answers, and whether you've finished the introduction:

- If you tap "Not now", the introduction is done: it doesn't come back on its own, and the
  answers you gave so far are kept.
- If you close the app partway through, Steady also keeps the screen you were on, and the
  introduction picks up there the next time you open the app.

Where your answers go:

- They're stored **on that iPhone** only, in the app's own storage, like craving check-ins:
  not in iCloud storage, and not synced to your other devices. iOS includes them in an
  iCloud Backup of the phone like any other app data. Deleting the app removes them.
- **For now they aren't sent anywhere**: not to the coach, not to Anthropic, not to Steady's
  coach server. If a later version lets the coach use them, Steady will say so and ask for
  your permission again before anything is sent.
- "Where did you hear about Steady?" isn't stored. The answer is sent as one anonymous usage
  event, unless you've turned usage sharing off (see "Anonymous usage events").

## Asking for a review

After a few check-ins, Steady may ask iOS to show Apple's review prompt. Steady keeps how many check-ins
you had when it asked, on your iPhone only, so it asks at most twice. Apple doesn't tell Steady whether
the prompt appeared or what you answered. A review you write goes to the App Store, under Apple's terms.

## Craving check-ins

On iPhone, when you use "Having a craving?", Steady records each finished check-in: when it
started and ended, how strong the craving was (1 to 5) at the start and, if you said, at the
end, what you said was behind it (for example bored or tired), whether you took a
breathing exercise (before version 1.4.0, the guided minute), and how it ended (having it, it
passed, not sure, or hungry). It doesn't record which exercise you picked, what food it was,
calories, your location or any notes.

- Craving check-ins are stored **on that iPhone**, in the app's own storage. Steady doesn't
  put them in iCloud storage or sync them to your other devices, and the Mac app doesn't
  have them. If your iPhone backs up to iCloud (Settings → [your name] → iCloud → iCloud
  Backup), iOS includes them in that device backup like any other app data, so they come
  back if you restore your phone from it.
- You can delete them at any time in Steady's Settings → Cravings → "Delete craving
  history". Deleting the app also removes them from the iPhone; an earlier iCloud Backup of
  the phone may still contain them until that backup is replaced or deleted.
- They aren't included in the data export.
- They're never shared with anyone, with one exception: if you turn on the coach, a coach
  conversation sends that week's craving check-ins to Anthropic, only to write the coach's
  replies (see "Coach"). They're never used for advertising.

## Groups

From version 1.4.0, on iPhone, you can join a small private group of up to 8 friends who see
each other's stones for the week. Groups are **off until you agree**: the first time you create or
join one, Steady shows what it sends and asks first. Unlike the rest of Steady, this information is
kept on Steady's server, where the developer can see it. If you never use Groups, none of this
applies to you.

**What Steady's server keeps:**

- the name you choose (it doesn't have to be your real one), and a random member ID;
- a scrambled form (a hash) of a secret your iPhone uses to prove it's you. The secret itself stays
  in your iPhone's Keychain, and in iCloud Keychain if you use it;
- the groups you're in, when you joined, and each group's name, who runs it and its settings (how long
  someone can be away, and who takes over);
- if Steady took you out of a group because you hadn't opened it for a while, that group's name and
  the day, until the app has told you or for 6 months;
- a scrambled form of each group's invite code, until it expires after 7 days, is replaced or is
  turned off;
- your stones: for each day, whether your check-in was full or partial. **A skipped day is never
  sent**, so it looks the same as a day you didn't answer;
- who waved at whom, and on which day;
- from the version of Steady where a wave can carry one, the line or sticker sent with it. You pick it
  from a fixed list: there's nothing to type;
- the days you first and last used Groups;
- if wave notifications are on, the address Apple gives your iPhone for notifications (a push
  token), whether that's a test version of Steady, your time zone, so they're quiet at night, and the
  last day one was sent, so there's at most one a day;
- reports, described below;
- counts of requests for up to a day, to stop misuse. To stop people guessing invite codes, that
  includes a scrambled form of the IP address they come from.

**What stays on your iPhone:** that you agreed, whether wave notifications are on and the address the
server has for them, which days you waved (and the line or sticker you sent) or were waved at, and
which notifications you've seen,
with random IDs and no names. It's kept like craving check-ins: not in iCloud storage, not synced, and
included in an iCloud Backup of the phone. Your member ID, its secret and the invite codes of groups
you run are in the Keychain (and iCloud Keychain, if you use it), which stays when you delete the app.

**Stickers you unlock:** your iPhone works out which ones you have from your check-ins and the day you
first used Groups. That list stays on your iPhone, in the phone's own iCloud Backup if you use it, and
is deleted with your group data. The server learns about a sticker only when you
send it with a wave.

**What's never sent to a group:** calories, food, weight, steps, workouts, cravings, coach
conversations and the words of your promise. Steady doesn't read your contacts.

**Who can see it:** people in your groups see your name and your stones, and you see theirs. The week you
join a group shows from its Friday, even the days before you joined; no earlier week does. Someone you
wave at sees that you did, and the line or sticker you sent with it. Nobody else in the group sees
either. The developer can see what's on the
server, and looks only to handle a report, fix a problem or answer you. It isn't sold, used for
advertising, or sent to the coach or Anthropic.

**Invite links** open a page on the developer's website, jnnabugwu.dev, if Steady isn't installed. The
code is in the part of the link that browsers don't send, so the website never receives it. The page
has no analytics. Like any website, it's sent your IP address.

**Who stores it:** [Neon](https://neon.com/privacy-policy) hosts the database in the United States.
Steady's server runs on [Vercel](https://vercel.com/legal/privacy-policy), and the daily counts are
kept with [Upstash](https://upstash.com/trust/privacy.pdf). Wave notifications go through Apple,
with the name of the person who waved, the line they sent or that they sent a sticker, and nothing
about anyone's week. When someone sends a report, an email service ([Resend](https://resend.com/legal/privacy-policy)) tells the developer, with the
report's ID and reason and no name.

**How long it's kept:**

- Stones and waves are deleted after 8 weeks, a wave's line or sticker with it.
- Leaving a group hides your stones from it at once. Leaving your last group deletes your stones and
  waves.
- If you don't open Steady for a while (1, 2 or 3 months, chosen by whoever runs the group), you're
  taken out of the group, the same as leaving it.
- If you don't use Groups for 6 months, your member and everything in it is deleted.
- Deleted information can stay in the database's backups for up to 7 days more.

**Deleting it:** Settings → Groups → "Delete my group data" removes your name, memberships, stones,
waves, push token and any reports about you. It also takes back your agreement, so joining a group
again starts with what's shared. A group you ran passes to another member,
or is deleted if nobody is left. Deleting the app doesn't do this, so use the button first, or
contact us. Two things can stay: a report you sent, without saying who sent it; and, if you were
banned, the ban (below).

**Reports and bans:** you can report a member's or a group's name. A report keeps the reason you
pick, the name as it was, who it's about, who sent it and when. We look within 2 days. The person
isn't told who reported them. Reports are deleted 30 days after they're handled. We can change a
name, or ban someone from Groups. A ban deletes everything of theirs listed above and keeps only the
scrambled form of their secret, the day and the reason, for one year, to make it harder to rejoin.
Steady shows them a short code: if they think it's a mistake, they can email us with it. A ban
doesn't affect the rest of Steady.

## Coach

From version 1.4.0 the coach is called Charles in the app. He's the same AI coach: what's sent,
where it goes and what's kept didn't change. He isn't a person.

On iPhone, Steady's coach talks with you about your week: what you logged, your check-ins,
your steps and your craving check-ins. It's powered by Claude, an AI model made by
[Anthropic](https://www.anthropic.com). The coach is **off until you turn it on**: the first
time you open it, Steady shows what it sends and asks first, and nothing is sent unless you
tap "Allow and continue". It also needs a subscription (see "Subscription"). You can turn it
off any time in Settings → Charles (Settings → Coach before 1.4.0), which stops it sending anything at once, including a reply
that's still coming in.

**What's sent, and only while the coach is on:**

- each day's check-in for the week the conversation is about (logged, partial or skipped);
- calories eaten (other apps' total in Apple Health, or the one from your Cal AI import, plus,
  from version 1.2.0, any food you logged in Steady), steps, active energy and resting energy
  from Apple Health (not protein, carbs or fat);
- your craving check-ins for that week: how many, and the time of day, plus what you said
  was behind them in the weekly check-in;
- what you type to the coach, and its replies so far in the conversation.

Weight isn't sent. Your answers to the introduction's questions (see "Getting started")
aren't sent either, including how you'd like the coach to talk to you and anything else you
said it should know: for now they stay on your iPhone. Nothing is sent from Steady's other
screens, only from a coach conversation.

**Where it goes:** each reply is a request from your iPhone to Steady's coach server, which
passes it on to Anthropic's API and streams the reply back. Steady's server doesn't keep
what's in the conversation: it doesn't store or log what you said or what the coach
replied. To stop misuse, each request carries an Apple App Attest signature proving it comes
from the genuine Steady app on a real iPhone, and the server counts requests per iPhone for a
daily limit; neither identifies you. Each request also carries Apple's signed record of your
subscription, which only Steady's server sees (see "Subscription"). In a TestFlight or App
Review copy of Steady it also carries Apple's signed record of the install (the app, its version
and when it was installed), so testers don't need to subscribe.

Anthropic receives this only to write the coach's replies. Steady's server adds nothing that
identifies you or your iPhone: it doesn't pass on the App Attest key or any other identifier.
What you type to the coach is sent as you wrote it.
Under its API terms it deletes it
within 30 days and doesn't use it to train its models. It may keep a conversation longer
only if its automated safety systems flag it (up to two years) or the law requires it.
Sources: Anthropic's
[commercial data retention policy](https://privacy.claude.com/en/articles/7996866),
[API and data retention](https://platform.claude.com/docs/en/manage-claude/api-and-data-retention)
("How Anthropic approaches data retention") and its
[privacy policy](https://www.anthropic.com/legal/privacy). Nothing sent to the coach is ever
used for advertising.

- Your conversations with the coach (the transcript and a short summary of each session)
  are saved **only on that iPhone**, like craving check-ins. Steady doesn't put them in
  iCloud storage or sync them to your other devices, and the Mac app has no coach. If your
  iPhone backs up to iCloud, iOS includes them in that device backup like any other app
  data.
- Whether you turned the coach on is also kept only on that iPhone (and in its device
  backup, the same way).
- You can delete your conversations at any time in Steady's Settings → Charles → "Delete
  conversations" (before 1.4.0, Settings → Coach → "Delete coach history"). Turning the coach off doesn't delete them. Deleting the app also removes them
  from the iPhone; an earlier iCloud Backup of the phone may still contain them until that
  backup is replaced or deleted.
- The data export (JSON) includes each coach session's date, kind (weekly check-in or chat)
  and summary, not the full transcript. A summary may mention numbers the coach talked
  about, such as your steps.
- The coach isn't medical advice and can't diagnose or treat anything. It won't set calorie
  targets, weight goals or diets. For questions about your health, talk to a doctor.

## Food estimates

From version 1.2.0, on iPhone, Steady can estimate a meal from a photo you take or from what
you type or say about it. Estimates are **off until you allow them**: the first time you ask
for one, Steady shows what it sends and asks first, and nothing is sent unless you tap "Allow
and continue". This is its own permission, separate from the coach's. Estimates need a
subscription (see "Subscription"). Adding food by hand never sends anything to Steady's server
or Anthropic.

**What's sent, and only for an estimate:** the photo, or the words you typed or said about the
meal, plus your iPhone's language and region, so the estimate uses your units. Nothing else:
no Apple Health data, no check-ins, no craving check-ins, and nothing from "Getting started".

- **Your voice stays on your iPhone.** Speech is turned into text on the iPhone; the audio is
  never stored or sent.
- **A photo stays on your iPhone only while its estimate is waiting**, a day at most, then
  it's deleted. If an estimate fails, the photo is kept for Try again until it's answered.
  Steady never saves it to your photo library, and it's shrunk (to about 1 megapixel) and
  stripped of its location and camera details before it's kept or sent. While it waits, it's
  a file in Steady's temporary storage on that iPhone, left out of your device backup and
  never in iCloud. It's also deleted if you discard the meal or check it, and any photo still
  there after 24 hours is deleted the next time you open Steady. iOS may clear it sooner; the
  meal then says so, and you can add it by hand.
- **The camera** is used only on the Snap a photo screen, after you agree to estimates and
  allow it on iOS's own camera prompt. Steady explains why before that prompt. No sound is
  recorded. **Choosing a photo instead** uses iOS's photo picker: Steady sees only the photo
  you pick, and never asks for access to your photo library.
- **Where it goes:** through Steady's server, which keeps no copy (it doesn't store or log the
  photo, the words or the estimate), to Anthropic, only to estimate the meal. The same App
  Attest signature and subscription record as the coach's requests go with it (see "Coach"
  and "Subscription"), and the server counts estimates per subscription for the daily limits:
  5 photo estimates and 15 described meals a day.
- **Anthropic's retention** is the same as for the coach: under its API terms it deletes it
  within 30 days and doesn't use it to train its models. It may keep it longer only if its
  automated safety systems flag it (up to two years) or the law requires it. The sources are
  under "Coach".
- **Nothing is saved to Apple Health until you check it.** You see every item and number, can
  change any of them, and only what you save goes to Apple Health (see "Apple Health").
- **While an estimate is on its way,** the meal waits on your iPhone (what you typed or said,
  when, and the estimate once it's back), in a file kept only on that iPhone and in its device
  backup, never in iCloud. It's removed once you check it, discard it, or after 24 hours.
  Today shows it as waiting, but until you check it, it isn't counted anywhere: not in
  Today's totals, not in the coach's week.
- **When an estimate is ready** and you're not in Steady, your iPhone shows a notification
  saying which meal it is, its items and calories, if you allow notifications. Steady asks
  once, after your first estimate. It's made on the iPhone itself; nothing about it goes to
  Steady's server, Apple's push service or anyone else. You can turn it off in the iPhone's
  Settings → Notifications → Steady (the same switch as the check-in reminder's).
- Whether you allowed food estimates is kept only on that iPhone (and in its device backup),
  like the coach's. You can turn them off any time in Settings → Food estimates, which stops
  them sending anything at once.

## Reading a workout plan

**Planned for version 1.4.2. No released version of Steady does this yet.** On iPhone, Steady
will be able to turn a workout plan you already have into workouts you can open and log. You can
bring it in as a photo or screenshot, a PDF, pasted text or by saying it. Reading a plan is **off
until you agree**: the first time, Steady shows what it sends and asks first, and nothing is sent
unless you tick the box and tap "Agree and continue". This is its own permission, separate from
the coach's and food estimates'. It needs a subscription (see "Subscription"). Typing a plan in,
changing it, following it and logging are free and send nothing to Steady's server or Anthropic.

- **What's sent, and only to read a plan:** the words in your plan, plus your iPhone's language
  and region. The words go as written, so if your plan has a name, an injury or anything else
  personal in it, that goes too.
- **Photos, PDFs and recordings aren't sent.** They're turned into words on your iPhone, and only
  the words go.
- **Steady doesn't add** your name, your Apple Health data, your check-ins or what you lift.
- **Where it goes:** through Steady's server, which keeps no copy (it doesn't store or log the
  plan's words or the workouts that come back), to Anthropic, whose AI, Claude, sorts the words
  into days and exercises. The same App Attest signature and subscription record as the coach's
  requests go with it, to Steady's server only (see "Coach" and "Subscription"), and the server
  counts plans read per subscription for a daily limit.
- **Anthropic's retention** is the same as for the coach: under its API terms it deletes the words
  within 30 days and doesn't use them to train its models. It may keep them longer only if its
  automated safety systems flag them (up to two years) or the law requires it. The sources are
  under "Coach".
- **What you log stays on your iPhone.** Your plan's workouts and exercises, and the weight and
  reps of each set, are kept **on that iPhone** only, like the rest of your workout plan (see
  "Workouts" under "Apple Health"): not in iCloud storage, not synced, included in an iCloud
  Backup of the phone like any other app data, and never written to Apple Health. They aren't in
  the data export.
- Whether you agreed is kept only on that iPhone (and in its device backup), like the coach's.
- Steady copies your plan. It isn't a trainer or a doctor, and it can't tell whether a plan is
  right for you.

## Reading a nutrition label

From version 1.2.0, on iPhone, Steady can read a food's Nutrition Facts label with the camera
(+ → Read a label). It's free, it isn't a food estimate, and it needs no permission beyond the
camera's.

- **Everything happens on your iPhone.** Apple's text recognition reads the label on the
  iPhone. Neither the photo nor the text read from it is sent anywhere, to Steady's server or
  anyone else.
- **The photo isn't kept.** It's held in the iPhone's memory only while it's read, then
  dropped: never saved to a file, to your photo library or to Steady's data.
- **Nothing is saved to Apple Health until you check it.** You see every number, fill in any
  Steady couldn't read, and choose how many servings; only what you save goes to Apple Health
  (see "Apple Health").

## Scanning a barcode or searching for a food

From version 1.2.0, on iPhone, Steady can scan a packaged food's barcode (+ → Scan a barcode),
or search for a food by name (+ → Search foods), and look it up in
[Open Food Facts](https://world.openfoodfacts.org), a free, open database of food products
that its contributors build. Both are free, neither is a food estimate, and scanning needs no
permission beyond the camera's.

- **The scan happens on your iPhone.** Apple's barcode scanner reads the camera's picture on
  the iPhone. No photo is taken or kept.
- **What's sent, and to whom:** the barcode's number (such as 0009800895250), straight from
  your iPhone to Open Food Facts, to look the product up. No account, no name, no ID for you or
  your iPhone, and nothing about you or what you've logged. The request names the
  app (Steady and its GitHub address), as Open Food Facts asks apps to. Like any website, Open
  Food Facts receives your IP address with the request; how it handles it is in its
  [privacy policy](https://world.openfoodfacts.org/privacy). It doesn't go through Steady's
  server, and Steady doesn't keep the barcode.
- **Searching:** as you type, Steady shows the saved and recent foods on your iPhone whose
  names match; nothing is sent for that. Only when you tap Search do the words you typed go,
  straight from your iPhone, to Open Food Facts' search service (search.openfoodfacts.org),
  with your iPhone's language, the same app name and, like any web request, your IP address.
  No account, no ID, and never your saved foods, recent foods or anything you've logged. Steady
  doesn't keep your searches. Choosing a product looks it up by its barcode, as above.
- **Nothing is saved to Apple Health until you check it.** You choose how much you ate and see
  every number, which you can change, before anything is saved (see "Apple Health").
- Product data is © Open Food Facts contributors, under the Open Database License. Steady
  credits it on the review screen and in Settings → About.

## Subscription

On iPhone, the coach (coach chat and the weekly coach check-in) is an auto-renewable
subscription, which food estimates need too, and so will reading a workout plan (planned for
version 1.4.2). Everything else in Steady is free. You buy, manage and cancel it through Apple,
with your Apple Account. Steady never sees your payment details, and the app keeps no record
of its own about your subscription: the App Store is the record.

A subscription includes up to 15 coach chat messages a day. The weekly coach check-in has its
own allowance and doesn't count against the 15. The daily count resets at midnight UTC; the
app shows when that is in your local time.

**RevenueCat.** Steady uses [RevenueCat](https://www.revenuecat.com/privacy/) to handle
purchases: showing the plans, buying, restoring, and checking whether your subscription is
active.

- RevenueCat identifies this install by a random ID it makes. There's no sign-in, and
  Steady doesn't give it your name, email, Apple ID, any Health data, anything from the coach,
  or any advertising or attribution identifier.
- It receives your purchase records from Apple (which plan, when it was bought and renews,
  its price and country), your device type and iOS version, and Apple's identifierForVendor,
  an ID Apple gives each app developer for a device, which RevenueCat's iOS SDK sends with
  every request.
- RevenueCat processes this for Steady under its standard data processing agreement, and
  stores it on Amazon Web Services in the United States. It's never used for advertising.

**Steady's coach server checks the subscription.** Each coach request carries Apple's signed
record of your subscription (a StoreKit signed transaction), so Steady's coach server can
check that it's genuine and active. It goes to Steady's server only, never to Anthropic. It
contains the product (monthly or yearly), the purchase and expiry dates, the price and
currency, the App Store country, and Apple's transaction IDs, including the original
transaction ID, which stays the same across renewals. It contains nothing about you: no name,
email or Apple ID.

Steady's server keeps:

- the subscription's original transaction ID, with hashes of the App Attest keys (see
  "Coach") that used it, so one subscription works on up to 5 devices. Each key's hash is
  dropped after 30 days unused;
- how many coach requests the subscription made today and this week, for the limits above;
- Apple's answer about the subscription's status, for 24 hours.

About once a day, the server asks Apple's App Store Server API for the subscription's status,
so a refunded subscription stops working. Its logs hold only a short hash (12 characters) of
the subscription's ID and whether it was bought in the App Store or Apple's test environment,
never the signed transaction or its IDs. None of this is kept with what you said to the coach
or what it replied: the server doesn't keep those at all.

## Apple Health

On iPhone, with your permission, Steady reads your daily steps, active energy, resting
energy, weight and calories eaten (dietary energy, which apps like Cal AI can write to Apple
Health) from Apple Health and shows them in the app, and, from version 1.2.0, once you log
food in Steady and allow it, protein, carbs and fat. Weight shows as a smoothed trend and that day's reading.
When another app (like Cal AI) has written calories eaten to Apple Health for a day, the
iPhone shows that total in place of one you imported from a Cal AI PDF; from version 1.2.0,
food you log in Steady is added to whichever of the two the day has. The imported total stays as it was, and
it's what your Mac shows. Steady:

- reads them fresh from Apple Health each time and doesn't save them, so Steady never puts
  them in its iCloud storage or in its own data on the iPhone (and so they aren't in Steady's
  part of an iCloud Backup or in the data export);
- writes two things to Apple Health, and only when you save them: a weight you log in
  Steady (Log weight, on Today's weight card), and, from version 1.2.0, food you log in
  Steady: each item's calories, its protein, carbs and fat when you add them, its name and
  amount, and whether its numbers were an estimate you checked before saving. They go into
  Apple Health, not into Steady's iCloud storage or its own data. Steady asks for permission
  to write weight the first time you save one, and to write food the first time you save
  food. It only ever changes or deletes food it wrote itself, never what other apps wrote;
- never shares them with anyone, with two exceptions: if you turn on the coach, a coach
  conversation sends the week's daily totals (not weight, protein, carbs or fat) to
  Anthropic, only to write the coach's replies (see "Coach"); and a Story picture you make
  and share yourself (see below) shows the ones you switch on;
- never uses them for advertising. An export you make yourself (Settings → Export) includes
  a short summary of each coach session, and a summary may mention a number the coach
  discussed.

**Calorie calculator.** From version 1.4.2, the Week tab has a calculator that starts from your latest
weight in Apple Health and asks your height, age, sex, how active you are and whether you're pregnant or
breastfeeding. It works out a range on your iPhone. None of it, the range included, is saved, put in iCloud
or sent anywhere, and closing the screen forgets it. If usage sharing is on, Steady counts that you opened it
and that it gave an answer, never what the answer was.

**Workouts.** From the version with the workout week, on iPhone and with your permission, Steady also
reads your workouts from
Apple Health (the type, start, duration and energy of each) to show which planned workouts
happened this week. Same rules as above: read fresh each time, never saved by Steady, never put in
iCloud storage, and Steady never writes a workout to Apple Health. What Steady does keep, **on
that iPhone only**, like craving check-ins (not in iCloud storage, not synced, included in an
iCloud Backup of the phone like any other app data): your workout plan (the names you give and how
many times a week, and days if you set them), which of your Health workout types count toward which
plan item, the "yes" you give for a planned workout Health didn't record, and any workout you log
by hand (its name, the day, and the minutes if you give them; no calories, estimated or typed). A
"yes" or a logged workout is never written to Apple Health, and you can delete a logged workout from the Week
view. **Your workouts, plan, links, answers and logged workouts are never sent anywhere by
Steady**, with one exception planned for version 1.4.2: if you ask Steady to read a plan, and agree
first, that plan's words are sent (see "Reading a workout plan"). Otherwise they go nowhere: not to the coach, not to Steady's servers, and they never go into Steady's iCloud (CloudKit)
storage. The workout reminders are local notifications scheduled on the iPhone. The only other thing about
workouts that leaves the phone is the short list of anonymous usage events below (counts and
yes/nos), if usage sharing is on (see "Anonymous usage events"). If workouts ever go into the coach,
this policy, the App Privacy answers and the coach's consent are updated first.

Apple Health keeps its own copy of this data, and syncs it through iCloud if you've turned
on Health in iCloud. That's Apple's storage, managed in the Health app and your iCloud
settings, not Steady's. You can turn off Steady's access at any time in the Health app or in
Settings → Privacy & Security → Health. The Mac app doesn't use Apple Health.

**Videos with Charles.** From the version with these videos, on iPhone, Steady can
film a video with its tortoise, Charles, dancing on the preview. It asks for the camera, and for
the microphone for the video's sound (you can say no and film without it). The video is a
temporary file on your iPhone, and so is the copy with Charles added to it (made on the phone for the share sheet); both are deleted when you close that screen. If you tap Save to Photos, iOS asks to let Steady add to your library (it can't see your other photos), and the saved copy is yours to keep or delete. You can also choose a video you already have, through the system picker, which needs no permission. **Steady never sends it
anywhere.**

## Anonymous usage events

Steady sends anonymous usage events to [PostHog](https://posthog.com/privacy), an analytics
service, so the developer can see which features get used and where things go wrong. This is
on by default, in the App Store version and in TestFlight betas, and you can turn it off at
any time.

- **What's sent:** that something happened, with a few yes/no answers, labels or counts and
  nothing more. The events are: the app was installed, opened or closed; a check-in was saved
  (and whether it was logged, partial or skipped); a Cal AI PDF import finished (how many days
  it had) or failed; the craving check-in reached its end; whether the coach can run on this
  iPhone (and if not, why: it's switched off, or this iPhone can't be verified); where you
  heard about Steady, if you answer that question when you first open the app (one of: a
  friend or family, Instagram, Reddit, App Store search, TikTok, from Steady's founder, something else); which
  screen of that first-run introduction you left on, if you tap "Not now" (or that it isn't
  known, if your earlier answers couldn't be read); and, once per launch,
  whether Apple Health returned any steps and any calories eaten logged by another app in
  the last seven days (yes or no, not the amounts). From version 1.1.2, also: which of Steady's screens you open and
  how many seconds you stay on each, and whether you left it by leaving Steady or putting it
  in the background (the screen's name, such as "Today", "Week", "Every day", "Calorie calculator", "Notifications" or "Weekly recap", never what's on it or what you enter); which buttons you tap, by a fixed
  name such as "Talk now", "Talk to Charles", "Weekly recap" (last week's stack on Today, or the Week tab), the bell and that a notification was opened (never which one), "Share last week" (on the recap, and in earlier versions on Today), "Calorie calculator", "Show the range" (never what you entered, the range, or whether there was one) or the Week tab; which screens of the first-run introduction you
  reach, and that you finished it; whether you subscribed or chose "Not now" on the plans
  screen, and whether you allowed the coach, or (from version 1.2.0) food estimates, on its
  permission screen, with where you opened them from (such as Today or Settings); and, when a coach conversation ends, how many
  messages you sent and, for the weekly check-in, how many of its topics you reached (not
  what anyone wrote); and, from version 1.1.2, when you share a Story picture: whether you
  shared it, closed the share sheet without sharing, or iOS didn't say; for a completed share
  only, the kind of app it went to (Instagram, Messages, Photos or another app, never which
  other app); which of its switches were on (yes or no, never the numbers or the promise on it); from the version with the weekly recap, whether it was this week's or last week's (never its dates); and, from the version with the dancing Story video, which dance it had (still, two-step, hop or shimmy). From
  version 1.2.0, also: when you save food to Apple Health, either from Log food or in one tap
  from a saved or recent food in the + sheet, how you logged it (spoken, typed,
  photographed, added by hand, read from a label, scanned from a barcode, found by a search,
  saved food or recent food), how many items were saved, and whether you changed any item before saving
  (never what you ate, its name, an amount, calories or any other nutrition number). From
  the version with the workout week, also: when you save a workout plan, how many
  items it has and where you saved it from (first-run introduction, the short setup from Today,
  or editing later); whether you answered "Yes" or "Not today" for a planned workout (a yes/no that a planned workout was marked done, which the App Privacy label lists as Fitness for analytics, not linked to you); and
  whether each of the two workout reminders is on (yes or no, never a time); from the version with weekly promises, when you
  turn the evening check-in reminder on or off, or say no to it, which it was and where (the introduction, Today, making a promise or Settings), never its time; when you log a workout by hand,
  that you did, where from (the + sheet), what you picked it from (your plan, an activity you chose in the
  introduction, a type Health recorded, or something else) and whether you gave minutes (yes or no), never its name, the minutes
  or the day, and there is no calorie field (the same Fitness-for-analytics line on the App Privacy label covers it); and, from the version with My meals, when you save a meal, how many foods it has and whether it is new or a change, and when you log a saved meal, how many foods it saved, the amount you picked (half, one, one and a half or two) and whether you tapped it as a chip or in a list, never its name, a food's name or any number of calories or grams; and, from the version with weekly promises, when you save one, whether it's a first one, last week's again, a new one or a change to this week's, never its words; and, when you copy
  a sticker or send it to the share sheet, which sticker it was (one of nine fixed names) and
  whether you copied or shared it, never what it says, its colour or a number on it; and, from the version with the Charles videos, whether you allowed the camera, the microphone and adding to Photos when asked, and, when you film one, which dance, which camera (front or back), whether it has sound and how many seconds long it is, and when you share it, the dance, whether it was filmed or chosen and whether the share finished, never anything in the video or where it went. From version 1.4.0, also: that you started a group, joined one (and whether an invite link
  filled the code in), left one, unlocked a sticker (never which one or how many) or waved at someone (and whether with a line, a sticker or neither, never which one), never which group, who, a name, a code or an ID. From version 1.4.1, also: when buying, restoring or redeeming a
  code for the subscription doesn't end with one, which of the three it was and why (such as closed, waiting for
  approval, or the App Store unavailable), never a plan, a price or an ID; when you ask for a food estimate, whether
  it was a photo or a description, and whether it came back with food, came back with none, or failed and why (such
  as no connection or the day's limit), never the photo, your words, what you ate or a number in it; and, when you
  tap a notification from Steady, which kind it was (check-in reminder, morning or evening workout reminder, food
  estimate or wave), never what it said or who it was from. Never a workout's type,
  name, time, duration or energy, or a day. Each event also carries the app version, the iPhone model, the iOS
  version, language and time zone, and a random ID made for this install.
- **What's never sent:** your calories, steps, weight or any other Health value (workouts
  included), what you
  ate, your
  check-in dates, who's in your groups or what they're called, anything about a craving beyond reaching the end, anything you or the coach
  wrote, your name, email or Apple ID. There's no screen recording and no tracking across
  other apps or websites.
- PostHog receives your IP address with each request, as any web service does; Steady's
  PostHog project is set to discard it.
- **Turning it off:** Settings → Usage sharing → "Share anonymous usage". Steady stops
  sending at once and remembers the choice on that iPhone.

## What Steady doesn't do

- No Steady servers that keep your data, unless you join a group (see "Groups"). What else leaves your devices: the coach's
  conversations, if you turn it on, which go through Steady's coach server, which keeps none
  of it, to Anthropic, only for the coach's replies (see "Coach"); from version 1.2.0, food
  estimates, if you allow them, by the same route, only to estimate the meal (see "Food
  estimates"); from version 1.4.2 (planned), the words of a workout plan you ask Steady to
  read, if you agree, by the same route, only to sort them into workouts (see "Reading a workout
  plan"); from version 1.2.0, a barcode you scan, its number, and the words of a food
  search you send (with the app's name and your IP address, as any web request carries), to
  Open Food Facts, only to look the product up (see "Scanning a barcode or searching for a
  food"); if you subscribe, your
  purchase records, through RevenueCat, and Apple's signed record of the subscription, which
  Steady's coach server checks, keeping only the purchase ID, key hashes and counts described
  in "Subscription"; and the anonymous usage events, which the developer sees in PostHog (see
  "Anonymous usage events").
- No advertising or tracking. The third parties that receive anything are Anthropic, for the
  coach's replies, food estimates and (planned for version 1.4.2) reading a workout plan, each with
  your permission, RevenueCat, for purchases, PostHog, for the
  anonymous usage events described above, Open Food Facts, for a barcode you scan or a
  food you search for (its number, or the words you searched, with the app's name and your IP
  address, as any web request carries), and, if you join a group, Neon, Vercel and Upstash,
  which run Steady's server and store Groups data, Apple, for wave notifications, and Resend, for
  telling the developer a report came in.
- No selling of your data, and no sharing of it beyond those and the people in your groups.

Apple may pass crash reports to the developer if you've turned on sharing with app
developers in your device's analytics settings, and feedback you send through TestFlight goes
to the developer. Both are handled by Apple, not by Steady.

When you choose to share something, such as a week card image or an export file, it goes
where you send it through the system share sheet. Steady doesn't send it anywhere itself.
The Story picture ("Share this week" on Today, or "Share last week" on the weekly recap) always shows your check-ins. Each time, you choose whether it also shows calories eaten,
calories burned and steps (for last week, that week's averages), and how much your weight changed as a
percentage, over the past week, from Friday to Friday or since the date it names (never your
weight itself). If you made a promise that week, its words go on the picture too. They all start on,
the preview shows you the picture first, and you can turn any of them off before you share.

## Your data, your control

- **Export:** in Steady's Settings you can export your data as CSV or JSON. From version
  1.2.0, on iPhone, the JSON file also has your saved foods and your meals, and, from the version with weekly promises,
  your promises (the CSV has none of these). It leaves
  out Groups: your stones are in it as your check-ins, and the names are other people's too. To ask
  for what the server has about you, email us.
- **Delete:** deleting the app removes its data from that device. It doesn't delete Groups data on
  Steady's server: use Settings → Groups → "Delete my group data" first. Craving check-ins can also
  be deleted on their own in Settings → Cravings, coach conversations in Settings →
  Charles (Coach before 1.4.0), and (from version 1.2.0) saved foods and meals in Settings → Saved foods and meals. To delete the copy in iCloud, go to Settings → [your name] → iCloud → Manage Storage
  (on Mac: System Settings → [your name] → iCloud → Manage) and delete Steady's data.
- **Coach:** turn it on or off in Settings → Charles (Coach before 1.4.0). Off, it sends nothing.
- **Food estimates** (from version 1.2.0): turn them on or off in Settings → Food estimates.
  Off, they send nothing; adding food by hand still works.
- **Groups** (from version 1.4.0): leave one from its Manage group screen, turn wave notifications off
  in Settings → Groups, or delete everything there.
- **Subscription:** manage or cancel it in Settings → Subscription → "Manage subscription",
  or in your Apple Account's subscriptions. Cancelling doesn't delete your coach
  conversations.

## Changes

If this policy changes, the updated version will be posted at this address with a new
effective date.

## Contact

Privacy questions or data requests: email **jordannnabugwu@gmail.com**. Please don't post personal
details in public GitHub issues. Other questions about the app: <https://github.com/jnnabugwu/steady/issues>.
