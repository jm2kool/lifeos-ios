# Pocket Money Shortcuts

Both Shortcuts send the receipt text straight to your Pocket Money database. They never open the app,
so they work the same whether Pocket Money runs inside LiveContainer or on its own.

You need three things from **Pocket Money > Settings > Shortcut and widget** (tap to copy):

- **Database address**, like `https://xxxx.supabase.co`
- **Public key**, starting `sb_publishable_`
- **Back Tap and share sheet key**, starting `pm_log_` (tap *Make a key* first)

## Quickest: the ready-made file

`make_shortcut.py` writes the Back Tap shortcut with your database address and public key filled in; it
asks for your `pm_log_` key when you add it. iPhones only open signed shortcut files, so sign it once on a
Mac that's signed in to iCloud, then AirDrop it to your iPhone:

```
shortcuts sign --mode anyone --input "Log payment unsigned.shortcut" --output "Log payment.shortcut"
```

## 1. Back Tap: "Log payment"

Make a new Shortcut in the Shortcuts app and add these actions in order.

1. **Take Screenshot**
2. **Extract Text from Image**. Its input is *Screenshot*.
3. **Get Contents of URL**
   - URL: your database address, followed by `/rest/v1/rpc/log_receipt`
   - Tap *Show More*. Method: **POST**
   - Headers: add `apikey` = your public key, and `Content-Type` = `application/json`
   - Request Body: **JSON**, with three Text fields:
     - `token` = your `pm_log_` key
     - `receipt` = the *Text from Image* variable (tap the field, then pick it above the keyboard)
     - `source` = `back_tap`
4. **Get Dictionary Value**: get *Value* for key `message` in *Contents of URL*.
5. **Show Notification**: *Dictionary Value*.

Name it **Log payment**. Then turn on Back Tap:
**Settings > Accessibility > Touch > Back Tap > Double Tap > Log payment**.

To use it, open the Google Pay receipt ("Paid to …" with the UPI transaction ID showing) and double-tap the
back of your phone. You'll get a notification like "₹40 to Chai Point · Food and snacks". It's saved right away
and shows under *Logged automatically* in the Inbox, only so you can glance at it.

If the read wasn't sure (a cut-off screenshot, say), the notification ends with "check it in the Inbox" and it
waits under *Needs a category*. A payment that failed isn't counted, and a receipt you've already logged is
recognised by its transaction ID and skipped.

## 2. Share sheet: "Log receipt"

For a screenshot you already took.

1. Make a new Shortcut. Tap the **i** button, turn on **Show in Share Sheet**, and set it to receive **Images**.
2. **Extract Text from Image**. Its input is *Shortcut Input*.
3. **Get Contents of URL**, exactly as above, but with `source` = `share`.
4. **Get Dictionary Value** for `message`, then **Show Notification**, as above.

In Photos, share the screenshot and pick **Log receipt**.

You can also add a screenshot inside the app: **Inbox > photo button**.

## If something's wrong

- "This Shortcut's key isn't valid": make a new key in Settings and paste it into the `token` field.
  Turning a key off in Settings stops that Shortcut straight away.
- Nothing happens on Back Tap: open the Shortcut and run it once by hand, so iOS asks for permission to
  take screenshots and to connect to your database. Choose *Always Allow*.
- The notification never shows: allow notifications for Shortcuts in Settings.
