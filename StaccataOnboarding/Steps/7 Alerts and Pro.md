# Step 7: onboarding, alerts and Pro

Pictures: `Screens/7 Alerts and Pro`.

## Alerts, the most important step

**iOS shows its popup only once.** It may only appear after a tap on Turn On Alerts, and never by itself.

- **Never miss a start** / "A heads-up 15 minutes before every race in the series you follow."
- Button: **Turn On Alerts**. Under it: **Not Now**. There is no Skip here, because Not Now already does that.

The scene shows what they would get. My helmet stands behind five start lights:

| Seconds | |
|---|---|
| 0.8, 1.3, 1.8, 2.3, 2.75 | One more red light each time, with a light tap |
| 3.65 | All off. The helmet jumps a little and turns around once. A firm tap |
| 4.15 | A notification drops in: our icon, "The Glen", "Starts in 15 minutes" |

It plays once. A tap on the lights plays it again. The notification names the next real race of a series they follow.

| They tap | What happens |
|---|---|
| Turn On Alerts, then Allow | "Race starts" is on, reminders are planned, next step |
| Turn On Alerts, then Don't Allow | "Race starts" is off, next step. No second question |
| Not Now | "Race starts" is off, **iOS is not asked**, next step. So Profile can still ask later |

If iOS was asked before, use the pretend popup from step 1 in test builds. In the final app, allowed means straight on, and refused means the button opens the iOS Settings.

Look for other places that could ask first. Nothing before this step may call `requestPermission()`.

## Pro

It comes after alerts, so a price can never spoil that popup, and it is not the last step, so it is not what people remember. It has to feel like an offer, not like a wall.

- **Every lap, live** / "Staccata is free. Pro adds these three." Then the three rows, the two plans and the price, with the words we have in `ProView`. Share those parts instead of writing them again.
- Yearly is chosen: $29.99, "$2.50 a month", Save 50%. Monthly: $4.99, "Billed every month". Under them "7 days free, then $29.99 a year. Cancel anytime."
- Button: **Start 7-Day Free Trial**. Under it: **Continue Free**. At the top right: **Skip**. Both go on without Pro.
- At the very bottom: Restore Purchases, Terms, Privacy. Apple wants those here.
- Above the panel, my helmet races three others on the track that comes first in my order. It starts third and takes the lead between second 2 and second 8. A small label says the lap and "You're 3rd", "You're 2nd", "You're leading". One lap is 15 seconds. The others are our white numbered balls. Use the flat track pictures and `circuit-paths.json`.

Purchases are still a stand-in: the button sets `isPro` the way `ProView` does. Do not build a fake App Store sheet.

**Reduce Motion:** the lights are off and the notification is there. The helmet stands still in the lead.

**Done when**

- A fresh install: Not Now, and later the switch in Profile still shows the real iOS popup. This one has to be tested on a deleted and newly installed app.
- Skip on Series, Helmet and Stripe always comes to Alerts.
- Continue Free and Skip both end on the free plan, and nothing in the app acts as if I had Pro.
- With the largest text the price, the trial and Continue Free can all be reached.
