# Staccata: Live Activities, widgets, series colors and the app icon

| Folder | What it is |
|---|---|
| `Steps/` | What to build, in order. One file per step |
| `Screens/` | The finished design, light and dark. The number in front is the step |
| `Assets/WidgetImages.xcassets` | Smaller copies of our own pictures, for the widget extension only |
| `Assets/AppIcons.xcassets` | The new `AppIcon` and the 49 helmet icons, light and dark |
| `Assets/icon-brake-pad.imageset` | The icon as a small picture, for the choice in Profile |

Where the text and a picture disagree, the text wins. The pictures use the font Inter. We use the system font.

The Swift in these files has not been compiled. Treat it as a description that happens to be exact, and fit it to our code.

## Rules for every step

- **One source for everything live.** The app, the widgets and the Live Activity all get the lap, the gaps and the time from `SampleLoop`. No second timer, no second set of numbers.
- **All of it is the sample we already have:** `live.json`, `weekends.json`, `results.json`, `standings.json`. The only thing added to the data is a safety car, in step 1.
- **Live Activities are off until I turn them on.** Nothing may start one by itself.
- **People who hide results never see who leads or who won.** Not in a widget, not on the Lock Screen, not in VoiceOver, not in an alert.
- Text styles from Apple, one title per level, no pulsing dots, nothing faded because it has not started yet, red text only for things you can tap.
- Share files between the app and the widget extension. Do not copy them. Give the extension the same `SWIFT_DEFAULT_ACTOR_ISOLATION` as the app.
