# 4. Screens

Each section lists the screen from top to bottom, then its taps and states. All values are points on a 402 pt wide screen. Exact positions are in `Measurements/` under the same number. "Heading" means `.title2.bold()` in `Ink`, 20 pt from the left.

---

## 01 Today, race day

Pictures: `01-Today`, `Today-scrolled`. Shown when a followed series has a race today that has not finished.

1. **Title** "Today", subtitle "Sunday, June 28", round "L" button on the right (label "Your profile and settings").
2. **Hero**, one tap area, opens the live race.
   - `CircuitWithCars` at width + 18, starting 6 pt above the end of the title block, with 22 pt discs and 9 pt dots.
   - Material panel, 16 pt side margins, radius 32, height 250, overlapping the lower part of the circuit (its top is 246 pt below the top of the picture). Padding 17 top, 20 sides.
   - Row: "Austrian Grand Prix" title2 bold, `LiveBadge` at the right.
   - Row: "Lap 32 of 71" and "39 to go", 15 medium secondary.
   - `ProgressTicks`, Today size, 5 above, 13 below.
   - Three rows, 42 high, hairline above each: position 17 semibold secondary in a 26 wide column, name 17 semibold, gap 15 medium secondary ("Leader", "+2.1s").
   - If no race is live yet, use the first one to start: no cars, no badge, no ticks. Show the quiet day panel (screen 02) with "Next race, IMSA" and the start time.
3. **Heading** "Your Sunday" (the weekday follows the date).
4. **Timeline card**, radius 30, padding 16 top, 18 sides, 14 bottom.
   - Sentence, 17 regular: "Austria and Spa overlap, and both finish **around 10:30**." Bold part semibold. Show a sentence like this only when two races are live and end within 15 minutes of each other. Otherwise leave it out.
   - One row per race today, 13 above each: title 17 semibold, status 15 medium at the right. Live status is `Ink` ("Lap 32", "49 min left"). Upcoming is secondary ("12:10 PM").
   - Under each title, 8 below: a 12 pt capsule track in `SurfaceFill` with the race's time span filled in the series color. The axis runs from 8:00 AM to 6:30 PM: `x = (hour - 8) / 10.5`. A race that began yesterday starts at the left edge.
   - A "now" marker crosses every track: 2 wide, 20 high, `Ink`, with a 2 pt card colored edge.
   - Axis labels 10 below: "Now" (12 bold, at the marker), "Noon", "2", "4", "6 PM" (12 medium secondary).
   - Each row opens its race.
5. **Heading** "Coming up", with "See Schedule" at the right (15 medium accent), which switches to the Schedule tab.
6. **Posters**, sideways scroll that snaps to each poster, 16 pt margins, gap 12. Poster 236 x 276, radius 30, series color, light rim. Venue 15 medium, title 20 bold, picture 255 wide centered a little low, date 15 semibold at the bottom left ("Sun, Jul 5"). Next two to five race weekends after today. Opens the race page.
7. **Heading** "Top story" with "All News".
8. **Story card**, radius 30, padding 10: picture 104 x 96, radius 21, showing the brake at 152 pt offset by (-30, -28). Title 17 semibold, "Staccata, 3 min read" 13 secondary. Opens the article.

---

## 02 Today, quiet day

Picture: `02-TodayQuiet`. Shown when no followed series races today.

1. Title and subtitle as above.
2. **Hero:** the next race's circuit without cars. Material panel 142 high, its top 270 below the picture's top: "Next race, Formula 1" 15 medium secondary, "British Grand Prix" title bold, hairline, then "Sunday, 10:00 AM" 17 medium and "In 5 days" 17 semibold `Ink`. Opens the race page.
3. **Heading** "What you missed" with a card, radius 30. Rows 64 high: `SeriesMark` 12, title 17 semibold, "See Result" 15 medium accent, chevron. Races from the last seven days. Opens the result if there is one, otherwise the Results tab. Never show a winner here.
4. **Heading** "After that" with "See Schedule", then the same posters.
5. **Heading** "Top story" as above.

