# Staccata: practice, qualifying and sprint sessions

89 new sessions and 37 corrections. After this every weekend has practice, and no start time is marked unconfirmed.

## 1. Change the Swift first

The app decodes `session` straight into `SessionKind`, so one unknown kind stops every race from loading. `merge.py` checks for this and stops if a case is missing.

In `Data/RaceModels.swift`, add to `SessionKind`:

```swift
case practice3
case practice4
case finalPractice
case nightPractice
case hyperpole
case superpole
case warmup
```

and to `label`:

```swift
case .practice3: "Practice 3"
case .practice4: "Practice 4"
case .finalPractice: "Final practice"
case .nightPractice: "Night practice"
case .hyperpole: "Hyperpole"
case .superpole: "Superpole"
case .warmup: "Warm-up"
```

Add to `RaceSession`:

```swift
/// `nil` when the finish time was not published.
let end: Date?
// in CodingKeys:
case end = "endET"
```

In `Features/Schedule/DayTimeline.swift`, where a block that is not the main race ends one hour after it starts, use `session.end ?? session.start.addingTimeInterval(3600)`.

## 2. Merge

From the project folder:

```
python3 StaccataSessions/merge.py
```

Then remove any test or sample that expects the old times. Do not add this folder to the app target.

## 3. Things to handle

- **Two qualifying sessions.** Misano, Magny-Cours and Zandvoort have one for each race. They have the ids `-qualifying-1` and `-qualifying-2`. Label them "Qualifying 1" and "Qualifying 2", the way races are numbered now.
- **Very early sessions.** European sessions can start at 3 or 4 AM Eastern, and Fuji's first practice is on Thursday evening, September 24. Check that the day view has room for them.
- **Fuji** now has `firstDay` 2026-09-24, because that is the day it starts in Eastern time.
- **Le Mans and Spa.** The old "qualifying" entries were really Hyperpole and Superpole. Those now have their own entries, and `-qualifying` is the first qualifying session.

## Start times that were wrong

| Session | Was | Now |
|---|---|---|
| Gateway qualifying | Jun 6, 3:00 PM | Jun 6, 4:30 PM |
| Le Mans qualifying | Jun 11, 3:40 PM | Jun 10, 12:45 PM |
| Road America IndyCar qualifying | Jun 20, 3:30 PM | Jun 20, 2:00 PM |
| Spa 24 Hours qualifying | Jun 26, 9:05 AM (Superpole) | Jun 25, 1:45 PM |
| Mosport qualifying | Jul 11, 1:00 PM | Jul 11, 4:00 PM |
| Nashville qualifying | Jul 18, 2:00 PM | Jul 18, 3:00 PM |
| Road America IMSA qualifying | Aug 1, 2:00 PM | Aug 1, 4:25 PM |
| Portland qualifying | Aug 8, 6:00 PM | Aug 8, 7:00 PM |
| Markham qualifying | Aug 15, 3:00 PM | Aug 15, 2:25 PM |
| VIR qualifying | Aug 22, 4:45 PM (broadcast) | Aug 22, 4:50 PM |
| Milwaukee qualifying | Aug 28, 3:00 PM | Aug 29, 11:00 AM |
| Nürburgring qualifying | Aug 29, 10:00 AM | Aug 30, 3:45 AM |
| Laguna Seca qualifying | Sep 5, 6:00 PM | Sep 5, 4:30 PM |
| Zandvoort GT race 1 | Sep 19, 10:45 AM | Sep 19, 8:45 AM |
| Indianapolis qualifying | Sep 19, 4:45 PM | Sep 19, 5:05 PM |
| Fuji qualifying | Sep 26, 1:40 AM | Sep 26, 1:00 AM |

The other unconfirmed ones were already right.

## Planned times, not what happened later

The demo clock is June 28, so these are the times published before each weekend. Some changed on the day:

- Mid-Ohio qualifying ran at 5:15 PM instead of 2:30 PM.
- Markham lost its Friday. Practice 1 ran Saturday at 10:00 AM, practice 2 at 2:30 PM and qualifying at 6:30 PM.
- Nashville's race moved to Monday, July 20 at 3:00 PM.
- Milwaukee's first race was suspended and resumed on Sunday at 6:00 PM.

## Estimates

- Race end times for Monaco, Gateway, Barcelona, Road America, Britain and Milwaukee race 1.
- End times for Formula 1 sessions use the standard lengths: 60 minutes, 45 for sprint qualifying, 30 for the sprint.
- Le Mans practice, Hyperpole and warm-up lengths, GT practice at Magny-Cours and the Nürburgring (80 minutes, the same as Misano and Zandvoort), and IndyCar warm-ups.
- IndyCar sessions without `endET`: the finish was not published, so the app's one hour is used.

## Sources

- Formula 1: two open calendars that agree on every session, [f1calendar.com](https://github.com/sportstimes/f1) and [f1schedule](https://github.com/theOehrly/f1schedule)
- IndyCar: the event pages and weekend schedules on indycar.com, plus pre-race fact sheets
- IMSA: the schedule PDFs on imsa.com
- WEC: fiawec.com, plus published session times for São Paulo, Austin and Le Mans
- GT World Challenge: the event pages and timetables on gt-world-challenge-europe.com
