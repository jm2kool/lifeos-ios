# Inner Circle: the faster opening

Website files, not an iPhone app. The Vercel build for `inner-circle-blr` downloads the live site (`base.sha256`), applies
`patch.js` with the files in `src/`, and stops unless the result matches `new.sha256`.

- `early.js` goes inside `index.html` and asks for the events before Firebase loads. It lists the event fields it wants, so a new
  field on an event must be added there too, or it only appears once the live connection joins.
- `house.js` holds the opening until everything on the first screen is ready (10 seconds at most).

## photobooth/

The second release, applied on top of the one above: the photobooth inside the disposable camera, and an album of clean prints.
`node photobooth/patch.js public photobooth/src` turns the files in `photobooth/base.sha256` into those in `photobooth/new.sha256`.

- A strip is a normal photo in the album whose number is above 100, so it never uses up a camera shot.
- `albums/{token}.booth` is the number of strips per guest (2 when missing, 0 = off), set in Admin → Camera.
- `albums/{token}.shots` is the number of camera shots per guest (1 to 50), set in the same place.
- Firestore rules: in `icShot`, the frame number may be `1..shots` or `101..100 + booth`:
  `d.n is int && ((d.n >= 1 && d.n <= icAlbum(token).shots) || (d.n >= 101 && d.n <= 100 + icAlbum(token).get('booth', 2)))`.
  The full rules aren't kept here because they name the admins; read the live ones from Firebase before changing them.
