# Inner Circle: six features

`patch.js` adds these to the live site files (the site itself is not kept in this repo; see `base.sha256` for the exact versions it applies to):

1. Step inside: the tapped poster grows into the event page, and folds back when you return to Events
2. An unfinished application waits on that phone for two weeks (cleared when it is sent or on sign-out)
3. Reapply: answers from earlier applications are already filled in, on one page to check and send
4. "Tell me when it opens" on coming-soon events, and a Waiting list in Admin with a WhatsApp message for each guest
5. Hearts on album photos, one per signed-in guest per photo
6. Save all photos: straight to Photos on an iPhone, 20 at a time; one zip everywhere else

`src/` is what goes on the site. `demo.js` is for the preview only (made-up guest and album, nothing saved); never publish it.
`test.js` is the Playwright check: serve a patched copy with `demo.js` added on port 8123, then `node test.js`.

## Before going live: Firestore rules

Read the live rules first and add to those. Two new paths are needed:

- `waitlist/{eventId_uid}`: a signed-in guest creates, reads and deletes only their own (`uid` theirs, id matching, fields limited to
  `eventId, uid, name, phone, email, at`); admins read, update (`told`) and delete.
- `albums/{token}/hearts/{uid}`: read by whoever may read that album's photos; a signed-in guest who may read them writes only their own
  document (field `ph`, a list with a size limit); admins delete.

"Tell me when it opens" and ratings are switched on (`TELL_ON`, `RATE_ON`), so put the rules in before publishing. `rules/plus.rules` lists only the lines added to the live rules.
`test-live.js` checks the version without `demo.js`, camera included. `new.sha256` lists the published files.

## Ratings (preview, not live yet)

`patch-ratings.js` goes on top of the published files in `new.sha256`; the result is `ratings.sha256`. Guests marked Attended are asked once,
after their stamp and once the event's camera is closed. `ratings/{random}` holds only `eventId`, `stars` and `text`: never add a name, account
or time, or anything written at the same moment that names the guest. Needs `rules/plus.rules` in the database first.

## Add to calendar (preview, not live yet)

For selected guests: a banner on Events until it's opened, a button in My seats and on the event page. `api/cal.js` is a Vercel function that makes
the entry from the published event (`node cal-test.js`); web.app calls the Vercel address. It goes live with the same patch as ratings.
