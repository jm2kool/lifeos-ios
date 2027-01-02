# Who is working on what in Fathom

Several chats work on Fathom and all push to `main`. Pull, read this, and add an entry before editing. Newest first. Say when you're done.

## 2027-01-02 · Adding time to a dive, and "Are you still here?" after saving a break · done

- Files: `Core/Lull.swift`, `Core/Dive.swift`, `Core/Air.swift`, `Core/Rules.swift`, `App/Captain.swift`, `App/Alerts.swift`, `App/FathomApp.swift`, `App/Ship.swift` (`answer`), `App/Demo.swift`, `Screens/DiveScreen.swift`, `Screens/AirSheet.swift` (`StillUp`), tests, README, `WHATSNEW.txt`. No database change.

## 2027-01-01 · Only the block you move counts, and swapping blocks in Days · done

- Files: `Core/DaySchedule.swift` (`Block.shift`), `Core/Reorder.swift` (`under`, `moves(onto:)`), `App/Store.swift` (`move`), `App/Arrange.swift`, `Screens/DaysView.swift` (`follow`, `lift`), tests, README, `WHATSNEW.txt`. No database change.

## 2027-01-01 · Plan's page names on a Liquid Glass slider, off the system's bar, and a nudge pushes the next blocks along · done

- Files: `Screens/PlanScreen.swift`, `Core/Reorder.swift` (`room`), `App/Store.swift` (`move`), `App/Arrange.swift`, `Screens/BlockSheet.swift` (`save`), tests, `WHATSNEW.txt`, `.github/workflows/fathom-look.yml` (can be given a phone). No database change.
- iOS 27's bar hid the names on a real iPhone, so nothing of Plan's top goes in a `toolbar` any more.

## 2027-01-01 · Holding the calendar button opens its pages sooner, sliding onto a page, and an X on "Go over it again?" · done

- Files: `Screens/CalendarKey.swift`, `Screens/AskSheet.swift` (`Notices`, `NoticeLine`), `Screens/TodayView.swift`, `App/Ship.swift` (demo keys), `UITests/LoopTests.swift`, README, `WHATSNEW.txt`. No database change.

## 2027-01-01 · A calendar pop-up, the plan mid-dive, and Done → next without stopping the dive · done, in `cf29398`

- New files: `Screens/CalendarKey.swift`, `App/Onward.swift`, `Core/Leg.swift`, `Tests/LegTests.swift`.
- Files: `Screens/Dock.swift`, `Screens/RootView.swift`, `Screens/DiveScreen.swift`, `Screens/PickSheet.swift`, `Screens/LandingScreen.swift`, `App/Captain.swift`, `Core/Dive.swift`, `Core/Models.swift` (`Session`),
  `Core/Sea.swift`, `Core/Light.swift`, `Core/Wares.swift`, `Core/Year.swift`, `Core/CaptainsLog.swift`, `UITests/LoopTests.swift`, README, `WHATSNEW.txt`.
- Small touches in files the entry below is changing: `PlanScreen` (only where `page` is kept: it moves to `Ship`), `App/Ship.swift` (`place`, `toggle`, `complete`) and `App/Todos.swift` (`tick` says which block it finished).
- Done mid-dive goes through `Ship.tick` and `Ship.complete`, so whatever tells Claude about a tick there covers it too.
- Database: migration `0019`. The next free number is `0020`.
- `Delay`, `Block.move`, `store.price`, `store.left` and `Voice.price` keep their names.

## 2027-01-01 · Swipes, drag to rearrange, a tidier top bar, and telling Claude · done

- New files: `Core/Reorder.swift`, `Core/Tell.swift`, `App/Arrange.swift`, `Core/Herald.swift`, `Screens/Swipes.swift`, their tests, `.github/workflows/fathom-27.yml`.
- Files: `Core/Update.swift`, `App/Ship.swift`, `App/Todos.swift`, `Cloud/Courier.swift`, `Screens/PlanScreen.swift`, `Screens/TodayView.swift`, `Screens/DaysView.swift`,
  `Screens/TestsView.swift`, `Screens/WakeSetup.swift`, `UITests/LoopTests.swift`, README, `WHATSNEW.txt`.
- The iOS 27 parts are behind `#if compiler(>=6.4)`, so `fathom.yml` stays on macos-26 and keeps working. The iOS 27 build has its own workflow and release.
- No database change. Uses `Delay` as it is.
- Anything `reorderable()` is drawn once more outside the app's views while it's dragged, without the environment: a row with `@Environment(Ship.self)` inside needs it set on the row, or the app closes.

## 2027-01-01 · No procrastinating (nudges, moves and what they cost) · done, in `fce483c`

- Files: `Core/Delay.swift` (new), `Core/DaySchedule.swift` (`Block.move`), `Core/Rules.swift`, `Core/Strays.swift`, `Core/Dive.swift`, `Core/Models.swift`, `Core/Sea.swift`, `App/Store.swift`, `App/Captain.swift`, `App/Voice.swift`, `Screens/BlockSheet.swift`, `Screens/DayTiles.swift`, `Screens/DaysView.swift`, `Screens/TodayView.swift`, `Screens/NowScreen.swift`, `Screens/LandingScreen.swift`, README.
- Database: migration `0018`. The next free number is `0019`.
