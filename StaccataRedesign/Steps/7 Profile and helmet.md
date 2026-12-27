# Step 7: profile and your helmet

Pictures: `Screens/7 Profile and helmet`. Measurements: `7-…`.

## The helmet

Two pictures on top of each other in the same frame, never one picture per combination:

- `helmet-body-…` with `helmet-stripe-…` on top. 358 x 267 on the profile.
- `helmet-button-body-…` with `helmet-button-stripe-…` for the profile button, 44 x 44, already centered. Do not add an offset.
- Colors: black, red, gold, green, blue, purple, white. The same seven for both parts, so 49 helmets. The same color twice is a plain helmet.
- Default: a black helmet with a red stripe.

Save it in `AppSettings` as one `Codable` value with a body and a stripe. Something like this, not compiled:

```swift
nonisolated enum HelmetColor: String, CaseIterable, Codable { case black, red, gold, green, blue, purple, white }
nonisolated struct HelmetPaint: Codable, Equatable { var body = HelmetColor.black; var stripe = HelmetColor.red }

struct PaintedHelmet: View {
    let paint: HelmetPaint
    var body: some View {
        ZStack {
            Image("helmet-body-\(paint.body.rawValue)").resizable().scaledToFit()
            Image("helmet-stripe-\(paint.stripe.rawValue)").resizable().scaledToFit()
        }
        .accessibilityElement()
        .accessibilityLabel("Your helmet, \(paint.body.rawValue) with a \(paint.stripe.rawValue) stripe")
    }
}
```

**The picker:** `SegmentBar` with Helmet and Stripe, then one row of seven color dots, 28 in size with 48 to tap. The chosen one has a ring in `Ink`. The dots always show the color of the chosen part. A tap paints at once, with a 0.25 second fade and `.sensoryFeedback(.selection)`. VoiceOver: "Red, helmet color, selected".

**`ProfileButton`** shows your helmet instead of the "L", on Today and News.

## First launch

One screen before Today, the first time only: the scene with your helmet, "Paint your helmet", "Pick a color for the helmet and the stripe.", the picker, and "Continue". "Skip" at the top right keeps the default. No account and no permission questions here.

## The profile (`SettingsView`), half open at 500

A `PanelPage` with your helmet in the scene. **Header:** your name and "Following 5 series".

1. The picker.
2. **My series:** a row per series with a small helmet and a switch. The last one cannot be turned off.
3. **Race day:** race starts, Live Activities, add races to Calendar, and "Hide results", which is `privacy.isHiding`.
4. **Reminders:** the races you set one for. Tapping one opens the race. Leave the part out when there are none.
5. **Saved stories:** the same.
6. A card for Staccata Pro, on `PanelCard`. No picture of a brake disc.
7. **About:** manage subscription, restore purchases, send feedback, data sources, terms of use, privacy policy, the version.

Keep the permission question and its alert for race starts, and the long press on the version in debug builds.

## Pro (`ProView`)

A `PanelPage` with the live Austria track in the scene. The panel does not move here. "Every lap, live" in `.largeTitle.bold()`, three rows with a symbol, two cards to choose from with a 2 wide `Ink` border on the chosen one, "Start 7-Day Free Trial", and what it costs after the trial right under the button. Restore, terms and privacy must stay reachable, so keep them at the bottom.

**Done when**

- Painting feels instant, and the profile button has the new helmet as soon as you close the page.
- The choice is still there after a restart.
- First launch shows once, and never again after Skip or Continue.
