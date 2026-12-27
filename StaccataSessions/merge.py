#!/usr/bin/env python3
"""Adds the practice, qualifying and sprint sessions to the Staccata project.

Do the Swift changes in README.md first. Then, from the project folder:
    python3 StaccataSessions/merge.py
Safe to run more than once.
"""
import json, re, sys
from datetime import datetime, timedelta
from pathlib import Path

here = Path(__file__).resolve().parent
project = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else here.parent
data = project / "Staccata/Data"
load = lambda p: json.loads(p.read_text(encoding="utf-8"))
save = lambda p, v: p.write_text(json.dumps(v, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
new, fix = load(here / "sessions-new.json")["events"], load(here / "corrections.json")

# The app cannot load any race if one session has a kind it does not know.
swift = (data / "RaceModels.swift").read_text(encoding="utf-8")
missing = sorted({e["session"] for e in new} - set(re.findall(r"case (\w+)", swift)))
if missing: sys.exit("Stopped, nothing changed. Add these to SessionKind first: " + ", ".join(missing))

extra = load(data / "sessions-to-add.json")
by_id = {e["id"]: e for e in extra["events"]}
for e in new: by_id[e["id"]] = {**by_id.get(e["id"], {}), **e}
extra["events"] = sorted(by_id.values(), key=lambda e: (e["startET"], e["id"]))

schedule = load(data / "staccata_races_2026.json")
known = {e["id"] for e in schedule["events"]}
unknown = sorted(set(fix["events"]) - known)
if unknown: sys.exit("Stopped, nothing changed. Not in the schedule: " + ", ".join(unknown))
clash = sorted(known & {e["id"] for e in new})
if clash: sys.exit("Stopped, nothing changed. Already in the schedule: " + ", ".join(clash))
for e in schedule["events"]: e.update(fix["events"].get(e["id"], {}))
schedule["events"].sort(key=lambda e: (e["startET"], e["id"]))

weekends = load(data / "weekends.json")
for w in weekends["weekends"]: w.update(fix["weekends"].get(w["weekendId"], {}))

# Checks
problems, days = [], {w["weekendId"]: (w["firstDay"], w["lastDay"]) for w in weekends["weekends"]}
events = schedule["events"] + extra["events"]
for e in events:
    a, b = days[e["weekendId"]]
    if not a <= e["startET"][:10] <= b: problems.append(f"{e['id']} is outside its weekend")
    if e.get("endET"):
        length = datetime.fromisoformat(e["endET"]) - datetime.fromisoformat(e["startET"])
        if not timedelta(minutes=10) <= length <= timedelta(hours=24): problems.append(f"{e['id']} has a strange length")
if problems: sys.exit("Stopped, nothing changed.\n" + "\n".join(problems))

(data / "staccata_races_2026.json").write_text(json.dumps(schedule, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
save(data / "sessions-to-add.json", extra)
save(data / "weekends.json", weekends)
practice = {e["weekendId"] for e in events if "ractice" in e["session"]}
print(f"{len(events)} sessions. {len(practice)} of {len(days)} weekends have practice. "
      f"{sum(not e['timeConfirmed'] for e in events)} start times still unconfirmed.")
