# Step 4: the loading animation into Today

Pictures: `Screens/4 Opening into Today`. The time is above every frame.

This one plays on every normal launch. The one for the very first open is step 9.

## The launch screen

iOS shows a static launch screen before our code runs. It has to look the same as the first frame of the animation, so nobody sees a jump: a plain color, no logo. `LaunchBackground` in `Assets/Opening.xcassets` is white, and #0B0B0C in dark mode.

The project makes its launch screen by itself (`INFOPLIST_KEY_UILaunchScreen_Generation`). Replace that with `UILaunchScreen` and `UIColorName` = `LaunchBackground` in the Info.plist. Only Debug has a file now, `Config/Debug-Info.plist`, so Release needs one too. **The background audio mode stays in the Debug file only.** iOS remembers an old launch screen, so delete the app before you check it.

## What happens

| Seconds | |
|---|---|
| 0 to 0.24 | The red pad fades in, in the middle, leaning 8 degrees. #D62C20 |
| 0.12 to 0.76 | Its three slots open from left to right, one after another. They have the color of the background |
| 0.85 | When the data is ready, the morph starts. If not, the pad waits |
| + 0 to 0.62 | The pad grows into the first card on Today, stands up straight, and turns from red to the color of a card while it is still small. The page fades in around it |
| + 0.04 to 0.70 | The three slots become the three rows of that card. The lowest goes first, so they never cross |
| + 0.53 to 1.30 | LIVE opens from left to right, the title comes in, the track draws itself, and each slot wipes away to the right with the real row behind it |
| + 1.36 | Gone. The real page was under it the whole time |

`Swift/OpeningMath.swift` has all of it as math: give it a time and it gives you every shape. Draw it from **one** time value, with `TimelineView(.animation)`, and not from many animations that can run apart. The whole thing is one view on top of `ContentView`.

## The rules

- **Morph into the real card.** Measure the first card and its rows on screen and use those frames. The numbers in the pictures are for one iPhone only.
- **A race that is not live** works the same: the slots become its rows, and there is no LIVE to open. With fewer than three rows, the slots that are left over shrink away.
- When race cards are not the first section, there are no cards, or the text is so large that the rows are not on screen: the pad fades out and the page fades in, 0.3 seconds.
- **A slow start:** after two seconds a thin line appears under the pad, 80 x 3, with the real progress. No spinner. When loading fails, go to our normal page with Try Again.
- **Only for a fresh start.** Coming back to the app while it is still in memory shows the page at once. So does opening it from a widget, a notification or a Live Activity.
- `warmUpRacePage()` and everything else that is heavy waits until it is over.
- The status bar and the home indicator are always readable on the background.
- Results that are hidden stay hidden, also while a row is being uncovered.
- **Reduce Motion:** the pad fades in, then everything fades to the page.
- VoiceOver says "Staccata is loading" once, only if it takes longer than a second, and can use the page as soon as it is there.

**Done when**

- Your frames match the pictures at the same times, light and dark.
- No jump from the launch screen to the first frame, and none from the last frame to the real page. Take a screenshot just before and just after and compare them.
- It stays smooth on a real iPhone, checked with Instruments and not by eye.
- It works on the smallest and the largest iPhone, on a quiet day, with one series, and with results hidden.
