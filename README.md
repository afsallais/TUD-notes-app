# TUD-notes-app

Analog Daily: a SwiftUI app (iPhone and iPad) with the daily analog CMOS lesson, TU Delft EEMCS Microelectronics research and faculty, and a list of pages to follow.

- `AnalogDaily/`: app source. `project.yml` is the XcodeGen spec; the Xcode project is generated, not committed.
- `data/`: the feeds the app reads (bundled, and downloaded from this repo on launch): `lessons.json`, `faculty.json`, `papers.json`, `follow.json`.
- `.github/workflows/build.yml`: builds the app for the iOS Simulator on a macOS runner.
- `preview/`: the clickable design preview.

Build locally: `brew install xcodegen && xcodegen generate && open AnalogDaily.xcodeproj`.
