#!/usr/bin/env python3
"""Adds NASCAR to the Staccata project: pictures, colors, races, results, points, news and search.

Run from the project folder (the one that holds Staccata.xcodeproj):
    python3 StaccataOnboarding/NASCAR/merge.py
Safe to run more than once. It only adds. Nothing that is already there is changed or replaced,
except that the GT World Challenge tile in Search is no longer wide, because there are six now.
"""
import json, shutil, sys
from pathlib import Path

here = Path(__file__).resolve().parent
project = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else here.parent.parent
data = project / "Staccata/Data"
images = project / "Staccata/StaccataDesign.xcassets/Images"
colors = project / "Staccata/Colors.xcassets"
widgets = project / "StaccataWidgets/WidgetImages.xcassets"
for folder in (data, images, colors, widgets):
    if not folder.is_dir(): sys.exit(f"Could not find {folder}")

def load(path): return json.loads(path.read_text(encoding="utf-8"))
def save(path, value, indent): path.write_text(json.dumps(value, indent=indent, ensure_ascii=False) + "\n", encoding="utf-8")
def indent_of(path):
    lines = path.read_text(encoding="utf-8").split("\n")
    return len(lines[1]) - len(lines[1].lstrip()) if len(lines) > 2 else None
def add(name): return load(here / "Data" / name)
def update(name, change):
    path = data / name
    before, space = load(path), indent_of(path)
    after = json.loads(json.dumps(before))
    change(after)
    if after != before: save(path, after, space or 1)
    return after

# 1. Pictures and colors
count = 0
for source, target in (("Images", images), ("WidgetImages", widgets), ("Colors", colors)):
    for item in sorted((here / "Assets" / source).iterdir()):
        if not item.is_dir(): continue
        (target / item.name).mkdir(exist_ok=True)
        for file in item.iterdir(): shutil.copyfile(file, target / item.name / file.name)
        count += 1

# 2. Paths of the cars
for name in ("circuit-paths.json", "hero-paths.json"):
    path = data / name
    paths = load(path)
    paths["circuits"].update(add(name.replace(".json", "-to-add.json"))["circuits"])
    rows = ",\n".join(f'"{k}": {json.dumps(v, separators=(",", ":"))}' for k, v in paths["circuits"].items())
    path.write_text('{\n"note": ' + json.dumps(paths["note"], ensure_ascii=False) + ',\n"circuits": {\n' + rows + "\n}}\n", encoding="utf-8")

def missing(rows, new, key):
    have = {row[key] for row in rows}
    return [row for row in new if row[key] not in have]

# 3. Schedule
def races(file):
    new = add("races-to-add.json")
    file["series"] += missing(file["series"], [new["series"]], "id")
    file["events"] += missing(file["events"], new["events"], "id")
season = update("staccata_races_2026.json", races)

def weekends(file):
    file["weekends"] += missing(file["weekends"], add("weekends-to-add.json")["weekends"], "weekendId")
    file["weekends"].sort(key=lambda w: (w["lastDay"], w["weekendId"]))
weeks = update("weekends.json", weekends)

def details(file): file["details"] += missing(file["details"], add("race-details-to-add.json")["details"], "weekendId")
info = update("race-details.json", details)

# 4. Results: newest first, after the results we already have from the same day
MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
def day(result):
    month, number = result["date"].split()
    return (-MONTHS.index(month), -int(number))
def results(file):
    file["results"] += missing(file["results"], add("results-to-add.json")["results"], "id")
    file["results"].sort(key=day)
finished = update("results.json", results)
def points(file): file["standings"] += missing(file["standings"], add("standings-to-add.json")["standings"], "series")
update("standings.json", points)

# 5. News and search
def news(file):
    new = add("news-to-add.json")
    file["filters"] += missing(file["filters"], [new["filter"]], "id")
    file["headlines"] += missing(file["headlines"], new["headlines"], "url")
    file["headlines"].sort(key=lambda h: h["date"], reverse=True)
stories = update("news.json", news)
def search(file):
    new = add("search-to-add.json")
    file["items"] += missing(file["items"], new["items"], "title")
    file["seriesTiles"] += missing(file["seriesTiles"], [new["seriesTile"]], "series")
    if len(file["seriesTiles"]) % 2 == 0:
        for tile in file["seriesTiles"]: tile["wide"] = False
found = update("search.json", search)

# 6. Credits, shown in Settings > Data Sources
credits = data / "LICENSE-circuits.txt"
note = (here / "LICENSE-nascar-tracks.txt").read_text(encoding="utf-8")
old = text = credits.read_text(encoding="utf-8")
if "SRO Motorsports Group, NASCAR," not in text: text = text.replace("SRO Motorsports Group,", "SRO Motorsports Group, NASCAR,", 1)
if note.strip() not in text: text = text.rstrip() + "\n\n\n" + note
if text != old: credits.write_text(text, encoding="utf-8")

# Check that everything lines up
problems = []
flat, upright = load(data / "circuit-paths.json")["circuits"], load(data / "hero-paths.json")["circuits"]
ids, known = {e["weekendId"] for e in season["events"]}, {w["weekendId"] for w in weeks["weekends"]}
problems += [f"No weekend for {i}" for i in sorted(ids - known)] + [f"No races for {i}" for i in sorted(known - ids)]
def picture(name, folder=images):
    if not (folder / f"{name}.imageset").is_dir(): problems.append(f"Missing picture {name}")
for w in weeks["weekends"]:
    if w["series"] != "NASCAR": continue
    name = w["circuitImage"]; key = name.removeprefix("circuit-")
    picture(name); picture(f"hero-{key}")
    for size in ("mini", "small", "big"): picture(f"{size}-{name}", widgets)
    if key not in flat or key not in upright: problems.append(f"Missing path for {key}")
    if w["weekendId"] not in {d["weekendId"] for d in info["details"]}: problems.append(f"No details for {w['weekendId']}")
for r in finished["results"]: picture(r["circuitImage"] or r["numberImage"]); picture(r["numberImage"])
for row in stories["headlines"]:
    if row["circuitImage"]: picture(row["circuitImage"])
for row in found["items"] + found["seriesTiles"]: picture(row["image"])
print(f"{count} pictures and colors. Now {len(season['series'])} series, {len(weeks['weekends'])} weekends, {len(season['events'])} events, "
      f"{len(finished['results'])} results, {len(flat)} tracks.")
print("\n".join(sorted(set(problems))) or "Everything lines up.")
