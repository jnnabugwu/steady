---
name: whats-new
description: Write the App Store "What's New" text for Steady's latest release and add the same changes to docs/ROADMAP.md. Use when asked for what's new, customer release notes, the App Store page text, or to update the roadmap after a release.
---

# What's New

Turns what changed since the last App Store release into (1) the **What's New** text for the App Store page and (2) a section in `docs/ROADMAP.md`. Two readers: customers (not testers, not developers) get the text; Jordan gets the roadmap diff and a short list of what was left out.

## 1. Find the range

- **Last release** is the newest roadmap section marked "Released" with a version. Its heading names the version.
- A build is a `version:` bump in `app/pubspec.yaml` (`1.3.5+24`). List them:

  ```sh
  git fetch -q origin
  git log origin/main --format='%h %ad %s' --date=short -G'^version:' -- app/pubspec.yaml
  git show <sha>:app/pubspec.yaml | grep '^version:'
  ```
- The range is the last released version's bump to `origin/main`. An argument naming a version or ref overrides it ("from 1.3.3").
- The repo can't tell which version the App Store has live. **Ask Jordan** which version is the last released one if the roadmap doesn't say, and never write a version number you inferred as if it were certain.

Done when you can state "from <version/SHA> to <SHA>".

## 2. Collect the changes

```sh
git log --first-parent --format='%h %s' <from>..origin/main
gh pr view <n> --json title,body
```

Read every merged PR's body, not just the title: it says what's on screen, what's iPhone only and what's unverified. Also read `docs/ROADMAP.md` so you don't repeat what it already says.

## 3. Sort each change

- **Customers see it:** new screens, features, changed copy, fixed bugs, a new permission sheet, privacy changes.
- **Left out:** docs, tests, CI, refactors, codegen, version bumps, and anything **paused or unwired** (check `CLAUDE.md`: e.g. stickers are paused). Never announce a feature that no screen opens.

## 4. Write the App Store text

Plain text, no Markdown, no PR numbers, issue numbers, file paths or code names. Under 4,000 characters (the field's limit). Shape: a short bold-free list, one line to three per change, name screens and buttons by their on-screen text ("tap +, then Log a workout").

Voice and rules:
- Calm and neutral: no streaks, scores, praise, "missed" or "behind". Nothing about weight loss, dieting or grinding.
- Say what stays private when a change touches data: Health values stay on the iPhone, workouts and cravings stay on the iPhone, nothing is written to Apple Health unless the change does exactly that (weight and food are the only writes; `CLAUDE.md` §1).
- Say what a change needs when it isn't for everyone (an Apple Watch, the subscription, Apple Health data).
- Steady is an iPhone app: no Mac caveats.
- The tortoise is **Charles** in customer text.

Done when every customer-visible change from step 3 is in the text or in the left-out list with a reason.

## 5. Update the roadmap

In `docs/ROADMAP.md`, add or extend the section for this range, matching the existing sections: heading `## <version> — Released <date>` (or "to now" while the version is unknown), one bullet per change with the same facts as the store text plus what the roadmap carries (privacy notes, usage events, decision-record pointers, issue numbers). Keep it to what a person sees or what the store listing has to say; implementation detail belongs in `docs/BUILD_CHECKLIST.md` and `docs/technical_decisions.md`. Remove or rewrite any "Planned" entry the range just built.

Work on a branch off `main` (never commit to `main`), commit with the usual `Co-Authored-By` trailer, push, and open a PR whose body ends with the Claude Code line. No screenshots: it's docs only. Never merge unless Jordan asks.

## 6. Hand it over

Reply with:

1. The App Store text in one block, with its character count.
2. **For Jordan:** the range, the PR link, what was left out (one line each), and anything you couldn't verify (the version numbers, whether a change is on the App Store yet).
