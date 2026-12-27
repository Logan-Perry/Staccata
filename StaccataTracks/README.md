# Staccata: the missing tracks

Everything the app still needed for its 33 race weekends: 26 track pictures, 26 car paths, details for the 23 weekends that had none, and a fix for the Nashville date.

## Add it

From the project folder (the one that holds `Staccata.xcodeproj`), on a clean commit:

```
python3 StaccataTracks/merge.py
```

It is safe to run twice. It should end with "Every weekend has details, a picture and a car path." No Swift changes are needed for the pictures, paths or details to appear.

What it changes, all inside `Staccata/`:

| File | Change |
|---|---|
| `StaccataDesign.xcassets/Images/` | 26 new image sets |
| `Data/circuit-paths.json` | 26 new paths |
| `Data/weekends.json` | 23 new weekends. Gateway, Le Mans and Road America get their pictures. All WEC and IndyCar weekends get a place to watch |
| `Data/race-details.json` | 27 new entries. The Glen and Silverstone are not touched |
| `Data/staccata_races_2026.json` | The Nashville start time |
| `Data/search.json` | Indianapolis uses its corrected picture |
| `Data/LICENSE-circuits.txt` | Credits for all track sources |

`circuit-indy` is no longer used after this. It showed the old Formula 1 layout. `circuit-indianapolis-purple` shows the current road course.

Do not add this `StaccataTracks` folder to the app target.

## Then change three things in Swift

1. **Settings > Data Sources.** Show the first two paragraphs of the text as normal body text under the heading "About this app", and the rest under "Circuit outlines". Make the web addresses tappable links. The OpenStreetMap credit has to link to https://www.openstreetmap.org/copyright.
2. **Map credit.** The credit can stay in Settings, because the pictures are artwork and not a map people browse.
3. **Terms and Privacy** still say "This page is not ready yet." They must be real pages before the app goes to App Review.

## Pictures

- PNG, 1206 x 900, transparent, same tube, light, shadow and 42 degree camera as the existing ones.
- The name is `circuit-<track>-<color>`. The path key is the same without `circuit-`.
- Where two parts of a track run side by side, they are eased apart slightly so both stay visible. This is strongest at Markham, where the two sides of one street are a few meters apart.

## Driving direction

Cars follow each path from the first point to the last. It is already the real direction.

- Counterclockwise: Gateway, Nashville, Milwaukee, Washington, Austin, Laguna Seca, Baku (and Interlagos).
- Clockwise: all the others.

## Nashville

The file was right about when the race ran, but wrong for the demo clock. It was planned for Sunday, July 19 at 5:30 PM ET. Rain moved it to Monday, July 20 at 3:00 PM ET. The app's clock is June 28, so it now shows the planned time. `Data/schedule-fix.json` has the other version, for when the clock moves past that day.

## For Logan to check

- Finish times are estimates, as in the existing file: 1 h 30 m for Formula 1, 2 to 2 h 30 m for IndyCar, and the race length for the timed races.
- "Who to watch" uses 2025 winners only, so nothing gives away a 2026 result.
- Zandvoort in August is a Formula 1 sprint weekend. The schedule file does not have its sprint sessions yet.
- The start times still marked `timeConfirmed: false` in the schedule were not changed.
- Laps are left out where they were not certain: Laguna Seca, Madrid, Milwaukee and Nashville. Nashville ran a shortened 225 laps.