---

## 03 Live race

Pictures: `03-LiveRace`, `LiveRace-*` in States. Toolbar: back, then alerts and share in one group.

1. **Header:** `LiveBadge` and "Formula 1" 15 medium secondary, title "Austrian Grand Prix" large bold, "Red Bull Ring, Spielberg" 17 regular secondary.
2. `CircuitWithCars`, 24 pt discs and 10 pt dots, its top 166 below the screen top. It tucks in under the text.
3. "Lap 32 of 71" 17 semibold and "39 to go" 15 medium secondary, then `ProgressTicks`, live size, 8 below.
4. **Watch row** "Watch on Apple TV".
5. **Segments** Order, Strategy, Updates.

**Order**
- "Running order" 20 bold. At the right a 44 high text button in accent with `arrow.left.arrow.right`. It shows the current mode, "To Leader" or "To Car Ahead", and tapping switches it. Label "Change how gaps are shown".
- Card, radius 28. Rows 60 high: position 20 semibold (40 wide), name 17 semibold over team 13 secondary, gap 17 medium, `TyreBadge`.
- Tapping a row opens it to 124 high with a `SurfaceFill` background, radius 24, inset 4 from the card. It shows three equal columns under the name: "Last lap", "Best lap", "Tyre age", value 17 semibold over label 13 secondary. One row open at a time. Tapping again closes it. The matching car on the map turns black.
- When the order changes, rows slide to their new place.

**Alerts button:** off is a plain bell. On is a white bell in a 38 pt `BrandAccent` circle. Labels "Alert me about this race" and "Alerts on". Share opens the share sheet with the race name and watch link.

**Scrolled past 300:** small title "Austria" with "Lap 32 of 71" 13 medium secondary under it.

## 04 Driver open

Picture: `04-LiveRace-DriverOpen`. The state above with Norris chosen.

## 05 Strategy

Picture: `05-LiveRace-Strategy`.

- "Tyre stints" 20 bold, with a key at the right: a 12 pt dot and "M is medium", a dot and "H is hard", 15 medium secondary. Only list tyres in use.
- Card, radius 28. Rows 44 high in running order: name 15 semibold (96 wide), then a 24 high capsule track for the full 71 laps.
- First stint: tyre color from lap 0 to the stop, its letter at the left and the stop lap at the right, 13 bold `OnGold`. Second stint: from the stop to the current lap, with its letter. 2 pt gap between them. The rest of the track is `SurfaceFill`. It grows with each lap.
- Footnote "The number is the lap each driver stopped on."

## 06 Updates

Picture: `06-LiveRace-Updates`.

- "What happened" 20 bold. Card, radius 28, padding 18. Each item: "Lap 31" 15 semibold secondary (56 wide), then title 17 semibold and detail 15 regular secondary. 15 above and below, no hairlines. Newest first.

## 07 Endurance live race

Picture: `07-LiveRace-Endurance`. Same screen, driven by time.

- "49 min left" and "Finish 10:30 AM". 72 ticks, 70 done.
- Watch on YouTube.
- Segments Order and Updates only. Rows do not open and have no tyre badge.
- Scrolled title "Spa 24 Hours" with "49 min left".

## 08 Live race on the free plan

Picture: `08-LiveRace-FreePlan`. Used for every live race when `isPro` is false. Toolbar: back and share only.

1. Same header and circuit, **without cars**, progress, or segments.
2. Watch row.
3. Card 296 high, radius 30: five rows of the running order, blurred by 9 and at 55%, hidden from VoiceOver. On top, centered: a 56 pt `SurfaceFill` circle with `lock`, "See every car live" title2 bold, "Positions, gaps and tyres for the 39 laps still to come." 15 regular secondary, and a red capsule button "Try Pro Free", 50 high. Opens Pro.
4. "Race results stay free." 13 secondary, centered.

Use made up rows behind the blur, so no real timing leaks.

---

## 09 Schedule, day

