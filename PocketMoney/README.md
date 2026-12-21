# Pocket Money

A pocket-money budget for iPhone in the Halo look: what's left this cycle, a daily limit that already
takes out paybacks and bills, and where the money went. Google Pay UPI payments come in from a Back Tap
Shortcut and are saved straight away.

- `Sources/` SwiftUI app, iOS 26 (Liquid Glass). No third-party packages.
- `project.yml` XcodeGen project. CI generates the Xcode project.
- `supabase/migrations/` the database: tables with row-level security, the receipt reader
  (`parse_receipt`), money maths (`summary_for`), and the functions the Shortcut and widget call.
- `Shortcuts/README.md` how to build the Back Tap and share sheet Shortcuts.
- `Widget/pocket-money-widget.js` the Scriptable widget (small, medium, large, iOS 27 extra large and lock screen).
  Its Log, Top up and Inbox buttons open the app through `pocketmoney://add`, `pocketmoney://topup` and
  `pocketmoney://inbox`, passed inside the LiveContainer launch URL as `open-url` (base64).

## Build

`.github/workflows/pocket-money.yml` builds an unsigned `.ipa` on every push to `main` that touches
`PocketMoney/`, and publishes it to the `pocket-money-latest` release. Sideload it with LiveContainer,
SideStore or Sideloadly.

The database address and public key come from the repository secrets `PM_SUPABASE_URL` and
`PM_SUPABASE_KEY`. Without them the app asks for both on first launch. No keys are kept in this repo.

## How it fits together

- Only one account can ever exist: the first email that signs in owns the database.
- Back Tap and share sheet Shortcuts post the screenshot's text to `rpc/log_receipt` with a log-only key.
  They never open the app, which matters because apps inside LiveContainer can't offer Shortcuts actions or
  extensions.
- The widget calls `rpc/widget_summary` with a read-only key that sees only totals.
- Apple Intelligence, where the phone has it, sorts payments that no rule matched, writes the cycle summary
  and answers questions in Ask. Everything works without it.
