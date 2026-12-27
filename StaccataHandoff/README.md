# Staccata redesign: build instructions for the coding agent

You are replacing the whole interface of the Staccata iPhone app with a finished design. This folder has everything needed: pictures of every screen and state, exact measurements, native assets, sample data and written behavior. Follow it closely. Do not redesign, simplify or add screens.

## Read in this order

1. This file.
2. `Docs/1-Foundations.md`: colors, type, shapes, materials, icons, motion, accessibility.
3. `Docs/2-Navigation.md`: tab bar, live bar, routes, toolbars.
4. `Docs/3-Components.md`: shared pieces to build once, with code for the hard ones.
5. `Docs/4-Screens.md`: every screen from top to bottom, with all states and taps.
6. `Docs/5-Data-and-State.md`: what to keep from the current code, new models, live simulation.
7. `Docs/6-Acceptance.md`: how to know each step is done.

For each screen you build, also open its picture in `Screens/` and its table in `Measurements/`. The numbers in the file names match.

| Folder | What it holds |
|---|---|
| `Screens/Light`, `Screens/Dark` | Every screen as first seen, 402 x 874 pt at 2x |
| `Screens/FullLength` | Each scrolling screen unrolled in slices of 840 pt that overlap by 40 pt, with the tab bar removed |
| `Screens/States` | Menus, expanded rows, filters, empty states, scrolled titles, shrunken tab bar |
| `Measurements` | Position, size, text style and color of every element, in points |
| `Assets/StaccataDesign.xcassets` | All artwork and all colors, with light, dark and high contrast values |
| `Data` | Sample data, plus the car paths for each circuit |

## Which source wins when two disagree

1. Apple's native behavior, for system parts: tab bar, back button, navigation title, search field, keyboard, toggles, menus, sheets. Use the real components and let them look the way iOS draws them, even if a picture differs by a few points.
2. The words in `Docs/`.
3. The pictures, for look, spacing and color.
4. The project's own data, for which rows and dates appear.
5. `Measurements/`, for exact numbers.

Two things in the pictures are not targets. They were rendered in a browser with the Inter font, so text widths differ a little: use the system font, never Inter. The status bar, Dynamic Island cutout, home indicator and keyboard were drawn by hand: never draw them in the app.

## The project today

- SwiftUI, iOS 26.2 minimum, iPhone locked to portrait, target `Staccata`, bundle ID `Staccata.StaccataMotorsport`.
- The `Staccata/` folder is a synchronized group. New files on disk join the target by themselves, so do not edit `project.pbxproj` to add files.
- Default actor isolation is `MainActor`. Keep marking plain data types `nonisolated` and `Sendable`, as `RaceModels.swift` does.
- Member import visibility is on, so each file must import every framework it uses.
- This handoff folder sits beside `Staccata/`, not inside it, so none of it ends up in the app. Copy out only what is listed below.

### Keep

- `App/StaccataApp.swift`, `App/AppDependencies.swift`
- `Data/DateProviding.swift`, `Data/RaceModels.swift`, `Data/RaceRepository.swift`, `Data/staccata_races_2026.json`, extended as `Docs/5` says
- `Assets.xcassets/AppIcon.appiconset`, the `Icons` folder, and all project settings

### Replace, then delete the old version

- `App/ContentView.swift`
- `Views/Home`, `Views/Races`, `Views/Calendar`, `Views/Profile`
- `Models/Home.swift`, `News.swift`, `Results.swift`, `Upcoming.swift` (unused SwiftData stubs), `LiveRace.swift`, `UpcomingRace.swift`
- The `Imola`, `RedBullRing`, `Spa` and `Suzuka` image sets, once nothing refers to them

The old calendar with its draggable sheet is not part of the new design. Do not carry it over.

## Out of scope

Do not build the app icon, widgets, Live Activities, Dynamic Island, onboarding, an iPad layout, a real backend, or real purchases. On iPad the iPhone layout only has to open and not break: center it at a maximum width of 500 pt.

## Order of work

Build and run after every step. Do not start a step while the last one has errors or visibly differs from its pictures.

1. Make a branch named `redesign`. The working copy was clean at commit `f7bf77d` when this was written. If there are uncommitted changes other than this `StaccataHandoff` folder, stop and ask Logan. Do not commit this folder.
2. Copy `Assets/StaccataDesign.xcassets` into `Staccata/`, and the files in `Data/` into `Staccata/Data/`. Change `AccentColor` to match `BrandAccent`. Build.
3. Theme and shared components (`Docs/1`, `Docs/3`), each with light and dark previews.
4. Data layer and `LiveStore` (`Docs/5`).
5. App shell: tabs, search tab, live bar, routes (`Docs/2`), with empty screens.
6. Screens in this order: Today, Live race, Schedule day, Schedule month, Race page, Results, Result, Standings, News, Article, Search, Settings, Pro, free plan version of the live race.
7. Delete the old code listed above. Build with no warnings from new files.
8. Go through `Docs/6-Acceptance.md` on every screen, in light and dark.

Suggested folders: `App/`, `Design/` (theme, components), `Data/`, `Features/Today`, `Features/Live`, `Features/Schedule`, `Features/Race`, `Features/Results`, `Features/News`, `Features/Search`, `Features/Settings`. Keep one main view per file and split long views into small private views.

## Rules that are easy to break

- Liquid Glass is only for controls and navigation. Content sits on solid cards or a standard material.
- Red text means it can be tapped. Status and times are never red text. The one filled red badge is "Live".
- Series are told apart by shape as well as color (`SeriesMark`).
- Every tappable thing has a hit area of at least 44 x 44 pt.
- No text under 11 pt, and all text scales with Dynamic Type.
- Copy text exactly as written here, including capitals. Buttons use Title Case, headings use sentence case. Do not add em dashes, separators with dots, or extra labels.
- Do not hardcode sample strings inside views. They come from the files in `Data/`.

## Open points for Logan

Build these as described and list them in your final message. Do not solve them on your own.

- **Live Activities:** Settings has a toggle and Pro has a line for them, but the feature is not being built yet. Both must be hidden before the App Store if that is still true.
- **Pro:** the trial button, Restore Purchases and Manage Subscription are stand-ins. Real ones need StoreKit and products in App Store Connect. The terms and privacy links need real pages.
- **"Read everything inside the app":** showing full stories from other publishers needs their permission. For now, outside headlines open in the browser for everyone.
- **The Glen qualifying time:** the project file says 3:40 PM and the design says 3:35 PM. The app uses the project file.
- **Weather** is a sample. Real data from WeatherKit also needs Apple's attribution mark and link.
- **Live timing** is a simulation. No live source is connected.
