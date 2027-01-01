# Matinee for Android: notes for working on this branch

The app is in `android/`. See README.md.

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