Pictures: `09-Schedule-Day`, `Schedule-other-day`, `Schedule-empty-day`.

1. **Pinned header:** month name as the title ("June"), the view switch at the right (two symbols in one glass group, the current one in a 38 pt circle of `Ink` at 13%), and the week strip. Content scrolls under it.
2. **Week strip**, seven equal columns, 12 pt side margins: weekday 12 medium secondary, date 20 semibold in a 38 pt circle, then one 8 pt `SeriesMark` per series that day, 3 apart. The chosen day has an `Ink` circle and `AppBackground` text. Label example: "Friday June 26, Formula 1".
3. **Today** shows a **timeline**.
   - Hours from 8 AM, 70 pt each, first line 14 pt down. Labels 12 medium secondary, right aligned in a 48 pt column, hairline from x 58 to the right margin. "Noon" instead of 12 PM. End one hour after the last race. Hide the label that the time pill would cover.
   - Blocks start at x 58, radius 24, light rim, series color, 3 pt shorter than their time span. Races that overlap share the width with a 6 pt gap.
   - A full width block has the full title 22 bold, "Until 6:10 PM, on Peacock" 15 medium, a large picture, and "Starts in 2 h 29 min" 15 semibold at the bottom.
   - A half width block has the short title 17 semibold, a picture if it is at least 170 high, and at the bottom a still dot with "49 min left" or "Lap 32 of 71".
   - A race that began the day before runs off the top with square upper corners.
   - Now line: a 2 pt `Ink` line across, starting at an `Ink` pill 47 x 22 with "9:41" 13 bold `AppBackground`.
   - Block heights follow the data. The Austria block in the picture is drawn to 10:45, but `weekends.json` ends it at 10:30, so yours is a little shorter.
   - On opening, scroll so the now line is in view.
4. **Any other day** shows session cards: radius 28, picture 76 x 57, title 17 semibold, session name 15 secondary, time 17 medium. Sorted by time, 10 apart. A finished race opens its result, other sessions open the race page.
5. **No sessions:** "No sessions today" 17 regular secondary, centered, 60 pt down.

Not drawn but needed: swiping the week strip sideways moves by a week and updates the month title. Tapping the Schedule tab again returns to today.

## 10 Schedule, month

Picture: `10-Schedule-Month`.

1. Same title and view switch.
2. Weekday names 12 medium secondary. Weeks separated by hairlines, 12 pt side margins.
3. Each day number is 17 medium in a 28 pt circle. The chosen day is bold in an `Ink` circle. Days of the next month are secondary.
4. **Weekend bars** run from a weekend's first to last day: 18 high, 2 pt inset at each end, capsule, series color, title 12 semibold, 8 pt from the left, cut off if too long. Bars that overlap stack in lanes 20 pt apart, first lane 37 below the week's top line. Use `shortTitle` when the full title does not fit.
5. Week height by number of lanes: none 46, one 62, two 82, three 102.
6. **Heading** 20 bold "Sunday, June 28", then that day's races in plain rows 66 high: picture 66 x 49, title 17 semibold, series 15 secondary, status 15 medium. Hairlines start at x 94.

Tapping a day chooses it and updates the list. Tapping a row opens the race. Not drawn but needed: swipe sideways to change month.

---

## 11 and 12 Race page

Pictures: `11-Race-WithWeather`, `12-Race-NoWeather`, `Race-*` in States. For races that have not started. Toolbar: back and share.

1. **Header:** `SeriesMark` 11 and series name 15 medium secondary, title large bold, place 17 regular secondary. Circuit picture at width + 18, its top 122 to 134 below the screen top.
2. Start time as a 40 bold hero ("12:10 PM") with the date 15 secondary. At the right "Starts in" 15 secondary over "2 h 29 min" 20 semibold. Over a day away: "7 days". It counts down by the minute.
3. **Remind Me** button, `BrandRed`, 54 high, with `bell`. Once set: `SurfaceFill` background, `Ink` text, `checkmark`, "Reminder Set". Beside it, 10 apart, a 54 pt round card button with `calendar` that turns into `checkmark` (labels "Add to Calendar", "Added to Calendar").
   - Remind Me asks for notification permission the first time and schedules a local notification 15 minutes before the start. The demo clock is in June 2026, so if the start is already past on the real clock, save the reminder but schedule nothing. If refused, go back to the off state and show an alert with a Settings button.
   - The calendar button uses `EKEventEditViewController`, which needs no calendar permission.
