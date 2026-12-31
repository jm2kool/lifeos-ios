# Notes for working on this repo

This repo holds several separate iPhone apps by the same owner (jm). They share no code between folders or branches unless
a README says so. Read the app's own README first.

## Which app lives where

| App | Branch | Folder | Build workflow |
|---|---|---|---|
| LifeOS | `main` | `LifeOS/`, `Widgets/`, `Shared/`, `server/` | `build.yml` |
| Pocket Money | `main` | `PocketMoney/` | `pocket-money.yml` |
| To-do | `main` | `Todo/` | `todo.yml` |
| Fathom (study, replaces Lumen) | `main` | `Fathom/` | `fathom.yml`, `fathom-27.yml` |
| Stubs (Wallet passes) | `main` | `Stubs/` | `stubs.yml` |
| Tab (what Claude chats would cost on the API) | `main` | `Tab/` | `tab.yml` |
| Wrapped (2026 in health, as a story) | `main` | `Wrapped/` | `wrapped.yml` |
| LINER. (music) | `LINER` | `LINER/` | `liner.yml` |
| Matinee (films and TV) | `matinee` | `Matinee/` | `build.yml` |
| Lineup (timetable, Apple Watch) | `matinee` | `Lineup/` | `lineup.yml` |
| Lumen (study planner) | `lumen` | `Lumen/` | `build.yml` |
| Matinee for Android | `matinee-android` | `android/` | `android.yml` |

`LINER`, `matinee` and `lumen` have their own CLAUDE.md: switch to the branch and follow that one.

## Pushing

Standing rule from the owner: finished work goes on the app's own branch in the table (`main` for the seven apps here).
Never leave it only on a session or `claude/…` branch, because later sessions miss it and features get lost. Pull the branch
first, and don't merge one app's branch into another's.

## Building

There is no Mac in cloud sessions and the owner has no Xcode, so GitHub Actions compiles everything. After pushing, wait
for the app's workflow run, and fix any errors and new warnings it reports. Changes to `.md` files alone don't start a build.

The builds are unsigned and the owner runs them in LiveContainer on a free Apple ID. App extensions, Shortcuts actions
and entitlements may not work there, so give anything that needs them a fallback.

**After every build that passes, send the owner the direct `.ipa` link** (public, no sign-in, pasted into LiveContainer):

- LifeOS: https://github.com/jm2kool/lifeos-ios/releases/download/latest/LifeOS.ipa
- Pocket Money: https://github.com/jm2kool/lifeos-ios/releases/download/pocket-money-latest/PocketMoney.ipa
- To-do: https://github.com/jm2kool/lifeos-ios/releases/download/todo-latest/Todo.ipa
- Fathom: https://github.com/jm2kool/lifeos-ios/releases/download/fathom-latest/Fathom.ipa
- Fathom made for iOS 27 (`fathom-27.yml`; needs a phone on iOS 27, so send both): https://github.com/jm2kool/lifeos-ios/releases/download/fathom-27-latest/Fathom.ipa
- Stubs: https://github.com/jm2kool/lifeos-ios/releases/download/stubs-latest/Stubs.ipa
- Tab: https://github.com/jm2kool/lifeos-ios/releases/download/tab-latest/Tab.ipa
- Wrapped: https://github.com/jm2kool/lifeos-ios/releases/download/wrapped-latest/Wrapped.ipa

## Conventions

- SwiftUI, iOS 26, Swift 5 language mode, no third-party packages.
- Pocket Money, To-do, Fathom, Stubs, Tab and Wrapped use XcodeGen (`project.yml`). LifeOS has a checked-in `LifeOS.xcodeproj` whose
  `LifeOS/`, `Shared/` and `Widgets/` folders are synchronised, so new files there are picked up without editing it.
- The repo is public: never commit keys or tokens. Pocket Money, To-do and Tab share one Supabase project, and
  Fathom uses the `fathom` schema of the `matinee` one; database changes go in the next numbered file in the app's
  `supabase/migrations/`.
- `server/` is LifeOS's optional sync server on Vercel. Its tests: `cd server && npm test`.

## Testing and scope

- Run the tests for what you changed once, then the full suite once at the end. Don't benchmark or re-run passing tests
  unless asked.
- For a risky change (a database migration, sync, sign-in, signing) or a bug that's hard to reproduce, check as much as
  you need to.
- Do what was asked. If you notice other work worth doing, list it at the end and leave it alone.
- When you report back, say what failed, what you assumed and what you couldn't check.

## Saving tokens

- **Plan before code.** For a new feature, first write a short plan: which files you'll touch, what you won't change and how
  it gets tested. Wait for the owner's okay, then write only the code the plan needs.
- **Use the code maps.** Graphify keeps one map per app in `<app>/graphify-out/` (git-ignored, built by the cloud
  environment's setup script) for the seven apps here and `server/`. Look things up there before searching or opening whole
  files, and tell subagents to as well. Always run it from inside the app's folder, with paths relative to it:
  `(cd Wrapped && graphify outline Sources/Core/Store.swift)`, also `def NAME`, `callers NAME` and `query "question"`.
  Don't make one map at the repo root: several apps have files with the same name and Graphify returns the wrong app's.
- After changing code or switching branch, run `(cd APP && graphify update .)` (local, no tokens). If a map is missing, run
  `GRAPHIFY_BACKEND=none graphify extract APP --code-only` from the root. If `graphify` isn't installed, search as usual.
- Ponytail (`.claude/settings.json`) keeps code to what the task needs. The owner's requests and this file come first.
