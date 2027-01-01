# Lumen — notes for working on this branch

Lumen is a SwiftUI study planner for iOS 26 (see README.md), on the `lumen` branch of this repository (the other branches
hold Matinee and LifeOS). There is no Mac in the cloud sessions: `.github/workflows/build.yml` compiles every push to
`lumen` and publishes the `.ipa` as the draft release "Lumen (latest build)". Check the "Build Lumen IPA" run after pushing
and fix any compile errors it reports. Pushes don't take screenshots: after UI changes, start that workflow by hand on
`lumen` with "screenshots" ticked and look at its `lumen-screens` artifact.

## Conventions

- Swift 5 language mode; UI and stores are `@MainActor`. Short `///` doc comments that say what something is for, in
  plain British English.
- Dark only, true black (`Color.black`) under everything; Liquid Glass via `.glassEffect`, `GlassEffectContainer`,
  `.buttonStyle(.glass / .glassProminent)` and `glassEffectID`. Use the helpers in `Views/Theme.swift`
  (`glassCard`, `backdrop`, `InstinctBadge`, `Fmt`, `Haptics`).
- Every synced model has the `Synced` fields (`updatedAt`, `trashed`, `dirty`, `createdBy`, `updatedBy`, `reason`) and
  maps 1:1 to a table in `supabase/migrations`. Change a model and its table together, keep `fields()`/`apply(_:)` in
  step, and never hard-delete synced rows (set `trashed` and `touch()`).
- Writes go through `Store` (`insert`, `touch`, `save`) so sync, notifications and widgets follow.
- Anything Instinct made or changed shows `InstinctBadge` (`byInstinct`).
- AI goes through `CardMaker`: Claude first (`lumen-ai-cards`), then Apple Intelligence (behind
  `#if canImport(FoundationModels)` and an availability check), then plain rules.
- Push, Screen Time and other profile-dependent features check `Provisioning` and step aside when the install's
  profile lacks the entitlement (a free Apple ID). `docs/INSTINCT-PROMPT.md` is generated from `InstinctPrompt.swift`.
- Logic that doesn't need UIKit/SwiftUI lives in `Lumen/Services/Core/` and is tested on Linux (`tests/core`).
- The agent API (`supabase/functions/lumen-agent`) must keep `docs/openapi.yaml` and `docs/INSTINCT.md` in step, and
  its tests (`deno test supabase/tests/`) green.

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