4. **Watch row**, 10 below.
5. **Heading** "Weather for the race", only when there is weather. Card, radius 30.
   - Headline 17 semibold, summary 15 secondary.
   - Seven equal columns: temperature 17 semibold, then a smooth gold line (`SeriesGTWC`, 3.5 wide, round caps) through all points in a 74 pt high chart, each point a 9 pt circle in the card color with a 3 pt gold ring. `y = 10 + (scaleHigh - t) / (scaleHigh - scaleLow) x 50`.
   - Rain below: a bar 26 wide, `max(4, percent x 0.62)` high, radius 8, `RainBar`, at 45% under 25 percent. The percentage above it, 13 semibold `RainText`, only from 10 up. Bars line up at the bottom of a 62 pt area.
   - Hour labels 13 medium secondary. Hairline, then the wind line and "Apple Weather" 13 secondary.
6. **Heading** "Sessions". Card with rows 62 high: name 17 semibold, date 15 secondary, time at the right. Past sessions have a secondary time. The race time is semibold.
7. **Heading** "The circuit". Three equal cards, radius 24, 10 apart, centered: value 22 bold, label 13 secondary. Leave out without data.
8. **Heading** "Who to watch". Card with rows: 44 pt circle in the series color with a symbol, title 17 semibold, detail 15 secondary. Leave out without data.

Scrolled title: "The Glen" with "In 2 h 29 min".

---

## 13 Results, races

Pictures: `13-Results`, `Results-tab-bar-minimized`. Title "Results". The eye button at the right hides or shows all results.

1. **Segments** Races, Standings.
2. Day headings 20 bold ("June 21"), then "May" for anything older.
3. **Lead card**, the newest result: radius 32, series color, light rim, padding 18 and 20. Race name 15 medium, winner 40 bold, team 17 regular. The number picture, 204 wide, at the top right, 20 pt past the edge. `GapSticks` in white for the first five cars, first stick 26 high and the rest 18 at 80%, on a white baseline at 45%. Then rows for second and third, 38 high, split by white hairlines at 28%.
4. **Tiles**, two columns, 10 apart, 226 high, radius 28: race 15 medium, winner 28 bold (shrinks to fit), number picture filling the width at 68 from the top, and at the bottom team or laps on the left and margin on the right, 13 medium.
5. A tile left alone on its row keeps its half width.

## 14 Results, hidden

Pictures: `14-Results-Hidden`, `Results-one-revealed`. For people who have not watched yet.

- The eye becomes `eye.slash` in accent. Labels "Hide results until I tap them" and "Show all results".
- Every winner's name is blurred by 18, the number picture by 34 at 60%, and team, margin, sticks and rows fade out. Race names stay.
- A pill at the bottom left of each card, 36 high, black at 34%: `eye` and "Show", 15 semibold white. While hidden, tapping anywhere on the card reveals that one result. A second tap opens it.
- The setting is saved. Which results were revealed is not.
- While hidden, no other part of the app may give a winner or leader away: the live bar and Search included. A hidden result opened from elsewhere asks first with the same "Show" pill in place of the winner.
- To VoiceOver a hidden card says "Barcelona, result hidden".

## 15 Result

Pictures: `15-Result`, `Result-*` in States. Toolbar: back and share.

