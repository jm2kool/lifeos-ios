# To-do

A plain to-do list for iPhone that opens straight to the list. It runs inside LiveContainer and keeps the
list in the Pocket Money Supabase project (`public.todos`), so Claude can add and tick items from the chat.

- `Sources/` SwiftUI app, iOS 26. No third-party packages.
- `project.yml` XcodeGen project. CI generates the Xcode project.
- `Widget/todo-widget.js` the Scriptable widget (also bundled into the app, which copies it from Settings).
- `supabase/migrations/` the tables and the widget functions.

## Build

`.github/workflows/todo.yml` builds an unsigned `.ipa` on every push to `main` that touches `Todo/` and
publishes it to the `todo-latest` release: https://github.com/jm2kool/lifeos-ios/releases/download/todo-latest/Todo.ipa

The database address and publishable key come from the same repository secrets as Pocket Money
(`PM_SUPABASE_URL`, `PM_SUPABASE_KEY`). The list itself needs the owner's sign-in (row-level security).

## How it fits together

- Sign-in is the Pocket Money account (email code or link). No new accounts can be made.
- The app polls every 15 seconds while open and refreshes when it comes to the front, so items Claude adds show up.
- The Scriptable widget calls `rpc/todo_widget` with a read-only key made in Settings (only its hash is stored).
