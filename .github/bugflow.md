# Packyderm's notes for bugflow

bugflow (github.com/danfoygel/bugflow) triages bug reports, fixes approved ones and reviews PRs. Each `##` section
below goes into one of its prompts, read from main; `.github/bugflow.json` has the values. `README.md` stays the
source for how the app works: these notes only say what each step should look at.

## About

Packyderm is Dan's iPhone packing-list app (SwiftUI + SwiftData, iOS 26+): it reads the calendar to find trips, checks
WeatherKit for each stop, and builds a list from weather-triggered categories. It's on the App Store, and this code
repo is public. Reports come from the bug button (BugFiler) in Debug builds only, the ones on Dan's and the family's
phones, as issues in the private danfoygel/packyderm-bugs; App Store builds have no bug button. Dan writes and merges
the PRs.

## Triage

- A report's table holds the home city, calendar access, how many calendars are scanned, the look-ahead window and
  the units, after BugFiler's own rows (screen as `File.swift:line`, app version, OS, device).
- Trip detection (wrong dates, a missing or extra stop, someone else's event): `Services/CalendarTripDetector.swift`
  and README's "Calendar detection", which states the rules; say which rule the report's events hit.
- Weather and the categories it turns on: `Services/TripWeatherService.swift`, `Services/CategoryEvaluator.swift`
  and README's "Weather" and "Category state per trip". Days past the 10-day forecast use a 3-year historical
  average, so "the forecast is wrong" for those days is usually expected.
- Read-aloud and voice answers: `Services/ReadAloudController.swift`.
- New features (sharing lists, more triggers, other platforms) are requests: say what they'd take, and leave the call
  to Dan.

## Review

- `Packyderm.xcodeproj` is generated: project changes belong in `project.yml`.
- Anything only for development (sample data, BugFiler) must be inside `#if DEBUG`; a Release build must compile and
  carry none of it (verify's Release build checks this when `project.yml`, `scripts/` or `Packyderm/App/` change).
- A change to a `@Model` must keep existing stores opening: SwiftData migrates added properties with defaults, and
  anything else needs a migration plan.
- A change to what the app reads, stores or sends must keep `Resources/PrivacyInfo.xcprivacy`, `docs/privacy.html` and
  `appstore/SUBMISSION.md` §5 ("Data Not Collected") true.
- README's "How it works" describes the rules; a change to one updates it.

## Risk

High risk:
- `project.yml`, `Packyderm/Packyderm.entitlements` and `scripts/` (signing, entitlements, the bug report token, and
  what a Release build keeps out).
- `Packyderm/App/BugReports.swift` and `Packyderm/App/PackydermApp.swift` (what a report sends, and keeping bug reports
  out of Release builds).
- The `@Model` types in `Packyderm/Models/Models.swift`, the schema in `PackydermApp.swift` and
  `Models/SeedData.swift`: a stored format a user's data must survive. Deleting trips, items or categories.
- Calendar, location and microphone/speech access (`EKEventStore`, `CLLocationManager`, `SFSpeechRecognizer`,
  `AVAudioSession`) and their usage descriptions; anything that writes to the calendar outside `DemoCalendar.swift`.
- `Resources/PrivacyInfo.xcprivacy`, `docs/` (the public support and privacy pages) and `appstore/`.
- `.github/` and `.claude/`.

## Fix

- Build for the Simulator only; never install on or touch a physical iPhone (bugflow's app updates install main on
  the family's phones) and never archive, upload to App Store Connect, or change anything in it.
- Run `xcodegen generate` in the worktree before building. Builds take a minute or two.
- To screenshot: use only the simulator named `bugflow-Packyderm`, an iPhone 17, created if missing. Build with
  `verify`, install `build/DerivedData/Build/Products/Debug-iphonesimulator/Packyderm.app`, and launch with
  `-demoCalendar YES` to add sample trips (a flight to Denver and more) to the simulator's calendar; grant calendar
  access when asked, then tap New Trip. Weather needs WeatherKit, which a fix's simulator may not reach: say so rather
  than faking it.
- **To try it** in the "Fix ready" comment: the steps in the app (which trip, which screen) that showed the problem.

## Ship

- `project.yml`'s `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` are App Store versions: leave them alone unless
  asked.

## Privacy

The code repo is public; the reports are private. Nothing from a report goes into a commit, PR, branch name or code
comment: no names, home cities, trip destinations or dates, calendar event titles, locations, screenshots, quotes or
log lines. Describe problems in neutral terms ("a trip with two stops", "a flight event without a city").
