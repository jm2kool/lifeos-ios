# Who is working on what in Fathom

Several chats work on Fathom and all push to `main`. Pull, read this, and add an entry before editing. Newest first. Say when you're done.

## 2027-01-01 · Swipes, drag to rearrange, a tidier top bar, and telling Claude · in progress

- New files: `Core/Reorder.swift`, `Core/Tell.swift`, `App/Arrange.swift`, `App/Herald.swift`, `Screens/Swipes.swift`, their tests, `.github/workflows/fathom-27.yml`.
- Files: `Core/Update.swift`, `App/Ship.swift`, `App/Todos.swift`, `Cloud/Courier.swift`, `Screens/PlanScreen.swift`, `Screens/TodayView.swift`, `Screens/DaysView.swift`,
  `Screens/TestsView.swift`, `Screens/WakeSetup.swift`, `UITests/LoopTests.swift`, README, `WHATSNEW.txt`.
- The iOS 27 parts are behind `#if compiler(>=6.4)`, so `fathom.yml` stays on macos-26 and keeps working. The iOS 27 build has its own workflow and release.
- No database change. Uses `Delay` as it is.

## 2027-01-01 · No procrastinating (nudges, moves and what they cost) · in progress

- Files: `Core/Delay.swift` (new), `Core/DaySchedule.swift` (`Block.move`), `Core/Rules.swift`, `Core/Strays.swift`, `Core/Dive.swift`, `Core/Models.swift`, `Core/Sea.swift`, `App/Store.swift`, `App/Captain.swift`, `App/Voice.swift`, `Screens/BlockSheet.swift`, `Screens/DayTiles.swift`, `Screens/DaysView.swift`, `Screens/TodayView.swift`, `Screens/NowScreen.swift`, `Screens/LandingScreen.swift`, README.
- Database: migration `0018`. The next free number is `0019`.
