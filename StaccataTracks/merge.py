#!/usr/bin/env python3
"""Adds the new tracks to the Staccata project.

Run from the project folder (the one that holds Staccata.xcodeproj):
    python3 StaccataTracks/merge.py
Safe to run more than once. It changes only the files listed at the end of its output.
"""
import json, shutil, sys
from pathlib import Path

here = Path(__file__).resolve().parent
project = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else here.parent
data = project / "Staccata/Data"
images = project / "Staccata/StaccataDesign.xcassets/Images"
if not data.is_dir() or not images.is_dir():
    sys.exit(f"Could not find Staccata/Data and Staccata/StaccataDesign.xcassets/Images in {project}")

def load(path): return json.loads(path.read_text(encoding="utf-8"))
def save(path, value): path.write_text(json.dumps(value, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")

# 1. Pictures
sets = sorted((here / "Assets/Images").glob("*.imageset"))
for s in sets:
    (images / s.name).mkdir(exist_ok=True)
    for f in s.iterdir(): shutil.copyfile(f, images / s.name / f.name)

# 2. Car paths
paths = load(data / "circuit-paths.json")
paths["circuits"].update(load(here / "Data/circuit-paths-to-add.json")["circuits"])
rows = ",\n".join(f'"{k}": {json.dumps(v, separators=(",", ":"))}' for k, v in paths["circuits"].items())
(data / "circuit-paths.json").write_text('{\n"note": ' + json.dumps(paths["note"], ensure_ascii=False) + ',\n"circuits": {\n' + rows + "\n}}\n", encoding="utf-8")

# 3. Weekends: replace the ones that exist, add the rest, keep them in date order
weekends = load(data / "weekends.json")
by_id = {w["weekendId"]: w for w in weekends["weekends"]}
for w in load(here / "Data/weekends-to-add.json")["weekends"]: by_id[w["weekendId"]] = {**by_id.get(w["weekendId"], {}), **w}
weekends["weekends"] = sorted(by_id.values(), key=lambda w: (w["lastDay"], w["weekendId"]))
save(data / "weekends.json", weekends)

# 4. Race details: never replace one that exists
details = load(data / "race-details.json")
have = {d["weekendId"] for d in details["details"]}
details["details"] += [d for d in load(here / "Data/race-details-to-add.json")["details"] if d["weekendId"] not in have]
save(data / "race-details.json", details)

# 5. Nashville start time
fix = load(here / "Data/schedule-fix.json")
schedule = data / "staccata_races_2026.json"
lines = schedule.read_text(encoding="utf-8")
event = next(e for e in json.loads(lines)["events"] if e["id"] == fix["id"])
if event["startET"] != fix["startET"]:
    assert lines.count(event["startET"]) == 1, "Change the Nashville start time by hand"
    schedule.write_text(lines.replace(event["startET"], fix["startET"]), encoding="utf-8")

# 6. Indianapolis: the old picture shows a layout IndyCar no longer uses
search = data / "search.json"
search.write_text(search.read_text(encoding="utf-8").replace('"circuit-indy"', '"circuit-indianapolis-purple"'), encoding="utf-8")

# 7. Credits shown in Settings > Data Sources
shutil.copyfile(here / "LICENSE-circuits.txt", data / "LICENSE-circuits.txt")

# Check that everything lines up
ids = {e["weekendId"] for e in load(schedule)["events"]}
problems = [f"No weekend details for {i}" for i in sorted(ids - set(by_id))]
for w in weekends["weekends"]:
    name = w["circuitImage"]
    if w["weekendId"] not in ids: problems.append(f"{w['weekendId']} is not in the schedule")
    if not name: problems.append(f"{w['weekendId']} has no picture"); continue
    if not (images / f"{name}.imageset").is_dir(): problems.append(f"Missing picture {name}")
    if name.removeprefix("circuit-") not in paths["circuits"]: problems.append(f"Missing car path for {name}")
print(f"Added {len(sets)} pictures. {len(weekends['weekends'])} weekends, {len(details['details'])} race details, {len(paths['circuits'])} car paths.")
print("\n".join(problems) or "Every weekend has details, a picture and a car path.")
