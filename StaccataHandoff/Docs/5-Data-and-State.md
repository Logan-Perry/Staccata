# 5. Data and state

## The clock

Everything reads "now" from `DateProviding`. Never call `Date()` in a view for app logic. Moving cars may use the timeline's own date.

Change the default in `FixedDateProvider` to **Sunday, June 28, 2026, 9:41 AM Eastern**. That is the moment every picture shows: Austria is on lap 32, Spa has 49 minutes left and The Glen starts in 2 h 29 min. Previews for the quiet day use Tuesday, June 30, 2026, 9:41 AM.

Times are shown in Eastern, as the current code already does. Weeks start on Monday in the new design.

## Files

Copy everything from `Data/` into `Staccata/Data/`. Each file has a `note` that says what is real and what is made up.

| File | Holds | Used by |
|---|---|---|
| `staccata_races_2026.json` (already in the project) | Every race and qualifying session | Schedule, Today, race pages |
| `weekends.json` | Title, short title, place, picture, first and last day, end time, where to watch | Everything, joined on `weekendId` |
| `sessions-to-add.json` | Practice and sprint sessions | Schedule list, race pages |
| `live.json` | Two live races: cars, tyres, updates | Live race, Today, live bar |
| `circuit-paths.json` | Car paths | `CircuitWithCars` |
| `race-details.json` | Weather, circuit facts, who to watch | Race page |
| `results.json` | Seven finished races | Results, Result |
| `standings.json` | F1 and IndyCar points | Standings |
| `news.json` | Lead story and six headlines | News, Article, Today |
| `search.json` | Search items, series tiles, circuits | Search |

- Add the cases `practice`, `practice1`, `practice2`, `sprintQualifying` and `sprint` to `SessionKind`, with labels "Practice", "Practice 1", "Practice 2", "Sprint qualifying", "Sprint". Existing cases read "Qualifying" and "Race". For a 24 hour race the race session reads "Start" on its first day and "Finish" on its last.
- Load both session files through the repository and merge them. Do not edit the existing JSON.
- The project file is the truth for which sessions exist. It has a Spa qualifying session on June 26 that the picture does not show. Show it.
- A weekend that is missing from `weekends.json` falls back to the session's own `name`, with no picture (use the fallback tile), no watch row and no place line.
- Series IDs are the project's: `F1`, `WEC`, `IMSA`, `INDYCAR`, `GTWC`. Labels: Formula 1, WEC, IMSA, IndyCar, GT World Challenge. News filters shorten the last one to GT World.

## Repositories

Follow the existing pattern: a `Sendable` protocol for each kind of data, a bundled JSON version, and one place (`AppDependencies.live`) that picks them. Suggested protocols: `WeekendRepository`, `LiveRaceRepository`, `ResultsRepository`, `NewsRepository`, `SearchRepository`. Views never read files. This is what lets a real API replace the samples later without touching screens.

Use `@Observable` view models, `async` loading in `.task`, and show a plain `ContentUnavailableView` with a Try Again button if loading fails.

## Shared state

| Object | Holds |
|---|---|
| `AppShell` | selected tab, one path per tab, whether the live bar shows, open sheet or cover |
| `LiveStore` | live races, current lap, order and gaps, start date for car movement |
| `Settings` | followed series, race start alerts, Live Activities, add to calendar, saved in `UserDefaults` |
| `ResultsPrivacy` | whether results are hidden (saved), and which were revealed (this session only) |
| `Plan` | `isPro`. Starts as `true` so the demo shows live timing |
| `Reminders` | weekends with a reminder, weekends added to the calendar, live races with alerts, saved stories |

Turning off a series in Settings removes it from Today, Schedule, Results, News and the live bar at once.

To reach the free plan while testing, add a **debug only** long press on the version text at the bottom of Settings that flips `isPro`. Wrap it in `#if DEBUG`. It has no visible sign.

## Live simulation

There is one `LiveStore` for the whole app, so Today, the live bar and the live race always agree.

- Laps race (Austria): start on lap 32. Every 12 seconds add one lap. After lap 71, go back to 32.
- For each car: `gap = max(0, gap + gapChangePerLap x (lap - 32))`. Sort by gap. The order changes by itself: Norris passes Leclerc early on.
- "To go" is `71 - lap`, shown as "39 to go". On lap 71 it says "Final lap".
- Tyre shown: `startTyre` until `stopLap`, then `secondTyre`. Tyre age is `lap - stopLap`, or `lap` if the car has not stopped, shown as "7 laps".
- Time race (Spa): nothing changes except car movement. It shows "49 min left".
- Gap text: under a minute "+13.6s". A minute or more "+1:01.0". First place "Leader". In "To Car Ahead" mode show the difference to the car in front.
- Run the timer only while the app is active. Laps keep counting with Reduce Motion on.

## States worth previewing

Race day, quiet day, results hidden, free plan, lap 71, a driver expanded, a race with no picture, a race with no weather, a result with unknown gaps, no search results, a day with no sessions, a load failure, the largest text size.
