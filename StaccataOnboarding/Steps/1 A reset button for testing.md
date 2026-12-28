# Step 1: a reset button for testing

There is no picture for this one. Use our normal rows and text.

**This button is only for testing and must never be in the final version.** Put everything in this step inside `#if DEBUG`, in a file of its own, such as `Features/Settings/TestingSection.swift`. A Release build must not contain the button, its words or its code.

## What I see

At the very bottom of Profile, under the version number, a section called **Testing** with:

1. **Start Over**, in `BrandAccent`, because it is something you tap.
2. **Show a pretend alerts popup**, a switch. See below.
3. One line in `.footnote`: "Only in test builds. This is not in the final app."

A tap on Start Over asks first:

> **Start Over?**
> This erases everything you chose and begins the onboarding again.
> [Start Over, destructive] [Cancel]

## What it does

Factory settings means the app is exactly as if it was just installed:

| What | How it has to be after |
|---|---|
| Series, their order, colors, helmet, Edit Home, race alerts, calendar switch | The defaults |
| Hidden results, revealed results, and whether a choice was ever made | As if never touched |
| Reminders, live alerts, saved stories, recent searches | Empty |
| Zoom of the day in Schedule, and series hidden there | The defaults |
| Live Activities | Switch off, and a running one ended |
| Notifications of the app | All waiting and delivered ones removed |
| Pro | The free plan, see below |
| App icon | The brake pad. iOS shows its own message when an icon changes, so only change it when it is not the brake pad already |
| Where I was | Every tab at its root, Today selected, Profile closed |
| `hasStarted` | `false`, so the first launch begins again |
| Widgets | Reloaded |

Do it without quitting the app. After Start Over, the first launch is on screen at once. For now that is our old `FirstLaunchView`. From step 5 on it is the new onboarding, and from step 9 on it begins with the loading animation.

## Things that will go wrong if you do not look out for them

- **Old settings can come back.** `AppGroup.moveSettings` copies from `UserDefaults.standard` when `appGroup.hasMovedSettings` is missing. So clear the same keys in `.standard` too, and leave that one key in place.
- **Setting a value saves it.** Our stores save in `didSet`, and `ResultsPrivacy.isHiding` also marks that a choice was made. If you reset by setting the default, it counts as a choice. Clear the saved values first, then let each store read them again, the way `ResultsPrivacy.reload()` does.
- `Reminders` and `LiveActivities` also have things outside of `UserDefaults`. Turn Live Activities off through its own `turnOff()` and wait for it before you clear anything.
- Clear by the prefixes we use (`settings.`, `results.`, `reminders.`, `search.`, `sample.`, `schedule.`), so a setting we add later is included. `schedule.hourHeight` is only in `.standard`, so clear both places.
- Races that were added to Calendar stay there. Say so in the text of the question if any were added.

## Pro

`Plan.isPro` starts as `true` today and is not saved. The onboarding offers Pro, so a new person has to start on the free plan. Save it in our defaults as `settings.isPro`, starting `false`. It is still a stand-in until StoreKit is connected. Keep the long press on the version number that switches it in test builds.

## The alerts popup can only be tested once

iOS shows its notification popup one time for each install, and no app can undo that. Start Over cannot bring it back. So:

- With **Show a pretend alerts popup** on, the onboarding shows our own alert with the same words and buttons, and a title that begins with "Test:". Allow and Don't Allow then do exactly what the real answers do, except that nothing is asked of iOS.
- It starts on when iOS has already been asked, and off when it has not.
- To see the real popup again, delete the app from the iPhone and run it from Xcode again. Write that under the switch in one line.

**Done when**

- I change everything I can in the app, tap Start Over, and every row of the table is right. Then the same after quitting and opening the app again.
- Start Over three times in a row works.
- A test fills every store, starts over, and compares it with a new one. It fails when somebody adds a setting and forgets it here.
- A Release build has no Testing section. The full proof comes in step 10.
