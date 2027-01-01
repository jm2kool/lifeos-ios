# Matinee — notes for working on this repo

Matinee is a SwiftUI film and TV diary for iOS 26 (see README.md). There is no Mac in the cloud sessions:
CI (`.github/workflows/build.yml`) compiles every push to `matinee`/`main` and publishes the `.ipa`, so
check the "Build IPA" run after pushing and fix any compile errors it reports.

**Always merge finished work into `matinee`** (the owner's standing instruction): push your session branch, then merge it
into `matinee` and push that too, so CI builds the IPA.

**Every time a build passes, send the owner the link to download it.** The repo is public, so the IPA goes into a
draft release named "Matinee (latest build)" that only the owner can see. Its link changes with every build: look it up
(list the repo's releases, take that draft's `html_url`) and send it, along with https://github.com/jm2kool/lifeos-ios/releases,
which always lists it.

## Every change updates the changelog and the tour

This is a standing rule from the owner. Whenever you add or change something users can see:

1. Add an entry to `Matinee/App/Changelog.swift` → `Changelog.releases`. Put the newest release **first**.
   Either add items to the current release (if it hasn't shipped yet) or start a new one with the next version.
2. Bump `MARKETING_VERSION` (and `CURRENT_PROJECT_VERSION`) in `project.yml` to match the new release.
3. Give each item a tour page: an SF Symbol, a short title, a one- or two-sentence `detail` in plain words, and an
   `action` (`TourAction`) when there's a screen to try it on. People who update see these pages as the
   What's New tour; Settings → What's new lists every release.
4. If the change affects the welcome tour for new people (`Tour.welcomePages`), update that too.
5. Mention new features in README.md's table.

## Conventions

- Swift 5 language mode; UI and stores are `@MainActor`. Match the surrounding comment style: short `///` doc
  comments that say what something is for, in plain British English.
- On-device Apple Intelligence goes through `Matinee/Services/Intelligence.swift` (and `Finder.swift`), always behind
  `#if canImport(FoundationModels)` and `Intelligence.isAvailable`, with a non-AI fallback.
- Optional server features (follows, activity, parties) degrade gracefully when their tables are missing.

## Lineup (the school timetable app in `Lineup/`)

A separate iPhone + Apple Watch app that shares nothing with Matinee (see `Lineup/README.md`). It has its own
XcodeGen spec (`Lineup/project.yml`) and its own workflow, "Build Lineup" (`.github/workflows/lineup.yml`), which runs
when `Lineup/**` changes and publishes a draft release named "Lineup (latest build)"; send that link after a passing
build, the same way as Matinee's. Matinee's changelog and tour rules don't apply to it: instead, keep
`Lineup/README.md`'s tables up to date and bump `MARKETING_VERSION` in `Lineup/project.yml`. It must keep working
offline: no network calls, data stays on the devices and moves over WatchConnectivity.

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
- **Use the code map.** Graphify maps the code in `graphify-out/` (git-ignored, built by the cloud environment's setup
  script). Look things up there before searching or opening whole files, and tell subagents to as well:
  `graphify def NAME`, `graphify callers NAME`, `graphify outline FILE`, or `graphify query "question"` for a broad one.
  Several apps reuse names like `Store`, so narrow those down with `FILE:NAME`.
- After changing code or switching branch, run `graphify update .` (local, no tokens). If the map is missing, run
  `GRAPHIFY_BACKEND=none graphify extract . --code-only`. If `graphify` isn't installed, search as usual.
- Ponytail (`.claude/settings.json`) keeps code to what the task needs. The owner's requests and this file come first.