1. **Header:** `SeriesMark` 11 and "Formula 1, June 7", title large bold.
2. The number picture, full width, its top 146 below the screen top. It sits close under the title.
3. "Winner" 15 secondary, name 40 bold, "Mercedes, by 6.3 seconds" 17 regular secondary.
4. **At the flag** card, radius 30: title 17 semibold, "All 15 within 49.2s" 15 secondary, then `GapSticks`. First stick 34, second and third 26, others 16. The first three in the series color, the rest `InkTertiary`. Leave the card out when gaps are unknown (Gateway, Detroit).
5. **Heading** from `listTitle` ("Classification" or "Top five"). Card, radius 30, rows 58 high, as in the running order without tyres. First place shows the winning time or laps, the others their gap. Unknown gaps show nothing.
6. **Heading** "Did not finish" and the names in one 17 regular secondary paragraph. Leave out when empty.

Scrolled title: short race name with "Antonelli won".

## 16 Standings

Pictures: `16-Standings`, `Standings-*` in States. The second segment of Results. The eye button is replaced by a menu button "Formula 1" with `chevron.up.chevron.down`.

1. Native `Menu` holding a `Picker` with a checkmark: every series that has standings and is followed.
2. **Leader card**, radius 32, series color: "Leader" and "After Barcelona" 15 medium, name 40 bold, "Mercedes, 41 clear" 17 regular (points ahead of second), points 52 bold with "points" 15 under it.
3. Card, radius 30, rows 64 high for places two to seven: position 20 semibold (36 wide), name 17 semibold with the team 13 secondary beside it, points 17 semibold. Under them a 6 pt track filled to `points / leader's points` in the series color.

Switching series cross fades the content.

---

## 17 News

Pictures: `17-News`, `News-filtered`. Title "News", "L" button.

1. **Filters**, sideways scroll: All, Formula 1, IMSA, IndyCar, GT World. Capsules 38 high (44 pt hit area), padding 16, 15 semibold. Chosen: `Ink` with `AppBackground` text. Others: `SurfaceFill`. Only followed series appear.
2. **Lead story**, only under All: 392 high, radius 34, black. The brake at 480 pt offset by (-66, -62), a black fade over the lowest 210 pt (clear to 86%), "Staccata guide, 3 min read" 15 medium white, title 28 bold white, 20 from the sides and 18 from the bottom. Opens the article.
3. **Heading** "Latest". Cards, radius 28, padding 10, 10 apart: a 104 x 84 series colored picture area, radius 20, with the artwork at 112 wide, headline 17 semibold, then "RACER, yesterday" 13 secondary with a small `arrow.up.right`. Opens the source in the browser. Label: "Track repairs delay qualifying at The Glen, opens RACER".

## 18 Article

Pictures: `18-Article`, `Article-*` in States.

1. **Hero** from the very top of the screen: 452 high, black, lower corners rounded by 40. The brake at 570 pt offset by (-92, -188). Fades at the top (96) and bottom (200). Title 34 bold white with 39 line height, 20 from the sides and 24 from the bottom.
2. Toolbar over it: back, then save and share in one group, with white symbols on dark glass, and a white status bar. Once the hero has scrolled away (past 396), everything returns to the normal look. Use `.toolbarColorScheme(.dark, for: .navigationBar)` while the hero is visible.
3. Byline 15 secondary, intro 20 semibold with 28 line height, body 17 with 27 line height.
4. **Heading** "Three stops to watch" with a card, radius 30: 40 pt red circle with the turn number 20 bold white, title 17 semibold, detail 15 secondary.
5. **Heading** "Why we care" and one paragraph.
6. Link card to the race: picture 80 x 60, title 17 semibold, "Live, lap 32 of 71" 15 secondary, chevron. The status follows `LiveStore`.

Save: `bookmark` turns into `bookmark.fill`. Labels "Save this story" and "Saved".

---

## 19 Search

Pictures: `19-Search`, `Search-*` in States.

