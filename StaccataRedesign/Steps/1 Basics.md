# Step 1: the basics

Everything in `README.md` that is shared, before any screen gets rebuilt.

1. Copy `Assets/*` into `Staccata/StaccataDesign.xcassets/Images`.
2. The colors, and flat dark cards.
3. `ListRow`, the bigger `PositionBall`, the 40 high `SegmentBar`, the black and white main button, chips. Remove `LiveDot` and everything that uses it.
4. `LiveBar` with every live race, and the new `showsLiveBar`.
5. `PanelPage` with the mountains. Try it on the live race page first, only the scene, the header and the leaderboard, and check that dragging, scrolling, closing and the swipe from the left edge all feel right.

**Done when**

- Every tab still works, now in neutral colors, light and dark.
- With two live races the bar shows both, and each one opens its own race.
- Nothing pulses.
- With nothing live, the tab bar never gets small.
- The panel stops in its three places, follows the finger, and its content scrolls normally when it is up.
