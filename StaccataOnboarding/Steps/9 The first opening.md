# Step 9: the loading animation for the very first open

Pictures: `Screens/9 First opening`. The time is above every frame.

The same idea as step 4, but with our name, and it ends in Welcome. It plays when `hasStarted` is `false`: once for a new person, and every time after Start Over.

| Seconds | |
|---|---|
| 0.10 to 0.80 | The red pad comes in on the left. Its three slots open |
| 0.60 to 1.58 | It drives to the right and leaves the name "staccata" behind it. It leans back when it pulls away and forward when it brakes |
| 1.58 to 2.10 | It stands there. This is the logo |
| 2.10 to 2.62 | It drives back over the name to the middle, and the name is gone |
| 2.44 to 3.16 | It grows into the panel of Welcome, stands up straight, and turns from red to the color of the panel while it is still small |
| 2.50 to 3.29 | The slots become the title, the line under it and the button |
| 2.52 to 3.12 | The mountains fade in behind it |
| 3.14 to 3.65 | The first two wipe away to the right with the real words behind them. "Get Started" comes in on the button. The track begins to draw |
| 3.72 | Gone. The real Welcome was under it |

- `Swift/OpeningMath.swift` has it all. Use the same view and the same morph as step 4, with other times and other places to go. Not a second copy.
- The name is `wordmark` in `Assets/Opening.xcassets`, 190 wide, in `Ink`. Do not set it in a font. It is uncovered along the leaning edge of the pad, so it looks as if it was behind it.
- **Never split the pad into pieces.** It is always one shape with three slots.
- Measure where the title, the line and the button of Welcome are, and morph into those.
- The panel of Welcome must not slide in by itself here. It is already there.
- A slow start works as in step 4: the logo waits, and after two seconds the thin line shows the real progress. See the picture.
- **Reduce Motion:** the whole logo with its name fades in, stays for a second, and fades to Welcome.
- VoiceOver: "Staccata" once, then Welcome.

**Done when**

- Your frames match the pictures at the same times, light and dark.
- Start Over plays it from the very first frame, and after the onboarding it never plays again.
- No jump at the start, and none when the real Welcome takes over.
