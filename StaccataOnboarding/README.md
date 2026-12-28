# Staccata: testing reset, NASCAR, series order, loading animations and onboarding

| Folder | What it is |
|---|---|
| `Steps/` | What to build, in order. One file per step |
| `Screens/` | The finished design, light and dark. The number in front is the step |
| `NASCAR/` | Everything for the sixth series: races, results, tracks, colors, and a script that adds it all. For step 2 |
| `Swift/OpeningMath.swift` | The timing and the shapes of both loading animations, as plain math |
| `Swift/HelmetPaint.metal` | How the turning helmet gets its two colors |
| `Assets/Opening.xcassets` | The name "staccata" as a vector, and the color of the launch screen |
| `Assets/HelmetTurn` | The helmet from 48 sides |

Where the text and a picture disagree, the text wins. The pictures use the font Inter. We use the system font.

**Nothing in `Swift` has been compiled.** Treat it as a description that happens to be exact, and fit it to our code.

All positions are for a screen of 402 x 874. Use the real sizes and safe areas on other iPhones, and measure the views you morph into instead of using these numbers for them.

## Rules for every step

- **The reset is for testing only.** Every line of it is inside `#if DEBUG`, and so is anything else that only helps me test.
- **Six series,** from step 2 on. Still use `Series.allCases` for every list and count them for every sentence ("from six series"), so nothing has to be written again for a seventh.
- **One order for the series,** saved in `AppSettings`. Nobody sorts live races in another way.
- **The panel, the buttons, the helmet picker, the tracks and the colors already exist.** Use `PanelPage` or its parts, `MainButtonLabel`, `HelmetPicker` colors, `HeroTrack` with `hero-paths.json`, `scene-mountains`, and our color names.
- **Nothing blocks the main thread while something moves.** `warmUpRacePage()` in `ContentView` builds a whole page at launch. It has to wait until the loading animation is over.
- **Reduce Motion:** every step says what happens instead. It is always a short fade, never nothing.
- Text styles from Apple, one title per level, no pulsing dots, red text only for things you can tap.
