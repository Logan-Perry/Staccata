# Step 2: NASCAR

Picture: `NASCAR/All NASCAR tracks.png`. There are no new screens. NASCAR looks and works like the other five everywhere.

After this step the app has **six series**. Every step after it counts on that.

## What is in the folder

| In `NASCAR/` | |
|---|---|
| `merge.py` | Puts everything below into the project. Safe to run twice, and it only adds |
| `Assets/Images` | 16 tracks, flat and upright, the helmets, the bar for the day, two car numbers |
| `Assets/WidgetImages` | The same tracks in three small sizes, and the small helmets |
| `Assets/Colors` | `SeriesNASCAR`, `TicksNASCAR` and `OnSky` |
| `Data/` | 16 races from June 7 to September 27, 3 results, the points after San Diego, 3 headlines, search |

Everything is the NASCAR Cup Series in 2026, and real. Never write in what is missing.

## The code, together with the data

The data does not load until the code knows the series, so do both before you build.

1. **`Series`**: `case nascar = "NASCAR"`, between IndyCar and GT World Challenge. That is also its place in every list. In `markOrder` it comes last. The comment says six now.
2. Run `python3 StaccataOnboarding/NASCAR/merge.py` from the project folder. It has to end with "Everything lines up." New pictures and colors are in folders Xcode already knows.
3. The compiler now shows every `switch` that is missing it:

| Where | What |
|---|---|
| `SeriesDisplayNames` | "NASCAR" |
| Chip in `NewsStories` | "NASCAR" |
| `SeriesSwatch` | An eighth color, `sky`, red 66, green 173, blue 224. It is the default of NASCAR |
| `Theme` | `SeriesNASCAR` for large areas and bars, `TicksNASCAR` for marks and the island, `OnSky` for text on top, because white is not readable on it |
| `SeriesPictures`, `init(picture:)` | "sky" and "nascar" |
| `SeriesMark` | A lying oval, 9.6 x 5.4 in the box of 10, with completely round ends |
| `pointsForWin` | `nil`. It depends on the stages |

4. **The big helmet.** The seven colors people can paint their own helmet with stay seven, so do not add sky to `HelmetColor`. Give `Series` the name of its own body picture instead: `helmet-body-sky` for NASCAR, and what it is today for the others. `SeriesHelmet` and `WidgetHelmet` (`small-helmet-body-sky`) both use it. The stripe is white, as always.
5. **Eight colors and the color picker do not fit in one row** at 44 points each. Put them in two rows, five and four, in the list of series in Profile.

## What I should see

- **Today, June 28:** the Toyota/Save Mart 350 at Sonoma, 3:30 PM, on TNT. It is not live in our sample, so it comes after the races that are.
- **Schedule:** its mark under every date it races, with the filter for it.
- **Results:** San Diego, Pocono and Michigan, and its standings.
- **News, Search, Profile, Edit Home, the widgets and reminders:** all have it.
- Search has six tiles, so GT World Challenge is no longer wide.

## Good to know

- Corey Heim won in San Diego but does not race for Cup points, so his points are empty. Austin Hill and two others are the same. Leave them out, do not show 0.
- Keselowski was still driving in San Diego, 16 laps down, one place behind a car that had stopped. Our list wants everyone who finished first, so he is in the group below, with "16 laps down" as the reason.
- Start times are the ones listed for TV. The green flag comes 10 to 30 minutes later, like for IndyCar. When a race ends is an estimate.
- There is no qualifying for NASCAR in the schedule. The times are not known.
- An app that was already installed has a saved list of series without NASCAR, so it is off there. Start Over from step 1 turns it on. No other migration, nobody has the app yet.
- Only the word NASCAR, never its logo.

**Done when**

- All six are in every list, and nothing in the app or in our comments still says five series.
- Following only NASCAR works on every tab and in every widget.
- NASCAR and WEC are easy to tell apart, light and dark, with Increase Contrast, and by shape alone.
- Choosing another color for NASCAR changes its tracks, helmet and marks. Giving it red swaps with Formula 1.
- With results hidden, nothing says who won, not in News either.
- The long names fit: "The Great American Getaway 400" and "North Wilkesboro", also with the largest text.
- All tests pass. Where a test counted something, check the new number by hand before you change it.
