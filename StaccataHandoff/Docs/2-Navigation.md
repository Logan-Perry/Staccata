# 2. Navigation

## Map

```
TabView
├─ Today        root: TodayView (race day or quiet day)
├─ Schedule     root: ScheduleView (day or month, switched in place)
├─ Results      root: ResultsView (Races or Standings, switched in place)
├─ News         root: NewsView
└─ Search       search role, separate round button

Pushed inside any tab:   LiveRaceView, RaceView, ResultView, ArticleView
Sheet:                   SettingsView, from the round "L" button on Today and News
Full screen cover:       ProView, from Settings and from the free plan live race
Outside the app:         news headlines, Watch on ..., opened with openURL
```

The pictures show Schedule day and month, and Results and Standings, as separate files. In the app each pair is one screen that swaps its content, so scrolling, filters and the tab stay put.

## Routes

One enum for everything that can be pushed. Every tab has its own `NavigationStack` and path, so each tab remembers where it was.

```swift
nonisolated enum Route: Hashable, Sendable {
    case liveRace(weekendID: String)
    case race(weekendID: String)
    case result(id: String)
    case article(id: String)
}
```

Opening a weekend from anywhere uses one function: if it is live now, push `liveRace`. If it has a result, push `result`. Otherwise push `race`. The back button always returns to where the person came from. The "Back to Today" style names in the prototype do not apply.

`Data/search.json` uses short strings: `liveRace:<weekendId>`, `race:<weekendId>`, `standings:F1` or `standings:INDYCAR` (switch to Results, show Standings, choose that series), and `schedule` (switch to the Schedule tab). Turn these into real destinations when decoding. For a circuit with a known weekend later in the project file, open that race instead of the Schedule tab.

## Tab bar

Use the system `TabView`. Do not build a custom bar.

```swift
TabView(selection: $shell.tab) {
    Tab("Today", systemImage: "stopwatch.fill", value: AppTab.today) { TodayTab() }
    Tab("Schedule", systemImage: "calendar", value: AppTab.schedule) { ScheduleTab() }
    Tab("Results", systemImage: "trophy.fill", value: AppTab.results) { ResultsTab() }
    Tab("News", systemImage: "newspaper.fill", value: AppTab.news) { NewsTab() }
    Tab(value: AppTab.search, role: .search) { SearchTab() }
}
.tint(Color(.ink))
.tabBarMinimizeBehavior(.onScrollDown)
.tabViewBottomAccessory(isEnabled: shell.showsLiveBar) { LiveBar() }
.tabViewSearchActivation(.searchTabSelection)
```

- The selected tab is black in light mode and white in dark mode, not red. That is what `.tint(Color(.ink))` is for. Set the tint back to `Color(.brandAccent)` inside each tab's content so links and controls there are red.
- The tab bar stays visible on every pushed screen. Never hide it. Only the Settings sheet and the Pro cover go over it.
- It shrinks when scrolling down, by itself.
- `tabViewBottomAccessory(isEnabled:content:)` needs iOS 26.1, which the 26.2 minimum covers.

## Live bar

The strip above the tab bar while a race is live, like the player in Music.

- **Shown** on Schedule, Results, News, and on any pushed race, result or article, while at least one followed series is live.
- **Hidden** on the Today root, on any live race screen, in the Search tab, and when nothing is live.
- `shell.showsLiveBar` is worked out from the selected tab and the last route in that tab's path.
- **Content, normal:** circuit picture 58 x 43, title "Austrian Grand Prix" 15 semibold, second line "Russell leads, lap 32 of 71" 13 regular `InkSecondary`, and a still `BrandAccent` dot 9 pt (never animated) at the right edge.
- **Content, inline** (tab bar shrunk): picture 40 wide, title, "Lap 32 of 71", no dot. Read `@Environment(\.tabViewBottomAccessoryPlacement)` and compare it with `.inline`.
- While results are hidden (see Results), the second line is only "Lap 32 of 71", so it never gives the leader away.
- With two live races it shows the one that finishes first in lap mode, Austria in the sample. Tapping opens that live race in the current tab.
- The system draws the glass. Add no background.

## Toolbars and titles

- **Tab roots:** `.navigationTitle("Today")` with `.toolbarTitleDisplayMode(.inlineLarge)`, so the large title shares its row with the round button on the right, as pictured. When scrolled it becomes a small centered title and the button stays. If `inlineLarge` does not give that result on the current iOS, use `.large` and keep the button in the trailing slot.
- Today has a subtitle under the title: `.navigationSubtitle("Sunday, June 28")`.
- **Trailing item on each root:** Today and News, the round "L" button (first letter of the name, 17 semibold) that opens Settings. Schedule, the day and month switch. Results, the eye button in Races and the series menu in Standings. Search, none.
- **Pushed screens:** the system back button. The big title is part of the page, so the navigation title starts empty. Once the page title has scrolled away (offset past 300), show a small title with a second line under it, using a principal toolbar item that fades in.
- Leave toolbar and tab bar backgrounds alone. The system's scroll edge effect does the fading that the pictures show.
- Two symbol buttons with related jobs share one glass group (alerts and share, save and share). That happens by itself when they are neighbors in `.topBarTrailing`.
