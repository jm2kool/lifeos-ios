# LINER. — notes for working on this branch

The `LINER` branch is where LINER. (the music app in `LINER/`) is developed. Its code notes:

@LINER/CLAUDE.md

- Finished work goes on `LINER`, never only on a session branch (the owner's standing rule: side branches get missed and
  features get lost).
- Any `claude/**` branch that touches `LINER/` also builds and replaces the public release, so an old branch can overwrite
  a newer build. Pull `LINER` before you start.
- Bump `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `LINER/project.yml` for each release. Settings → Updates in the
  app reads them from the release title.
- After every build that passes, send the owner the direct link for LiveContainer:
  https://jm2kool.github.io/lifeos-ios/liner/LINER.ipa

`Matinee/`, `MatineeWidgets/`, the top-level `Shared/` and `project.yml` here are an old copy of Matinee, kept for the promo
recordings (`matinee-promo.yml`). Work on Matinee happens on the `matinee` branch, and its changelog and tour rules don't
apply to LINER.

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
