# Groups: draft privacy text

**Not the live policy.** The app links to `docs/PRIVACY.md` on `main`, so that file is what people
read today, and Groups isn't in any released version. This text moves into it with the release that
ships Groups, with a new effective date and `<version>` filled in. If what's built differs, change this
first. Decision: `docs/technical_decisions.md`, "Groups: privacy, reports and bans".

## New section, after "Craving check-ins"

> ## Groups
>
> From version `<version>`, on iPhone, you can join a small private group of up to 8 friends who see
> each other's stones for the week. Groups are **off until you agree**: the first time you create or
> join one, Steady shows what it sends and asks first. Unlike the rest of Steady, this information is
> kept on Steady's server, where the developer can see it. If you never use Groups, none of this
> applies to you.
>
> **What Steady's server keeps:**
>
> - the name you choose (it doesn't have to be your real one), and a random member ID;
> - a scrambled form (a hash) of a secret your iPhone uses to prove it's you. The secret itself stays
>   in your iPhone's Keychain, and in iCloud Keychain if you use it;
> - the groups you're in, their names, who runs them, and when you joined;
> - your stones: for each day, whether your check-in was full or partial. **A skipped day is never
>   sent**, so it looks the same as a day you didn't answer;
> - who waved at whom, and on which day;
> - the days you first and last used Groups;
> - if wave notifications are on, the address Apple gives your iPhone for notifications (a push
>   token) and your time zone, so they're quiet at night;
> - reports, described below;
> - counts of requests for up to a day, to stop misuse. To stop people guessing invite codes, that
>   includes a scrambled form of the IP address they come from.
>
> **What's never sent to a group:** calories, food, weight, steps, workouts, cravings, coach
> conversations and the words of your promise. Steady doesn't read your contacts.
>
> **Who can see it:** people in your groups see your name and your stones from the day you joined,
> and you see theirs. Someone you wave at sees that you did. The developer can see what's on the
> server, and looks only to handle a report, fix a problem or answer you. It isn't sold, used for
> advertising, or sent to the coach or Anthropic.
>
> **Who stores it:** [Neon](https://neon.com/privacy-policy) hosts the database in the United States.
> Steady's server runs on [Vercel](https://vercel.com/legal/privacy-policy), and the daily counts are
> kept with [Upstash](https://upstash.com/trust/privacy.pdf). Wave notifications go through Apple,
> with the name of the person who waved and nothing about anyone's week.
>
> **How long it's kept:**
>
> - Stones and waves are deleted after 8 weeks.
> - Leaving a group hides your stones from it at once. Leaving your last group deletes your stones and
>   waves.
> - If you don't open Steady for a while (1, 2 or 3 months, chosen by whoever runs the group), you're
>   taken out of the group, the same as leaving it.
> - If you don't use Groups for 6 months, your member and everything in it is deleted.
> - Deleted information can stay in the database's backups for up to 7 days more.
>
> **Deleting it:** Settings → Groups → "Delete my group data" removes your name, memberships, stones,
> waves, push token and any reports about you. A group you ran passes to another member,
> or is deleted if nobody is left. Deleting the app doesn't do this, so use the button first, or
> contact us. Two things can stay: a report you sent, without saying who sent it; and, if you were
> banned, the ban (below).
>
> **Reports and bans:** you can report a member's or a group's name. A report keeps the reason you
> pick, the name as it was, who it's about, who sent it and when. We look within 2 days. The person
> isn't told who reported them. Reports are deleted 30 days after they're handled. We can change a
> name, or ban someone from Groups. A ban deletes everything of theirs listed above and keeps only the
> scrambled form of their secret, the day and the reason, for one year, to make it harder to rejoin.
> Steady shows them a short code: if they think it's a mistake, they can email us with it. A ban
> doesn't affect the rest of Steady.

## Sentences to change

These are true today and stop being true for people who use Groups:

| Where | Today | Becomes |
|---|---|---|
| The short version, 1st point | "Steady has no accounts of its own. Your Apple ID and iCloud are the only account." | Add: "Groups, if you join one, uses a name you choose and a random ID, with no email or password." |
| The short version, 2nd point | "Your data stays on your devices and in your own private iCloud storage. The developer can't see it." | Add: "Groups is different: see 'Groups'." |
| The short version, exceptions | (coach, usage events, Open Food Facts, subscription) | Add a point for Groups. |
| What Steady doesn't do, 1st point | "No Steady servers that keep your data." | "No Steady servers that keep your data, unless you join a group (see 'Groups')." |
| What Steady doesn't do, 2nd point | The third parties that receive anything | Add Neon, Vercel and Upstash, which run the server and store Groups data, and Apple, for wave notifications. |
| What Steady doesn't do, 3rd point | "no sharing of it beyond those four" | "no sharing of it beyond those, and the people in your groups" |
| Your data, your control, Delete | "deleting the app removes its data from that device" | Add: "It doesn't delete Groups data on Steady's server: use Settings → Groups → 'Delete my group data'." |

## Check before it goes live

- The provider links open, and Neon's history window is really set to 7 days in Production.
- The email service that carries report alerts. It gets a report's ID and reason, never a name. Name it
  here if it would receive anything about a person.
- Every promise above is covered by a test or was checked by hand: the 8 weeks, 6 months, 30 days,
  one year, and what deleting removes.
- The consent screen says the same things, and a material change bumps its version.