- The search tab with the system field: `.searchable(text:prompt:)` with "Races, drivers, circuits". Choosing the tab opens the keyboard at once. Do not draw a field, keyboard or close button.
- **Empty field:** "Recent" 20 bold with up to three past searches, rows 48 high with `clock` (tapping one searches for it). "Series" 20 bold with tiles in two columns, 118 high, radius 28, name 17 semibold, circuit 128 wide at the lower right. The fifth tile spans both columns. "Circuits" 20 bold with a sideways row of cards 132 x 112, radius 26, name 15 semibold underneath.
- **Typing:** results from the first letter, no search button needed. Rows 70 high: picture 66 x 49, title 17 semibold, line 15 secondary, chevron, hairline below. Match any part of the title or subtitle, ignoring case and accents.
- **Nothing found:** "Nothing found. Try a race, driver or circuit." 17 regular secondary, centered.
- Save a search when a result is opened. Start with the sample recents.

---

## 20 Settings

Pictures: `20-Settings`, `Settings-scrolled`. A full height sheet from the "L" button. Title "Settings" in the middle, `xmark` at the left (label "Close"), no grabber. Swiping down closes it.

Background `SheetBackground`, groups `SheetGroup` with radius 28. A `Form` with custom row backgrounds is fine if it matches. Group titles are 17 semibold, footers 13 secondary.

1. **Profile** card: 56 pt `BrandRed` circle with "L" 22 semibold white, "Logan" 20 semibold, "Following 5 series" 15 secondary (counts the toggles, "1 series" when one).
2. **Staccata Pro** card, 104 high, radius 28, black, the brake at the right: title 20 bold, "Live timing in every series" 15 regular, "Try it free for 7 days" 15 semibold in `#FF8A5C`. Opens Pro. When already Pro, the last line reads "You have Pro". The demo starts as Pro, so the picture shows the other state.
3. **My series:** five toggles, 54 high. A 30 pt tile, radius 9, in the series color with a white 14 pt `SeriesMark` (`OnGold` on gold). Footer "Only these appear in Today, Schedule, Results and News." The last one cannot be turned off.
4. **Race day:** tiles in `#4A443E`. "Race Starts", "15 minutes before", on. "Live Activities", "Lock Screen and Dynamic Island", on. "Add Races to Calendar", off. Race Starts sets a reminder for every followed race.
5. **Purchases:** "Manage Subscription", "Restore Purchases".
6. **About:** "Send Feedback" (opens Mail), "Data Sources" (a simple page with the circuit license), "Terms of Use", "Privacy Policy".
7. "Staccata 2.0" 13 secondary, from the real version number.

Toggles use `.tint(Color(.brandRed))`.

There is no appearance or units setting on purpose. The app follows the iPhone.

## 21 Pro

Pictures: `Dark/21-Pro`, `Pro-monthly`. A full screen cover, always dark (`.preferredColorScheme(.dark)` on the cover only).

1. The brake at 560 pt offset by (-88, -206) behind the status bar, fading to black between 214 and 354.
2. `xmark` in a 44 pt glass circle at the top left, label "Close". Returns to wherever Pro was opened from.
3. "Every lap, live" 34 bold.
4. Three lines with 42 pt circles (white at 12%): "Live timing in every series", "Positions, gaps and tyres, lap by lap". "Full stories, no jumping out", "Read everything inside the app". "Live Activities", "The race on your Lock Screen". Second lines 15 regular `#B8B0A8`.
5. Two plan cards side by side, 108 high, radius 26, white at 9%: "Yearly", "$29.99", "$2.50 a month", with a "Save 50%" pill (12 bold `#1C0A04` on `#FF6A3D`). "Monthly", "$4.99", "Billed every month". The chosen one has a 2.5 pt white border, the other 1 pt white at 14%. Yearly is chosen first.
6. White button, 56 high, "Start 7-Day Free Trial" 17 semibold `#14110E`.
7. "Then $29.99 a year. Cancel anytime." or "Then $4.99 a month. Cancel anytime." 13 regular.
8. "Restore Purchases", "Terms of Use", "Privacy Policy" 13 medium, 44 high.

For now the trial button sets `isPro` to true and closes. On short screens the page scrolls and the plans, button and legal line stay at the bottom.
