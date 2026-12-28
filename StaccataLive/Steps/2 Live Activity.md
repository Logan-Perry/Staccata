# Step 2: the Live Activity, and its switch

Pictures: `Screens/2 Live Activity`.

## The switch

Profile, Race day, "Live Activities". It exists, but it does nothing yet and it starts on.

- **Off by default.** Use a new key, `settings.liveActivitiesOn`, so an old "on" does not come along.
- **On:** set `sample.loopStart` to now, start one Live Activity, and reload the widgets. It begins with the countdown and runs the loop.
- **Off:** end every activity of ours with `.immediate`, and stop everything that keeps it running. It is gone from the Lock Screen and the Dynamic Island at once.
- **It turns itself off after 60 minutes**, so I can never forget it. Update the switch too.
- If I swipe the activity away, the switch goes off.
- If Live Activities are off for Staccata in iOS Settings (`areActivitiesEnabled`), put the switch back and show an alert like the one for notifications: "Live Activities Are Off", "Turn them on in Settings to follow a race on your Lock Screen.", with Settings and Cancel. Also watch `activityEnablementUpdates`.
- On launch: switch off, end whatever is left over. Switch on and less than 60 minutes old, carry on with the activity that is there. Never start a second one.
- On the free plan, the switch opens Pro.

This logic belongs in one type owned by `AppModel`, not in a view.

## Keeping it moving while I test

iOS pauses the app a few seconds after I leave it, and then nothing updates the Live Activity. Without a server there is no official way around that. For testing only:

- In **Debug builds**, while the switch is on, play silence with `AVAudioEngine`: category `.playback`, `.mixWithOthers`, so my music keeps playing. Start it when the switch goes on, stop it when the switch goes off or the 60 minutes are over.
- This needs the `audio` background mode. Put it in an Info.plist that only the Debug configuration uses, outside the `Staccata` folder. **A Release build must not contain the audio mode or this code.** Check the built Release app and show me. Apple rejects apps that do this.
- Start it again after a phone call or another interruption.
- Set `staleDate` to one minute after the next update is due, so also one minute after the 90 seconds of the finish. When it is stale, the lap line says "Open Staccata to continue", so it never pretends to be live.
- Later, updates come from a server with ActivityKit push notifications. Keep the place that sends updates separate from the place that makes them, so we can swap it.

## The data

One activity for all races, never one per race. `ContentState` holds up to two races, the first one big, from `app.liveWeekends` in that order, so it follows My series. For each: weekend ID, name, title, series, circuit image, phase, lap, total laps, minutes left, safety car, whether the order is hidden, and the first three with their gaps. When the order is hidden, leave the names out of the state completely. Everything together has to stay under 4 KB.

Update once per lap, and when a phase, My series, or hidden results change.

**Alert** with sound only for the safety car, only in the first loop after I turn it on: "Safety car", "Austria, lap 40 of 71". Every other update is silent.

## Lock Screen

Width comes from the system, 371 here. Side margins 14. Background `Card`. Tapping opens that live race.

| State | Height | What it shows |
|---|---|---|
| Countdown | 90 | The timer in 34 bold with monospaced digits, counting by itself with `Text(timerInterval:)`. Under it "until Austria starts". The track on the right, 110 wide |
| One race | 146 | "Austria" in 22 semibold, "Lap 32 of 71" in 15 under it, the track on the right, 104 wide. A bar 8 high in the series color. Then the first three side by side: ball 26, name in 15 semibold, gap in 13 |
| Two races | 160 | "Austria" in 20 semibold with "Lap 32 of 71" on the right, the bar, the first three, a hairline, then "Spa", "Lionspeed leads", "49 min to go" in one line. No track |
| Safety car | same | A yellow label "Safety car" after the name, #FFCC1F with #14110E text, and the bar is yellow |
| Finish | 142 | "Russell wins" and "Austrian Grand Prix", the helmet of the series on the right, 118 wide. The first three, with "Winner" and then the gaps |
| Order hidden | same | "The order is hidden" and a "Show" button instead of the names. With two races, no "Lionspeed leads". At the finish it says "Austria has finished" |

All five series are followed at the start, so I will normally see two races. Turning GT World Challenge off in My series has to change it to the one-race version right away.

160 is the most iOS allows before it cuts things off. At larger text sizes, drop the gaps first, then the track. Never let it cut a name in half.

"Show" is a `LiveActivityIntent` that reveals the live race in `ResultsPrivacy` and updates the activity, without opening the app.

## Dynamic Island

- **Compact:** the track on the left, 44 wide. On the right "Lap 32" in 15 semibold, in the series color. Before the start, the timer in white, with a fixed width so the island does not stretch. For Spa alone, "49 min". Behind the safety car, "Safety" in yellow. Order hidden: white.
- **Minimal:** the lap number in a ring that fills up.
- **Expanded:** the same as one race on the Lock Screen, on black. Leading for the name and lap, trailing for the track, bottom for the bar and the first three.
- When `isDynamicIslandLimitedInWidth` is available and true, only the number: "32".

## Everywhere else

- **StandBy** (`isActivityFullscreen`): picture 05. Black background, larger text.
- **Apple Watch and CarPlay:** `.supplementalActivityFamilies([.small])`. Name, lap, track 78 wide.

## Pictures

Only from `WidgetImages.xcassets`. iOS can refuse to start an activity when a picture is larger than the space it is in. Use `mini-circuit-…` in the Dynamic Island, the watch and minimal, and `small-circuit-…`, `small-helmet-body-…` and `small-helmet-stripe-…` on the Lock Screen. The part after `circuit-` is the same as in our data.

**Done when**

- A fresh install shows no Live Activity, however long I use the app.
- Switch on, lock the phone, unplugged from Xcode: the lap goes up every 12 seconds for a whole loop, with the countdown, the safety car and the finish, and then it starts again.
- The lap is the same on the Lock Screen, in the Dynamic Island and in the app.
- Switch off: gone within a second, and nothing keeps running.
- Turn it on and off ten times quickly: never two activities.
- With Hide results on, there is no driver or team anywhere, also not in VoiceOver.
- Every state looks right in light, dark, with the largest text, and with the always-on display.
