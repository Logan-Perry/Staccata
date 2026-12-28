# Step 4: your own color for every series

Pictures: `Screens/4 Series colors`.

## In Profile

Every row in My series gets a color dot, 26 wide with 44 to tap, before its switch. A tap opens a row of colors under it, and closes any other. The chosen one has a 2 point ring in `Ink`.

| Red | Orange | Gold | Green | Blue | Purple | Pink |
|---|---|---|---|---|---|---|
| #E5382A | #F2711C | #EAB023 | #17A18A | #2F82DC | #864CD4 | #E8468F |

- After those seven, the system `ColorPicker` for any color, without opacity.
- Defaults: Formula 1 red, WEC blue, IMSA green, IndyCar purple, GT World Challenge gold.
- **Two series cannot have the same one of the seven.** If the color is taken, the two series swap.
- "Reset Series Colors" in `BrandAccent` under the list, only when something was changed.
- Save them in the App Group as hex by series. Leave out the ones that are still the default.
- VoiceOver: "Formula 1 color, red", and "Orange, selected".

## What changes color

Everything that stands for a series: tracks, the upright hero tracks, the timeline bars, the small helmets, the big series helmets, `Series.color`, `Series.tickColor`, the marks in the calendar, progress bars, widgets and the Live Activity.

**What stays:** the brand red of LIVE, switches and links, my own helmet, and the app icon.

## The pictures

No new pictures. Every pixel in our art is a gray plus an amount of the series color, so a color matrix swaps only the color and keeps the light and the shadows. With the old color `a`, the new color `b`, both 0 to 1 in sRGB:

```
s1 = a.r + a.g + a.b
s2 = a.r² + a.g² + a.b²
d  = 3 * s2 - s1²
matrix[row][column] = ((s2 - s1 * a[column]) + b[row] * (3 * a[column] - s1)) / d
```

`a` is always the default from the table above, not our asset colors. Use `CIColorMatrix` with a `CIContext` whose `.workingColorSpace` is `NSNull()`, otherwise it works in linear light and the colors come out wrong. Use sRGB for the output.

In the tests, red to blue: #E5382A becomes #2F82DC, #722015 becomes #19426E, and #808080 and white stay the same. Allow 1 off per channel.

- One function that gives a picture for a name and a series. If the color is the default, it returns the original untouched.
- Keep results in an `NSCache` by name and color. Make them off the main thread in the app, and show the new one with a 0.25 second fade.
- In the extension, only recolor `mini`, `small` and `big` pictures. It has very little memory.

## Readable

People can pick any color, so `Series.onColor` has to choose black or white by contrast. When a color is used for text or thin marks, make it darker in light mode or lighter in dark mode until it has 4.5 to 1 for text and 3 to 1 for marks.

**Done when**

- Changing a color changes Today, Schedule, Results, News, Search, the live page, the widgets and a running Live Activity, without restarting.
- Swapping and reset work, and it survives a restart.
- White, black and a bright yellow still give readable text everywhere.
- Scrolling Today is as smooth as before with all five colors changed.
