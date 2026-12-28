# Step 5: onboarding, Welcome and Series

Pictures: `Screens/5 Welcome and series`.

The onboarding replaces `FirstLaunchView`. Remove that file when this step is done. It still ends by setting `hasStarted`.

## The frame around every step

- **The scene** is `scene-mountains`, all the way through. It never moves. Things on it change.
- **The panel** is at the bottom, `Panel`, corner radius 38 at the top. It is one panel that changes its height, with a spring of about 0.6 seconds. It cannot be dragged.
- **One main button**, always at the same place: 16 from both sides, 56 high, its bottom edge 82 from the bottom of the screen. Only its words change. Under it there is room for one quiet button or one line of text, 44 high.
- **At the top**, from Series on: Back, four small bars that fill up, and Skip. The bars are 35 x 5 with 6 between them. Welcome and Ready have none of this.

| Step | Height of the panel | Bars filled |
|---|---|---|
| Welcome | 284 | |
| Series | 547 | 1 |
| Helmet, Stripe | 330 | 2, then 3 |
| Reveal | no panel | 3 |
| Alerts | 284 | 4 |
| Pro | 514 | 4 |
| Ready | 284 | |

With large text the panel grows and its content scrolls. The buttons stay where they are.

Build all steps as one flow now, with empty pages for the ones that come later, so Start Over always works.

**Skip** is on Series, Helmet, Stripe and Pro. On the first three it goes to **Alerts**, not to the end, because that is the one step nobody should miss. After Alerts it then goes to Ready, without Pro. What was not chosen gets a default: all series, and a black helmet with a red stripe. On Pro it goes to Ready.

If I close the app halfway, it starts at Welcome again, but my choices are still there.

## Welcome

- **Every race. One app.** / "Schedules, results and news from six series." Count them.
- Button: **Get Started**. Under it: "Free to use, no account needed".
- Above the panel a track draws itself: Austria, then Spa, then The Glen, then Sonoma, with its name and series over it. 2.1 seconds to draw, 1.5 to look at, 1.1 to go away. A white ball, 26 wide, is at the front of the line. Use the upright pictures and `hero-paths.json`.

## Series

- **What do you follow?** Then every series: small helmet, name, and a circle that gets a check.
- Each one I pick lands on a starting grid above the panel, as its big helmet. The first pick is in front, on pole. Taking one away moves the others up.
- **The order of picking becomes the order of my series** from step 3, and the ones I did not pick come after. Follow All uses our normal order.
- Button: "Pick at Least One" (off), "Follow One Series", "Follow 3 Series", "Follow All 6 Series". Under it: **Follow All**, or **Clear All** when all are picked.

The grid, as the top left corner and the scale of a helmet that is 150 x 112:

| Place | x | y | Scale |
|---|---|---|---|
| 1 | 50 | 208 | 1 |
| 2 | 214 | 192 | 0.8 |
| 3 | 90 | 161 | 0.72 |
| 4 | 224 | 143 | 0.62 |
| 5 | 122 | 120 | 0.55 |
| 6 | 234 | 104 | 0.48 |

A light tap for every pick, and a helmet drops onto its place from a little above.

**Reduce Motion:** the track is there, complete, and helmets fade in.

**Done when**

- Start Over brings me to Welcome, and I can go forward and back without anything jumping.
- Picking GT World Challenge first and Formula 1 second gives exactly that order in Profile, and Today opens on Spa.
- Skip on Series follows all six and lands on Alerts.
- VoiceOver reads the title first, says "Step 1 of 4", and says which series are picked.
