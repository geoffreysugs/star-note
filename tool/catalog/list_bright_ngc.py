"""List the brightest non-Messier deep-sky objects in assets/data/dso.json.

Used to pick which NGC/IC targets get pre-generated notes (T5.12).
Run: tool/.venv/Scripts/python tool/catalog/list_bright_ngc.py [max_vmag]
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
    limit = float(sys.argv[1]) if len(sys.argv) > 1 else 9.0
    data = json.loads((ROOT / "assets/data/dso.json").read_text(encoding="utf-8"))
    rows = []
    for obj in data["objects"]:
        if "m" in obj:
            continue
        mag = obj.get("vmag", obj.get("bmag"))
        cald = obj.get("c")
        if cald is None and (mag is None or mag > limit):
            continue
        rows.append(obj)
    rows.sort(key=lambda o: o["id"])
    for o in rows:
        print(
            o["id"],
            o.get("type"),
            o.get("con"),
            "C%s" % o["c"] if "c" in o else "-",
            "V%s" % o.get("vmag"),
            "B%s" % o.get("bmag"),
            "%sx%s" % (o.get("maj"), o.get("min")),
            o.get("name", o.get("names", "")),
        )
    print(len(rows), "objects;", sum("c" in o for o in rows), "Caldwell")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
