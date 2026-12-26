# Tab

What each Claude chat would have cost on the API, and whether the subscription is worth it. An iPhone app on plain
black: total, plan ring, daily bars, a ring by app, models, a list of chats, and a receipt to share.

- `Sources/` SwiftUI app, iOS 26. No third-party packages. `project.yml` is the XcodeGen project.
- `log/tab.py` works out a chat's cost from its own transcript and prints the SQL that logs it.
- `supabase/migrations/` the `tab_*` tables, in the Pocket Money Supabase project.

Build: `.github/workflows/tab.yml` publishes https://github.com/jm2kool/lifeos-ios/releases/download/tab-latest/Tab.ipa
and photographs every screen with made-up numbers (the `tab-screens` artifact).

## Logging a chat

When a piece of work is finished, run this in the chat that did it, then run the SQL it prints in the pocket-money
Supabase project with the connector:

    python3 Tab/log/tab.py --title "Chat title" --project Fathom --kind app --label "Added the day view"

On a branch without this folder: `git fetch -q origin main && git show origin/main:Tab/log/tab.py | python3 - --title …`

- `--project` is the app or thing worked on. Spell it as before (`select name from tab_projects`), or it becomes a new one.
- Usage is kept by hour and model, so logging again corrects a chat instead of counting it twice.
- The message that ends a turn can't count itself. It is picked up the next time that chat logs.
- Small background calls that aren't in the transcript (titles, search summaries) are left out: usually a few cents.
- A model without a price stops the script. Add it to `PRICES` from the pricing page.
- Old chats came from the totals Claude Code recorded when they last finished, so each one sits on the day it ended.

## How it fits together

- Sign-in is the Pocket Money account. On first launch the app asks for the database address and public key, copied from
  Pocket Money › Settings › Shortcut and widget, unless the build had the `PM_SUPABASE_*` secrets.
- The app reads everything through `rpc/tab_everything` and only writes the plan's price. Only the connector can call `tab_log`.
- Rupees use the daily rate from open.er-api.com, kept on the phone if it can't be reached.
