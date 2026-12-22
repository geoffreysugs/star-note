"""Merge the Moon, planet, double and variable notes and the stories into
assets/data/target_notes.json.

Sources are in this folder (facts and links: sky_notes_sources.md):

- solar_notes.txt, double_notes.txt, variable_notes.txt: a header line
  "@<id>|<kind>|<alias,alias>" followed by ten non-empty lines:

      beginner zh_TW summary, beginner zh_TW observing,
      beginner en summary,    beginner en observing,
      advanced zh_TW summary, advanced zh_TW observing,
      advanced en summary,    advanced en observing,
      story zh_TW,            story en

- stories.txt: a header "+<id of an existing note>|<alias,alias>" followed by
  the zh_TW story and the en story.

Notes of the three new kinds are replaced; the rest are kept and only get the
story and aliases. Run after merge_dso_notes.py:
tool/.venv/Scripts/python tool/content/merge_sky_notes.py
"""

import json
import re
from pathlib import Path

HERE = Path(__file__).parent
NOTES = HERE.parents[1] / "assets/data/target_notes.json"
UPDATED = "2026-12-22"
NEW_KINDS = ("solarSystem", "double", "variable")


def blocks(path, mark):
    current = None
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        if line.startswith(mark):
            if current:
                yield current
            current = (line[1:].split("|"), [])
        else:
            current[1].append(line)
    if current:
        yield current


def localized(lines):
    return {
        "zh_TW": {"summary": lines[0], "observing": lines[1]},
        "en": {"summary": lines[2], "observing": lines[3]},
    }


def main():
    data = json.loads(NOTES.read_text(encoding="utf-8"))
    kept = [n for n in data["notes"] if n["kind"] not in NEW_KINDS]

    added = []
    for name in ("solar_notes.txt", "double_notes.txt", "variable_notes.txt"):
        for head, lines in blocks(HERE / name, "@"):
            if len(lines) != 10:
                raise SystemExit(f"{head[0]}: expected 10 lines, got {len(lines)}")
            note = {"id": head[0]}
            if len(head) > 2:
                note["aliases"] = head[2].split(",")
            note["kind"] = head[1]
            note["story"] = {"zh_TW": lines[8], "en": lines[9]}
            note["beginner"] = localized(lines[:4])
            note["advanced"] = localized(lines[4:8])
            added.append(note)

    by_id = {n["id"]: n for n in kept}
    for head, lines in blocks(HERE / "stories.txt", "+"):
        if head[0] not in by_id or len(lines) != 2:
            raise SystemExit(f"{head[0]}: unknown note or not two lines")
        note = by_id[head[0]]
        note["story"] = {"zh_TW": lines[0], "en": lines[1]}
        if len(head) > 1:
            aliases = note.setdefault("aliases", [])
            aliases += [a for a in head[1].split(",") if a not in aliases]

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
    print(f"{len(added)} sky notes, {len(data['notes'])} notes total")


if __name__ == "__main__":
    main()
