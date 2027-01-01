# Trainer groups (mockup, not built)

*Started 2027-01-01. A design being tried out, not a decision record: nothing here is in the app,
and it changes rules in `CLAUDE.md` §5 and §7 that need a decision in `technical_decisions.md`
before any code.*

A special kind of group that a trainer runs: a group chat, a private chat between the trainer and
each person, and challenges. The trainer sets the price.

**Mockup:** <https://claude.ai/artifact/7ZvmsHG2JP8XDxwf76xY6e> (private to Jordan until shared).
Pages: Dark screens, Light screens, Teaser. Its source is `docs/mockups/trainer_groups/`:
`node docs/mockups/trainer_groups/build.js` writes every file of the canvas to `out/project/`
(ignored by git). `screens.js` has the 11 dark screens; `build.js` runs it, derives the light
ones from `SteadyPalette.light`'s values, and makes the teasers. The canvas may have been edited
by hand since: read it before publishing over it.

## Settled

- The trainer controls the group: who can write (everyone or only the trainer), private chats,
  quiet hours, approving, muting and removing people, pinning and removing messages.
- Challenges count training only (workouts, sessions or minutes), between two teams or
  individuals. People choose to join, and a weekly most keeps rest days safe. Weight, calories
  and check-ins never count. Outside a challenge, still no totals or rankings.
- The trainer picks a monthly price or free, and can let someone in free. A new price only
  applies to people who join later.
- No price on the teasers or the light client screens (Join, the group page).
- **Trainers can see health data, but never automatically.** Joining a group is not permission.
  After "Agree and join", one screen asks "What can Dana see?":
  - separate switches for Steps, Workouts, Food and Weight, all off to start;
  - the trainer can ask for some of them; the person still chooses, and can join either way;
  - only the trainer sees it, never the group, and it never counts in a challenge;
  - it starts that day, with no history unless the person adds it;
  - the person can turn it off anytime, and it stops when they leave.

## Next on the mockup

1. Add the "What can Dana see?" screen after Join, dark and light.
2. Change Join's "Nobody here sees" text: it lists food, weight and steps, which a person can now
   share with the trainer. The group still never sees them.
3. Show what was shared in the trainer's private chat with Maya. It says "You see stones, never
   Health data" today. Show only what Maya turned on, and a calm state for when nothing is.
4. Give the person a way to change it later, from the group page or the private chat.
5. Draw reporting and blocking, which chat needs and the mockup doesn't have.

## Open questions

- Does Steady take a cut of the trainer's price, or charge trainers a flat fee?
- Does the price cover in-person sessions, or only the group and chats? It can change which App
  Store payment rules apply.
- Do workouts in a challenge count when the person taps them, or only when the trainer marks them?
- What does a trainer see about weight and food, given the eating-disorder risks in
  `research/craving_support.md`? Starting with steps and workouts only is the safer first version.

## Before building

- Health data has never left the phone for another person. Sharing it means storing it on
  Steady's server: check App Review 5.1.1 and 5.1.3 and the health privacy laws that apply, then
  change `PRIVACY.md`, the App Privacy answers and `GroupsConsent` together.
- Groups hold 8 people and waves are set lines, never typed. Chat means storing messages, and
  App Review 1.2 (user-generated content) asks for reporting, blocking and moderation.
- Access to a digital group generally goes through in-app purchase, at Apple's price points, and
  Apple pays Steady, not the trainer: payouts, tax details and refunds are ours to solve.
- All of this is from memory, not a check of the current rules.
