# Inner Circle: the faster opening

Website files, not an iPhone app. The Vercel build for `inner-circle-blr` downloads the live site (`base.sha256`), applies
`patch.js` with the files in `src/`, and stops unless the result matches `new.sha256`.

- `early.js` goes inside `index.html` and asks for the events before Firebase loads. It lists the event fields it wants, so a new
  field on an event must be added there too, or it only appears once the live connection joins.
- `house.js` holds the opening until everything on the first screen is ready (10 seconds at most).
