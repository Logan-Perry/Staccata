# 3. Shared components

The code here shows the intended approach. It was written without a compiler, so check it against the current SDK and fix what does not build. Keep the numbers.

## SeriesMark

A small shape in the series color, used beside series names, under dates, and in Settings.

| Series | Shape in a 10 x 10 box |
|---|---|
| F1 | filled circle, radius 4.6 |
| WEC | filled square 8.6 with corner radius 1.4, centered |
| IMSA | filled diamond, points at the middle of each side |
| INDYCAR | filled triangle pointing up |
| GTWC | ring: circle of radius 3.5, line width 2.6 |

Sizes: 8 under dates, 11 in page headers, 12 in "What you missed", 14 in the Settings tiles.

## LiveBadge

Capsule 26 high, `BrandRed`, padding 9 left and 11 right, a 7 pt white still dot (never animated), gap 6, "Live" 13 semibold white.

## ProgressTicks

A row of thin upright bars showing how much of the race is done.

- One bar per lap (71). For time races, 72 bars, each 20 minutes of the 24 hours.
- Spread evenly over the full width, lined up at the bottom. Bars are capsules.
- Done bars are `BrandAccent` at full strength. The rest are at 26%. The current one is taller.

| Place | Bar width | Height | Current bar |
|---|---|---|---|
| Today panel | 2 | 10 | 18 |
| Live race | 2.4 | 12 | 22 |

Draw it with `Canvas`, not with 71 views.

## CircuitWithCars

The picture with moving cars. Used on Today and on the live race.

- Picture width is the screen width plus 18, so it runs 9 pt off each side. Height is width x 0.746.
- `circuit-paths.json` holds 350 points per circuit as fractions of the picture. They are an equal distance apart, so constant speed is simply constant index.
- Each car sits at `fraction = (leaderFraction + elapsed / lapSeconds - gap / lapSeconds) mod 1`. `leaderFraction` is 0.78. `lapSeconds` is 68.5 for Austria and 138 for Spa.
- Cars 1 to 3 are white discs with their position in 13 bold: 22 pt on Today, 24 pt on the live race. The others are plain white dots: 9 pt on Today, 10 pt on the live race.
- The chosen driver (tapped in the running order) is a 24 pt black disc with a 2.5 pt white ring and white number, drawn above the rest. It stays black in dark mode.
- Discs have a soft dark shadow. Leaders are drawn last, so they stay on top.
- When positions change, numbers change at once and cars move on along the path. They never jump.

```swift
struct CircuitWithCars: View {
    let image: ImageResource
    let path: [CGPoint]          // fractions of the picture
    let cars: [LiveCar]          // sorted by position
    let lapSeconds: Double
    let start: Date              // from LiveStore, shared by every screen
    var selected: String?
    var big: CGFloat = 24
    var small: CGFloat = 10
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(image).resizable().aspectRatio(4/3, contentMode: .fit)
            .overlay {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
                    let elapsed = reduceMotion ? 0 : context.date.timeIntervalSince(start)
                    Canvas { canvas, size in
                        for (index, car) in cars.enumerated().reversed() where car.name != selected {
                            draw(car, position: index + 1, elapsed: elapsed, in: &canvas, size: size)
                        }
                        if let index = cars.firstIndex(where: { $0.name == selected }) {
                            draw(cars[index], position: index + 1, elapsed: elapsed, in: &canvas, size: size)
                        }
                    }
                }
            }
    }

    private func point(_ car: LiveCar, elapsed: Double, size: CGSize) -> CGPoint {
        var f = (0.78 + (elapsed - car.gap) / lapSeconds).truncatingRemainder(dividingBy: 1)
        if f < 0 { f += 1 }
        let raw = f * Double(path.count), i = Int(raw) % path.count, t = raw - Double(Int(raw))
        let a = path[i], b = path[(i + 1) % path.count]
        return CGPoint(x: (a.x + (b.x - a.x) * t) * size.width,
                       y: (a.y + (b.y - a.y) * t) * size.height)
    }
    // draw(...): fill the disc or dot with a shadow, then the number with canvas.draw(Text)
}
```

Pause the timeline when the view is off screen or the app is not active.

## Segmented control

`Picker` with `.segmented` style and `.controlSize(.large)`, full width inside the 16 pt margins. Used for Order, Strategy, Updates and for Races, Standings.

## RowCard link

"Watch on Apple TV": a 56 pt high card, radius 28, padding 18, `tv` symbol, gap 12, label 17 semibold, chevron at the right. Opens the race's `watchURL`. Leave the row out when there is no URL.

## Main button

54 to 56 high capsule, full width, `BrandRed` with the light rim, white 17 semibold. At most one per screen.

## Session or finishing row

Inside a card with 18 to 20 pt side padding: number column 40 wide (20 semibold), then name 17 semibold with a 13 or 15 regular `InkSecondary` line under it, then the value at the right, 17 medium. Hairline between rows, starting at the name.

## TyreBadge

A 26 pt dark disc `#23201D` with a ring (radius 9.8, width 2.2) in the tyre color and the letter in white, 11 bold. M is medium, H is hard, S is soft.

## GapSticks

The spread at the finish. A baseline with one upright 3 pt stick per car at `gap / largestGap` across the width. The first car at 0 is the tallest. Leave it out when any gap in the list is unknown.

## FallbackCircuit

For places without artwork: a rounded rectangle, radius 14, in the series color with the `SeriesMark` in white or `OnGold`, a third of its height. As a page hero: 220 x 150 centered, radius 32.
