# Wrapped

2026 in health, told as a story you tap through: Liquid Glass bubbles you can throw, moving colour, and a picture to share
at the end. An iPhone app with no server. Nothing leaves the phone.

- `Sources/Core` reads the numbers. `Recap` is the finished summary, and every part of it is optional: a page with no
  numbers is left out (`Page.pages(for:)`).
- `Sources/Views` the pages. `Bubbles.swift` is the bubble physics, `Look.swift` each page's colours.
- `project.yml` is the XcodeGen project.

## Three ways in

1. **HealthKit** (`HealthKitSource`). Needs the app it runs inside to be signed with the HealthKit entitlement. In
   LiveContainer that means LiveContainer's own signature, which a free Apple ID install often lacks. The app says so when it fails.
2. **Health's own export** (`HealthExport`, `HealthXML`). Health › picture › Export All Health Data, then choose the zip.
   Needs no entitlement. LiveContainer's file picker can refuse to open anything, so the zip can also be pasted. It is unzipped and read as a stream, so a file over a gigabyte is fine.
3. **Muse** (`Recap.musePrompt`, `Recap.fromPaste`). Copy a prompt, paste the JSON it answers with.

## Counting

An iPhone and a Watch both count the same walk. The export has both, so each hour takes the larger device
(`YearBuilder`). Health merges finer than that, so totals can differ a little. HealthKit does its own merging.
A night belongs to the day it ends on. Heartbeats are average rate × days, so the page says "about".

## Build

`.github/workflows/wrapped.yml` runs `Tests/main.swift` on the reading code, publishes
https://github.com/jm2kool/lifeos-ios/releases/download/wrapped-latest/Wrapped.ipa and photographs every page with
made-up numbers (the `wrapped-stills` and `wrapped-film` artifacts). `WRAPPED_DEMO=1 WRAPPED_PAGE=heart` opens one page and holds it still.
