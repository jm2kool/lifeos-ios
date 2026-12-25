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
