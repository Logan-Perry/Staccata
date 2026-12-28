# Step 5: the app icon

Pictures: `Screens/5 App icon`.

- The new icon is the red brake pad. Copy `AppIcons.xcassets` into the app target, and remove the old `AppIcon` from `Assets.xcassets`. The old files are still in `Icons/`.
- The other 49 are my helmet in every combination: `helmet-<body>-<stripe>`, with the names from `HelmetColor`, such as `helmet-black-red`. Same color twice is a plain helmet.
- Set `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS` to `YES` for the app target. They add about 40 MB. Tell me the size of the app before and after.

## In Profile

"App icon", between the helmet picker and My series. Two choices next to each other: **Brake Pad** and **Your Helmet**. Icon 66 with corner 17, a 78 wide ring in `Ink` around the chosen one with corner 23, the name in 15 semibold under it.

- Brake Pad is `icon-brake-pad`. Add it to `StaccataDesign.xcassets`.
- Your Helmet is drawn, so it changes while I paint: a gradient from #FFFFFF to #F0F0F2, in dark from #222225 to #0E0E10, with `helmet-body-…` and `helmet-stripe-…` on top. For a tile of size `s`: width `1.032 * s`, left `-0.03 * s`, top `0.117 * s`.

## Changing it

`UIApplication.shared.setAlternateIconName`, with `nil` for the brake pad. Check `supportsAlternateIcons`, and always start from `alternateIconName`, not from something we saved.

iOS shows its own message on every change, and we cannot turn that off properly. So when Your Helmet is chosen and I paint, change the icon **once, when I leave Profile**, not on every tap. If nothing changed, do nothing.

If it fails, put the choice back and say "The Icon Could Not Be Changed".

**Done when**

- The brake pad is on the Home Screen, in Settings, in notifications and in the app switcher, light and dark.
- Your Helmet gives the exact helmet I painted, and so do five other combinations.
- Painting for a while and leaving gives one message, not ten.
