# Step 3: the order of my series

Pictures: `Screens/3 Series order`.

People can choose which series matters most to them. When two races are live at once, that decides which one goes first.

## Saved once

- `AppSettings.seriesOrder: [Series]`, saved as `settings.seriesOrder`. The default is `Series.allCases`.
- When reading it, leave out what we do not know, and add series that are missing at the end. So a new series later does not break it.
- Series that are switched off keep their place.

## In Profile

- "My series" gets a button on the right of its heading: **Reorder**, in `BrandAccent`. It becomes **Done** while reordering.
- While reordering, the color dot and the switch make room for a handle (three lines, `InkTertiary`, 44 to tap). An open row of colors closes.
- Drag a handle and the row lifts: `Card` as its background, corner radius 18, a soft shadow, 3 percent larger. The others make room with `Theme.spring`. A light tap when it lifts, and one each time it passes another row.
- Letting go puts it down in the new place. Saved at once.
- The page must not scroll while a row is being dragged, and must scroll as always when I touch anything else.
- Under the list, always: "When two races are live at once, the series higher up goes first." in `.subheadline`, `InkSecondary`.

## In Edit Home

The series there are in the same order, with their switch and the normal handle of a list in edit mode, `onMove`. No minus in front of them. The same sentence replaces "Home shows only the series you follow."

## Where it counts

`[RaceWeekend].live(in:at:)` in `RaceWords.swift` is the one place that puts live races in order. Give it the order:

1. The series that is higher in my order.
2. Then the race that finishes first. Only for two races of the same series.

This replaces "lap races come first". From there it reaches Today, the live bar, the Live Activity, the Dynamic Island and the widgets, because they all ask it already. Give `WidgetState` the order too, and reload the widgets when it changes, next to the other settings in `ContentView`.

It also decides between two races that start at the same minute, on Today, in Schedule and in the widgets.

## What it never does

- A live race is always before one that has not started, whatever the order.
- Schedule stays in the order of time.
- It never hides anything.

When the order changes, Today goes back to its first card, so I see the series I just moved up.

**Done when**

- GT World Challenge above Formula 1: Today opens on Spa, and Spa is first in the live bar, the Live Activity, the island and the widgets. Back again: Austria is.
- The order in Profile and in Edit Home is always the same, and survives a restart. Start Over resets it.
- VoiceOver: each handle says "Formula 1, 1 of 6", with the actions Move Up and Move Down, and says the new place after moving.
- With the largest text the names go on two lines and the handles still work.
- Tests for the order, for unknown and missing series, and for a live race against one that has not started.
