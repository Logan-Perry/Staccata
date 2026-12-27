# 1. Foundations

## Colors

Everything is in `StaccataDesign.xcassets`. Xcode generates symbols, so use `Color(.ink)`, `Color(.card)` and so on. Never write hex values in views, except the few listed on the Pro and Settings screens.

| Name | Light | Dark | Use |
|---|---|---|---|
| `AppBackground` | #f4f3f0 | #000000 | Page background |
| `Card` | #ffffff | #191816 | Cards |
| `Ink` | #14110e | #f8f6f3 | Main text |
| `InkSecondary` | #6a645d | #a8a29a | Supporting text |
| `InkTertiary` | #a19a92 | #6f6962 | Chevrons, quiet marks |
| `Hairline` | rgba(70,58,46,.13) | rgba(255,255,255,.11) | Separators |
| `SurfaceFill` | rgba(116,102,88,.13) | rgba(255,255,255,.12) | Tracks, segment background, quiet buttons |
| `BrandAccent` | #d41b05 | #ff5238 | Tappable text, progress ticks |
| `BrandRed` | #dd1f08 | #dd1f08 | Filled buttons, Live badge, toggles |
| `SheetBackground` | #f4f3f0 | #141210 | Settings background |
| `SheetGroup` | #ffffff | #211f1c | Settings groups |
| `TyreHard` | #b5aea6 | #d9d3cb | Hard tyre |
| `TyreMedium` | #f0a81c | #f0a81c | Medium tyre |
| `TyreSoft` | #dd1f08 | #dd1f08 | Soft tyre |
| `RainText` | #1c63c9 | #7db4ff | Rain percentages |
| `RainBar` | #3d8bf2 | #3d8bf2 | Rain bars |
| `SeriesF1` | #dd1f08 | #dd1f08 | Formula 1 |
| `SeriesWEC` | #1f62cc | #1f62cc | WEC |
| `SeriesGTWC` | #f0a81c | #f0a81c | GT World Challenge |
| `SeriesIMSA` | #087360 | #087360 | IMSA |
| `SeriesIndyCar` | #6d43cf | #6d43cf | IndyCar |
| `OnGold` | #1b1408 | #1b1408 | Text on gold |

- Page background is always `AppBackground`. Settings uses `SheetBackground` and `SheetGroup`.
- Text on series colors is white. On gold (`SeriesGTWC`, `TyreMedium`) it is `OnGold`.
- `BrandAccent` is for tappable text and progress ticks. `BrandRed` is for filled buttons, the Live badge and toggles.
- Set `AccentColor` to the same values as `BrandAccent`.
- `Measurements/` also uses a few plain names. `segment-selected`, `tab-selected`, `toggle-off` and `glass` are drawn by the system controls. `material` is the standard material described below. `Card/white` is `Card` on a card and plain white on a colored background.
- High contrast values are already in the color sets. Nothing extra is needed.

## Type

System font only. Use text styles so Dynamic Type works.

| Design size/line | Use |
|---|---|
| 34/41 bold | `.largeTitle.bold()` |
| 28/34 bold | `.title.bold()` |
| 22/28 bold | `.title2.bold()`, section headings |
| 20/25 bold or semibold | `.title3` with that weight |
| 17/22 semibold | `.headline` |
| 17/22 regular, medium | `.body` |
| 15/20 any | `.subheadline` with that weight |
| 13/18 any | `.footnote` with that weight |
| 12/16 any | `.caption` with that weight |
| 11/13 | `.caption2`, tab labels only, drawn by the system |
| 40 bold | Hero words and times: `@ScaledMetric(relativeTo: .largeTitle) var size = 40.0`, `.system(size: size, weight: .bold)` |
| 52 bold | Points total in Standings, same method |

- Do not set tracking by hand. The system font handles it.
- Add `.monospacedDigit()` to times, gaps, laps, points and countdowns.
- Article body is `.body` with `lineSpacing(5)`.

## Spacing and shape

- Cards and controls: 16 pt from the screen edges, so 370 pt wide on a 402 pt screen. Headings and loose text: 20 pt.
- Section heading: 30 pt above, 12 pt below (28 on race and result pages).
- Between stacked cards: 10 to 12 pt.
- All corners are continuous (`RoundedRectangle(cornerRadius:style: .continuous)`).

