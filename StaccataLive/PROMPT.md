Build Live Activities, widgets, series colors and the new app icon. Everything you need is in the `StaccataLive` folder next to the project.

Before you change anything:

1. Finish or put aside what you are working on, and commit it, so we can always go back.
2. Read `StaccataLive/README.md` completely.
3. Read the code you are about to change. Reuse what is there. Do not write a second version of something we already have.

Then work through `StaccataLive/Steps` in order, 1 to 5, one step at a time. For each step:

- Read its file and look at its pictures in `Screens`, light and dark.
- Tell me your plan in a few lines.
- Build it, run it, and compare your own screenshots with the pictures. Fix what is different before you show me.
- Go through "Done when" one line at a time and tell me what passes and what does not.
- Commit, send me screenshots in light and dark, and wait for my OK before the next step.

What matters most to me:

- **A switch for Live Activities.** It is the one in Profile, under Race day. It is OFF by default and nothing may start a Live Activity unless I turned it on. Turning it off removes it at once and stops everything behind it. It also turns itself off after 60 minutes, because I do not want this app live on my phone all day while I am testing.
- **The same sample data everywhere.** The app, the widgets and the Live Activity use our own sample files and one shared loop. If Austria is on lap 45 in the app, it is on lap 45 on my Lock Screen. No second timer and no second set of numbers.
- **The data runs on a loop so it looks live.** One loop is 10 minutes: a 30 second countdown, laps 32 to 71 at 12 seconds each, a safety car on laps 40 to 43, then the finish for 90 seconds, then again from the start. The time in the app and the clock at Spa move with it.
- **It has to keep moving when the app is closed and the phone is locked,** because that is when I look at a Live Activity. iOS normally pauses the app. Step 2 has a way around that for Debug builds only. It must never be in a Release build, so check the built Release app and show me.
- People who hide results must never see who leads or who won, in a widget, on the Lock Screen, in an alert, or in VoiceOver.
- Do not make up data. The safety car in step 1 is the only thing you add. If something in a picture is not in our data, leave it out and tell me.
- Use only the small pictures in `WidgetImages.xcassets` in the widget extension. A picture that is too big can stop a Live Activity from starting.
- Support the largest text, VoiceOver, Reduce Motion and Increase Contrast in every step, not at the end.
- No pulsing dots. Screenshots only, no videos.

You need a new widget extension target, called `StaccataWidgets`, and an App Group, `group.Staccata.StaccataMotorsport`, for the app and the extension. If Xcode needs me to sign in or click something for that, stop and tell me exactly what to click.

Start with step 1.
