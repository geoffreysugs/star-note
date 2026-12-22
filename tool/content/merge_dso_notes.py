"""Merge authored NGC/IC notes into assets/data/target_notes.json.

Source files are tool/content/dso_notes_*.txt. Each entry is a header line
"@<dso.json id>" followed by eight non-empty lines:

    beginner zh_TW summary, beginner zh_TW observing,
    beginner en summary,    beginner en observing,
    advanced zh_TW summary, advanced zh_TW observing,
    advanced en summary,    advanced en observing

All existing "dso" notes are replaced; Messier and spectral notes are kept
untouched. Run: tool/.venv/Scripts/python tool/content/merge_dso_notes.py
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NOTES = ROOT / "assets/data/target_notes.json"
UPDATED = "2026-12-22"


def read_entries():
    entries = []
    for path in sorted(Path(__file__).parent.glob("dso_notes_*.txt")):
        current = None
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line:
                continue
            if line.startswith("@"):
                current = (line[1:], [])
                entries.append(current)
            else:
                current[1].append(line)
    return entries


def localized(lines):
    return {
        "zh_TW": {"summary": lines[0], "observing": lines[1]},
        "en": {"summary": lines[2], "observing": lines[3]},
    }


def main():
    dso = json.loads((ROOT / "assets/data/dso.json").read_text(encoding="utf-8"))
    catalogue = {o["id"]: o for o in dso["objects"]}
    data = json.loads(NOTES.read_text(encoding="utf-8"))

    added, seen = [], set()
    for key, lines in read_entries():
        if key not in catalogue:
            raise SystemExit(f"{key}: not in dso.json")
        if key in seen:
            raise SystemExit(f"{key}: duplicate entry")
        if len(lines) != 8:
            raise SystemExit(f"{key}: expected 8 lines, got {len(lines)}")
        seen.add(key)
        note = {"id": key}
        caldwell = catalogue[key].get("c")
        if caldwell is not None:
            note["aliases"] = [f"C{caldwell}"]
        note["kind"] = "dso"
        note["beginner"] = localized(lines[:4])
        note["advanced"] = localized(lines[4:])
        added.append(note)

    kept = [n for n in data["notes"] if n["kind"] != "dso"]
    data["updated"] = UPDATED
    data["notes"] = kept + added
    text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    # Keep string arrays (aliases) on one line, as the file is hand-edited so.
    text = re.sub(
        r'"aliases": \[([^\]]*)\]',
        lambda m: '"aliases": [%s]'
        % ", ".join(s.strip().rstrip(",") for s in m[1].strip().splitlines()),
        text,
    )
    NOTES.write_text(text, encoding="utf-8", newline="\n")
    print(f"{len(added)} dso notes, {len(data['notes'])} notes total")


if __name__ == "__main__":
    main()
