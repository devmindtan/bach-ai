#!/usr/bin/env python3
"""Skill DPS bench (production/plans/2026-12-03-improvements.md A1).

Each skill of each class, alone at a level (default 5), in god mode on a fixed field of high-hp monsters:
  single = one monster, crowd = a ring of 24. Runs the run scene headless with --skill-dps=SECONDS, which prints
the damage of every source, and writes production/balance/skill-dps.md (+ .json for tests).

Usage: tools/skill_dps.py [--level 5] [--secs 60] [skill_id ...]
Runs through `limited` (machine rule: heavy jobs capped), one Godot at a time.
"""
import argparse
import json
import os
import re
import subprocess
import sys

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ["knight", "mage", "archer", "assassin"]
LINE = re.compile(r"^SKILLDPS (\S+) ([\d.]+) ([\d.]+)$")


def run(cls, sid, level, secs, crowd):
    args = ["limited", "godot", "--headless", "--path", GAME, "res://src/run/run.tscn", "--",
            "--god", "--demo", "--seed=7", "--class=" + cls, "--stage=6", "--skills=%s:%d" % (sid, level),
            "--crowd=%d" % crowd, "--monster-hp=1000000", "--sim-steps=8", "--skill-dps=%g" % secs]
    try:
        out = subprocess.run(args, capture_output=True, text=True, timeout=180).stdout
    except subprocess.TimeoutExpired:   # a run that never quits (a script that fails to load): report, go on
        print("TIMEOUT %s %s crowd=%d" % (cls, sid, crowd), file=sys.stderr, flush=True)
        return -1.0
    for ln in out.splitlines():
        m = LINE.match(ln.strip())
        if m and m.group(1) == sid:
            return float(m.group(2)) / float(m.group(3))
    return 0.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--level", type=int, default=5)
    ap.add_argument("--secs", type=float, default=60.0)
    ap.add_argument("only", nargs="*")
    a = ap.parse_args()
    rows = []
    for cls in CLASSES:
        d = json.load(open(os.path.join(GAME, "assets/data/upgrades_%s.json" % cls)))
        for u in d["upgrades"]:
            sid = u["id"]
            ts = d["skills"].get(sid)
            if u.get("kind") != "skill" or not ts or ts.get("cast") in (None, "active"):
                continue
            if a.only and sid not in a.only:
                continue
            one = run(cls, sid, a.level, a.secs, 1)
            many = run(cls, sid, a.level, a.secs, 24)
            rows.append({"class": cls, "id": sid, "name": u.get("name", sid), "rarity": u.get("rarity", "?"),
                         "single": round(one, 1), "crowd": round(many, 1)})
            print("%-9s %-16s %-10s single %7.1f  crowd %8.1f" % (cls, sid, rows[-1]["rarity"], one, many), flush=True)
    out = os.path.join(GAME, "production/balance")
    os.makedirs(out, exist_ok=True)
    if a.only and os.path.exists(os.path.join(out, "skill-dps.json")):   # re-measured a few: keep the others' rows
        old = json.load(open(os.path.join(out, "skill-dps.json"))).get("rows", [])
        fresh = {r["id"] for r in rows}
        rows = [r for r in old if r["id"] not in fresh] + rows
    json.dump({"level": a.level, "secs": a.secs, "rows": rows}, open(os.path.join(out, "skill-dps.json"), "w"),
              ensure_ascii=False, indent=1)
    with open(os.path.join(out, "skill-dps.md"), "w") as f:
        f.write("# DPS từng chiêu (cấp %d, %g s, god mode, quái máu cao)\n\n" % (a.level, a.secs))
        f.write("Sinh bởi `tools/skill_dps.py`. single = 1 quái, crowd = vòng 24 quái.\n\n")
        f.write("| Lớp | Chiêu | Độ hiếm | DPS 1 quái | DPS 24 quái |\n|---|---|---|---:|---:|\n")
        for r in sorted(rows, key=lambda r: (r["class"], -r["crowd"])):
            f.write("| %s | %s | %s | %.1f | %.1f |\n" % (r["class"], r["name"], r["rarity"], r["single"], r["crowd"]))
    print("wrote production/balance/skill-dps.md", file=sys.stderr)


if __name__ == "__main__":
    main()