| Element | Radius |
|---|---|
| Hero panels, results lead card, standings leader card | 32 |
| News lead picture | 34 |
| Content cards, posters | 30 |
| Row cards, running order, result tiles, buttons 56 high | 28 |
| Expanded row, schedule blocks, fact cards | 24 |
| Bars and pills | half their height |

- The layout must stretch from 375 to 440 pt wide. Widths that fill the screen come from the container, not from fixed numbers. Artwork scales with width and keeps its 4:3 shape.

## Card, rim and shadow

- **Card:** `Card` fill. Light: two shadows of `rgb(40,28,16)`, 4% (y 1, radius 1) and 5% (y 6, radius 10). Dark: no shadow, a 0.5 pt inner stroke of white at 6%.
- **Light rim**, on colored cards and filled buttons: a 1.2 pt inner stroke with a linear gradient running from the top left to the bottom right: white 55%, white 10% at 30%, clear at 50%, white 10% at 72%, white 55%.
- **Hairline:** 0.5 pt, `Hairline`. It starts where the text starts, not at the card edge.

## Materials

- Glass: tab bar, toolbar buttons, live bar, search field, menus. The system supplies all of them. Only the Pro close button and the buttons over the article picture may need `.glassEffect(.regular.interactive(), in: .circle)`.
- Content panels that overlap a circuit (Today and quiet Today): `.regularMaterial` in a 32 pt rounded rectangle, plus the card shadow. The bottom of the circuit shows through softly along the panel's top edge.

## Icons

SF Symbols only. The drawings in the pictures stand in for these.

| Where | Symbol |
|---|---|
| Tabs | `stopwatch.fill`, `calendar`, `trophy.fill`, `newspaper.fill`, search role |
| Toolbar | `bell`, `square.and.arrow.up`, `eye`, `eye.slash`, `bookmark`, `bookmark.fill`, `xmark` |
| Schedule view switch | `rectangle.grid.1x2`, `calendar` |
| Rows | `chevron.right`, `tv`, `arrow.up.right` (outside link), `clock` (recent search) |
| Buttons | `bell`, `checkmark`, `calendar`, `arrow.left.arrow.right`, `chevron.up.chevron.down`, `eye`, `lock` |
| Facts and Pro | `stopwatch`, `trophy`, `newspaper`, `bell` |

Weight is semibold in toolbars and rows, and matches the text beside it elsewhere.

## Artwork

- Picture names come from the data files as text, for example `circuit-austria`. Load them with `Image(name)` or `ImageResource(name:bundle:)`. The key in `circuit-paths.json` is the same name without `circuit-`.
- `circuit-*`: transparent 4:3 pictures with a soft shadow built in. Do not add shadows, corners or backgrounds. In dark mode the same file is used.
- `number-*`: the winner's car number, same format.
- `brake`: square, solid black background.
- Circuits without a picture (Le Mans, Road America, Gateway and others) use a **fallback tile**: a rounded rectangle in the series color holding that series' mark in white or `OnGold`. Never show another circuit's picture in its place.
- Circuit outlines come from the MIT licensed project in `Assets/LICENSE-circuits.txt`. Show that text under Settings, Data Sources.

## Motion

| What | How |
|---|---|
| Press on any custom button or card | scale to 0.97, spring, response 0.28, damping 0.8 |
| Row opens, order changes, bars move | `.spring(response: 0.45, dampingFraction: 0.86)` |
| Hide and show results | blur and opacity, 0.35 s ease |
| Live dot | a ring that grows 7 pt and fades, every 2 s |
| Cars | constant speed around the path, see `CircuitWithCars` |
| Title, tab bar, sheet, menu, search | system animation only |

With Reduce Motion on, cars stand still at their positions, and the press scale and springs are replaced by no animation or a short fade. Laps and gaps still update.

Haptics: `.selection` when a segment, day or filter changes. `.success` when a reminder is set or a race is added to the calendar. `.impact(weight: .light)` when a hidden result is shown.

## Accessibility

- Every icon button has a label. The labels are listed in `Docs/4`.
- Combine each row into one element that reads like a sentence, for example "Position 3, Hamilton, Ferrari, 5.8 seconds behind the leader".
- Progress ticks read as "Lap 32 of 71". Decorative pictures are hidden. Live circuits read "Red Bull Ring, 10 cars on track".
- Mark headings with `.isHeader`.
- At accessibility text sizes: rows stack their trailing text under the title, two column grids become one column, and fixed heights become minimum heights.
