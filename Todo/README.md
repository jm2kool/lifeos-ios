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

No keys are kept in this repo or the build. On first launch the app asks for the database address and public key,
copied from Pocket Money › Settings › Shortcut and widget (the build would use the `PM_SUPABASE_URL` and
`PM_SUPABASE_KEY` repository secrets if they were ever added). The list itself needs the owner's sign-in.

## How it fits together

- Sign-in is the Pocket Money account (email code or link). No new accounts can be made.
- The app polls every 15 seconds while open and refreshes when it comes to the front, so items Claude adds show up.
- The Scriptable widget calls `rpc/todo_widget` with a read-only key made in Settings (only its hash is stored).
