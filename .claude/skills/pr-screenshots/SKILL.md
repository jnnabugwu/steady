---
name: pr-screenshots
description: Render screenshots of Steady's changed screens and attach them inline to a pull request with gh --attach. Use when opening or updating a PR whose diff changes what a screen shows, or when asked for screenshots on a PR.
---

# PR screenshots

A PR that changes what a screen shows gets screenshots in its body: the changed screen at iPhone size, in the state the PR is about, and for a fix, before and after. Rendered in a throwaway widget test of the real app, uploaded with `gh --attach`, never committed. Skip it for a PR with no visible change.

## 1. Pick the shots

- The screen the diff changes, inside the app shell (tab bar and all), in the state the PR is about: the picker open, the error showing, the card filled in. A fix gets a before (the base branch) and an after.
- Two to four images. One state per image.

## 2. Render them (default: a widget test of the real app)

1. Copy [app_screenshot_test.dart.template](app_screenshot_test.dart.template) to `app/test/zz_pr_screenshot_test.dart`. Adapt the three `ADAPT` parts: the route, the overrides and the scenes.
2. Run it, writing into the scratchpad:

   ```sh
   cd app
   PR_SCREENSHOT_OUT=<scratchpad>/pr-shots/after flutter test test/zz_pr_screenshot_test.dart
   ```

3. **Before:** render the same test on the PR's base branch in its own worktree. Never switch branches or stash in the main checkout: other sessions share it. Use the PR's actual base, not `main`: a stacked PR's base is the branch below it. Before the PR exists, use the branch you'll open it against.

   ```sh
   base=$(gh pr view --json baseRefName --jq .baseRefName)  # no PR yet: base=main (or the branch below)
   git fetch origin "$base"
   git worktree add --detach .claude/worktrees/pr-shots-base "origin/$base"
   cp app/test/zz_pr_screenshot_test.dart .claude/worktrees/pr-shots-base/app/test/
   (cd .claude/worktrees/pr-shots-base/app && PR_SCREENSHOT_OUT=<scratchpad>/pr-shots/before flutter test test/zz_pr_screenshot_test.dart)
   git worktree remove --force .claude/worktrees/pr-shots-base
   ```

4. **Look at every PNG** (Read it) and check the printed finder counts. Retake any shot that doesn't show the state you meant to capture.

What the template already handles, and why:

- **iPhone size (390×844, at 2x).** Package widget tests run at 800×600, which hides phone-only behaviour. For example, shadcn turns a popover into a bottom sheet on mobile, and only a phone-sized render shows it running under the tab bar.
- **The Mac binding.** The test host is a Mac, so `appProviderOverrides` binds nothing iOS-only. The reminder, onboarding, coach, subscription and cravings render nothing, and the Apple Health card shows its Mac wording, until you override them with in-memory fakes (each `*_domain` package's `testing` library, or `health_sync_data`'s `InMemoryHealthKitRepository`).
- **Real fonts and no debug banner.** Without loaded fonts, `flutter_test` draws every glyph as a box.

**Use the Simulator instead** when the change is native or the widget test can't reach it: a notification, the Health permission sheet, the keyboard, a launch screen. Drive the app with an `integration_test` that prints a marker and holds each state, and take the shot with `xcrun simctl io <device-id> screenshot <file>.png`. Use a Simulator with no personal data on it.

## 3. Privacy: this repo is public

Anyone with the link can open an attached image. Use made-up data only: no real Health values, cravings, coach text, names or email addresses, and no screenshots from a personal phone.

## 4. Attach

Needs `gh` 2.99.0 or later (`gh --version`; `brew upgrade gh`). Write the body to a file in the shots directory and reference each image by its path relative to that file. Pass every referenced image to `--attach`, and gh rewrites each reference to the uploaded URL:

```markdown
## Screenshots

| Before | After |
| --- | --- |
| ![Before: the picker as a bottom sheet under the tab bar](before/picker-open.png) | ![After: a centered dialog with Cancel and Save](after/picker-open.png) |
```

```sh
# A new PR
gh pr create --title "..." --body-file <shots>/body.md \
  --attach <shots>/before/picker-open.png --attach <shots>/after/picker-open.png

# An existing PR: a comment (or `gh pr edit <n>` with the same flags to replace the body)
gh pr comment <n> --body-file <shots>/body.md \
  --attach <shots>/before/picker-open.png --attach <shots>/after/picker-open.png
```

Then confirm with `gh pr view <n> --json body` (or `--comments`) that the images point at `github.com/user-attachments/...`, not local paths. The same file can't be attached twice in one command.

## 5. Clean up

Delete `app/test/zz_pr_screenshot_test.dart` and any worktree you added. Never commit the test or the PNGs. The images live on the PR.
