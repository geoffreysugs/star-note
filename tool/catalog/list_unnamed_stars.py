#!/usr/bin/env python3
"""List named stars the app shows prominently that have no Chinese name, with
the traditional Chinese star name Stellarium gives for the same HIP number.

A star is listed when it is bright (V <= 3) or lies within 60 arcsec of a
double or variable star in the catalogue. Stellarium writes the names in
Simplified Chinese; convert them by hand before adding them to names_zh.csv.

    python tool/catalog/list_unnamed_stars.py
"""

from __future__ import annotations

import hashlib
import json
import math
import pathlib
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA = ROOT / "assets" / "data"
CACHE = ROOT / "tool" / ".cache" / "catalog" / "stellarium_chinese_v26.3.json"
URL = "https://raw.githubusercontent.com/Stellarium/stellarium/v26.3/skycultures/chinese/index.json"


def load(name: str) -> list[dict]:
    return json.loads((DATA / name).read_text(encoding="utf-8"))["objects"]


def chinese_sky() -> dict:
    if not CACHE.exists():
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(URL, timeout=120) as resp:
            CACHE.write_bytes(resp.read())
    print(f"sha256 {hashlib.sha256(CACHE.read_bytes()).hexdigest()}", file=sys.stderr)
    return json.loads(CACHE.read_text(encoding="utf-8"))["common_names"]


def near(a: dict, b: dict) -> bool:
    if abs(a["dec"] - b["dec"]) > 0.02:
        return False
    dra = (a["ra"] - b["ra"]) * math.cos(math.radians(a["dec"]))
    return math.hypot(dra, a["dec"] - b["dec"]) * 3600 < 60


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    names = chinese_sky()
    doubles = load("doubles.json")
    variables = load("variables.json")
    for star in load("stars.json"):
        if "name" not in star or "zh" in star:
            continue
        tags = "D" if any(near(star, x) for x in doubles) else ""
        tags += "V" if any(near(star, x) for x in variables) else ""
        if tags or star["mag"] <= 3.0:
            zh = "|".join(n.get("native", "") for n in names.get(f"HIP {star.get('hip')}", []))
            print(f"{star['name']},{star['mag']},HIP{star.get('hip')},{tags},{zh}")


if __name__ == "__main__":
    main()
