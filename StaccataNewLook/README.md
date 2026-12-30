# Staccata: the new look

This folder is the current design of the whole app. It replaces the look of every older folder (`StaccataHandoff`, `StaccataHome`, `StaccataHomeCards`, `StaccataNews`, `StaccataResults`, `StaccataLive`, `StaccataRedesign`, `StaccataOnboarding`). Where an older folder disagrees, this one wins. The data and the behavior that already work in the app stay as they are. This is a new look, not a new app.

| Folder | What it is |
|---|---|
| `Agents/` | One file per agent: which screens, which files, when it is done |
| `Screens/` | The finished design, light and dark. The number is the agent that builds it. "Whole page" is the same screen with nothing cut off |
| `Measurements/` | Position, size, font size and color of everything on a screen, in points, on a 402-point wide iPhone |
| `Assets/Images/` | The only two new pictures. Everything else is already in the app |
| `Reference/` | The onboarding prototype with every exact animation time, and the track outlines it uses |

Where text and a picture disagree, the text wins. The pictures use the font Inter. The app keeps the system font, so widths can differ by a point or two.

## The idea

- **One big thing first:** the 3D track, the helmet or the winner. It stands directly on the page, never in a card.
- **Everything after it is in soft cards,** so the sections are easy to tell apart.
- **Little mountains only where something begins:** at the top of a page, on the Next Sunday card, on the first race day of a month in Schedule, and on the Pro card in Profile. Nowhere else.
- **Premium and calm, not loud racing.** Color comes from the tracks, helmets and bars. The page itself is gray.

## Rules that are never broken

1. No line or divider above a title, and none between sections. Thin lines are only allowed between rows you drag or switch, in Profile and Edit Home.
2. Red text only means "you can tap this".
3. Nothing is faded because it has not started yet.
4. No pulsing dots. No videos.
5. No big car numbers.
6. Light mode stays light from top to bottom, dark stays dark.
7. The logo is one piece in one color. The loading background is white or black, never red.
8. Real controls from Apple where they exist. Everything you can tap is at least 44 by 44.
9. Dynamic Type up to the largest size, VoiceOver, Reduce Motion and Increase Contrast work on every screen.
10. Plain, short words. American spelling and units.
11. The testing section in Profile (`#if DEBUG`) stays, and never gets into a Release build.
12. Do not invent data. What we do not have is left out.

## Colors

Change these in `Staccata/Colors.xcassets`, keep the high contrast versions, and every screen follows.

| Name | Light | Dark |
|---|---|---|
| `AppBackground`, `SceneFloor`, `SheetBackground` | #E8E8E8 | #25262C |
| `Card`, `Panel`, `PanelCard`, `SheetGroup` | #F3F3F3 | #303138 |
| `Ink` | #0D0D0F | #F7F7F8 |
| `InkSecondary` | #55555A | #B0B0B7 |
| `PageFill` (new): a second button or a chosen block directly on the page | #F8F8F8 | #38393F |
| `CardFill` (new): the same thing inside a card | #E2E2E5 | #42434B |
| `Hairline` | black 14% | white 17% |
| `BrandAccent`: red text you can tap | #BB1804 | #FF8069 |
| `MainButton` / `OnMainButton` | Ink / AppBackground | Ink / AppBackground |

The series colors, `SafetyCar` and `BrandRed` stay as they are.

## The card

- Corner radius 34, continuous. 10 from each screen edge, 14 between cards.
- Inside: 26 at the top, 18 at the sides, 22 at the bottom. So text in a card starts at 28, and text on the page starts at 20.
- One flat color, `Card`. A 1-point lighter top edge: white 90% in light, white 7% in dark. Shadow: black 5% in light and 16% in dark, y 10, blur 26 (a SwiftUI radius of 13).
- With mountains: `scene-mountains` at the very top of the card, 402 wide and 700 high, moved up by 74, cut to 150 high, and faded out from 45% to 96% of that. The text starts at 98 instead of 26. In dark, brighten it by 1.45. When a page has more than one, mirror every second one.

## Text

Always scale with Dynamic Type. For a size that is not an Apple text style, use `@ScaledMetric` relative to the style in the table.

| Use | Size and weight | Scales with |
|---|---|---|
| The big name or time: Austria, Lap 32, Antonelli | 54 bold, smaller only when it does not fit | `.largeTitle` |
| Page title of a tab, and the title of an article card | 28 to 34 bold | `.title` |
| Title of a card | 26 bold | `.title2` |
| Number beside the big name, name in a list with a track | 20 to 26 bold | `.title3` |
| Row, button, chip | 17 semibold | `.body` |
| Running text | 17 regular, `InkSecondary` | `.body` |
| Small second lines and labels | 15 medium, `InkSecondary` | `.subheadline` |

## Buttons and controls

- Main button: 54 high, fully round, `MainButton`. One per screen part. The second button beside it uses `PageFill` or `CardFill`.
- Round buttons in the corners, the chips, the tab bar and the live bar are Liquid Glass (`.glassEffect`).
- **Helmet and Stripe** in Profile and in the onboarding is the sliding control: a segmented control you can also drag. Reuse `SegmentBar`.
- Tabs inside a page (Order, Updates, Right now) are 26-point words: the chosen one in `Ink`, the others in `InkSecondary`.
- Switches are black in light mode and white in dark mode, never green.

## Picture names in `Measurements`

The files in `Measurements` use the short names from my design. In the app they are:

| In `Measurements` | In the app |
|---|---|
| `vemptyracehills` | `scene-mountains` |
| `qaustria`, `qspa`, `qglen`, `n3sonoma` | `hero-austria`, `hero-spa`, `hero-glen`, `hero-sonoma-sky` |
| `austria`, `mid-ohio-purple` and other track names | `circuit-` and the same name |
| `h_...`, `n_...` (NASCAR tracks) | `circuit-...-sky` |
| `hbf1`, `hbgtwc`, `hbimsa`, `hbnascar`, `hbindy`, `hbwec` | the big helmet of that series: `helmet-body-...` with the white stripe |
| `hbblack` with `hstripe-red` | the helmet the person painted |
| `barf`, `barg`, `bari`, `h_bars`, `barn`, `barw` | `timeline-bar-f1`, `-gtwc`, `-imsa`, `-nascar`, `-indycar`, `-wec` |
| `disc` | `brake-disc` (new) |
| `qaustria-yellow` | `hero-austria-yellow` (new) |
| `padl`, `icoh` | the two app icons to choose from |
