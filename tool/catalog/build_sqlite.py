"""Pack assets/data/{dso,stars}.json into the read-only SQLite asset the app ships.

The JSON files stay the reviewable source (one record per line, readable diffs);
this script turns them into assets/data/catalog.sqlite, which the app opens with
drift (lib/core/data/catalog_database.dart). No network access is needed.

Versioning:
  - PRAGMA user_version = SCHEMA_VERSION. Bump it whenever a table or column
    changes, together with CatalogDatabase.schemaVersion in Dart; the app refuses
    to open a file whose version does not match.
  - meta.data_version = first 16 hex digits of a SHA256 over the canonical JSON
    content. It changes whenever any record changes (new OpenNGC/HYG release,
    corrected Chinese name) and lets saved observations refer to the catalog
    revision they were made against.

Usage (from repo root, standard library only):
    python tool/catalog/build_catalog.py   # when sources or names_zh.csv change
    python -I tool/catalog/build_doubles_variables.py   # to refresh WDS / VSX
    python tool/catalog/build_sqlite.py
"""

from __future__ import annotations

import hashlib
import json
import pathlib
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[2]
IN_DSO = ROOT / "assets" / "data" / "dso.json"
IN_STARS = ROOT / "assets" / "data" / "stars.json"
IN_DOUBLES = ROOT / "assets" / "data" / "doubles.json"
IN_VARIABLES = ROOT / "assets" / "data" / "variables.json"
OUT = ROOT / "assets" / "data" / "catalog.sqlite"

SCHEMA_VERSION = 2

SCHEMA = """
CREATE TABLE meta (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE dso (
  id TEXT NOT NULL PRIMARY KEY,
  des TEXT NOT NULL,
  messier INTEGER,
  caldwell INTEGER,
  type TEXT NOT NULL,
  ra REAL NOT NULL,
  dec REAL NOT NULL,
  con TEXT NOT NULL,
  maj REAL,
  min REAL,
  pa REAL,
  vmag REAL,
  bmag REAL,
  sb REAL,
  hubble TEXT,
  names TEXT,
  zh TEXT,
  zh_alt TEXT,
  zh_draft INTEGER NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX dso_messier ON dso (messier) WHERE messier IS NOT NULL;
CREATE UNIQUE INDEX dso_caldwell ON dso (caldwell) WHERE caldwell IS NOT NULL;

CREATE TABLE star (
  id INTEGER NOT NULL PRIMARY KEY,
  hip INTEGER,
  hr INTEGER,
  hd INTEGER,
  name TEXT,
  bayer TEXT,
  flam INTEGER,
  con TEXT,
  ra REAL NOT NULL,
  dec REAL NOT NULL,
  mag REAL NOT NULL,
  sp TEXT,
  bv REAL,
  pmra REAL,
  pmdec REAL,
  var TEXT,
  zh TEXT,
  zh_alt TEXT,
  zh_draft INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX star_mag ON star (mag);
CREATE INDEX star_hip ON star (hip) WHERE hip IS NOT NULL;

CREATE TABLE double_star (
  id TEXT NOT NULL PRIMARY KEY,
  wds TEXT NOT NULL,
  disc TEXT NOT NULL,
  comp TEXT,
  ra REAL NOT NULL,
  dec REAL NOT NULL,
  mag1 REAL NOT NULL,
  mag2 REAL NOT NULL,
  sep REAL NOT NULL,
  pa REAL,
  year INTEGER,
  sp TEXT
);
CREATE INDEX double_star_mag1 ON double_star (mag1);

CREATE TABLE variable_star (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT NOT NULL,
  ra REAL NOT NULL,
  dec REAL NOT NULL,
  max REAL NOT NULL,
  min REAL NOT NULL,
  period REAL,
  epoch REAL,
  sp TEXT
);
CREATE INDEX variable_star_max ON variable_star (max);
"""

DSO_COLUMNS = ["id", "des", "messier", "caldwell", "type", "ra", "dec", "con", "maj", "min", "pa",
               "vmag", "bmag", "sb", "hubble", "names", "zh", "zh_alt", "zh_draft"]
STAR_COLUMNS = ["id", "hip", "hr", "hd", "name", "bayer", "flam", "con", "ra", "dec", "mag", "sp",
                "bv", "pmra", "pmdec", "var", "zh", "zh_alt", "zh_draft"]
DOUBLE_COLUMNS = ["id", "wds", "disc", "comp", "ra", "dec", "mag1", "mag2", "sep", "pa", "year", "sp"]
VARIABLE_COLUMNS = ["id", "name", "type", "ra", "dec", "max", "min", "period", "epoch", "sp"]
# JSON key -> column, where they differ.
RENAMED = {"m": "messier", "c": "caldwell", "zhAlt": "zh_alt", "zhDraft": "zh_draft"}
# String lists are stored as compact JSON arrays (the Dart side maps them back).
LIST_COLUMNS = {"names", "zh_alt"}


def load(path: pathlib.Path) -> tuple[dict, list[dict]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    return data["meta"], data["objects"]


def row(rec: dict, columns: list[str]) -> tuple:
    values: dict[str, object] = {"zh_draft": 0} if "zh_draft" in columns else {}
    for key, value in rec.items():
        col = RENAMED.get(key, key)
        if col not in columns:
            raise SystemExit(f"{rec['id']}: field {key!r} has no column; update the schema")
        if col in LIST_COLUMNS:
            value = json.dumps(value, ensure_ascii=False, separators=(",", ":"))
        elif col == "zh_draft":
            value = 1 if value else 0
        values[col] = value
    return tuple(values.get(c) for c in columns)


def data_version(*parts: object) -> str:
    canonical = json.dumps(parts, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()[:16]


def main() -> None:
    dso_meta, dso = load(IN_DSO)
    star_meta, stars = load(IN_STARS)
    double_meta, doubles = load(IN_DOUBLES)
    variable_meta, variables = load(IN_VARIABLES)
    for source, records in ((dso_meta, dso), (star_meta, stars), (double_meta, doubles),
                            (variable_meta, variables)):
        if source["count"] != len(records):
            raise SystemExit("meta.count does not match the number of records; rebuild the JSON")

    meta = {
        "schema_version": str(SCHEMA_VERSION),
        "data_version": data_version(dso_meta, dso, star_meta, stars, double_meta, doubles,
                                     variable_meta, variables),
        "double_source": f"{double_meta['source']} {double_meta['version']}",
        "double_count": str(len(doubles)),
        "variable_source": f"{variable_meta['source']} {variable_meta['version']}",
        "variable_count": str(len(variables)),
        "dso_source": f"{dso_meta['source']} {dso_meta['version']}",
        "dso_license": dso_meta["license"],
        "dso_count": str(len(dso)),
        "star_source": f"{star_meta['source']} {star_meta['version']} ({star_meta['commit'][:7]})",
        "star_license": star_meta["license"],
        "star_count": str(len(stars)),
        "star_mag_limit": str(star_meta["magLimit"]),
        "epoch": "J2000",
    }

    tmp = OUT.with_suffix(".part")
    tmp.unlink(missing_ok=True)
    con = sqlite3.connect(tmp)
    try:
        con.executescript(SCHEMA)
        con.executemany("INSERT INTO meta VALUES (?, ?)", sorted(meta.items()))
        con.executemany(f"INSERT INTO dso VALUES ({','.join('?' * len(DSO_COLUMNS))})",
                        (row(r, DSO_COLUMNS) for r in dso))
        con.executemany(f"INSERT INTO star VALUES ({','.join('?' * len(STAR_COLUMNS))})",
                        (row(r, STAR_COLUMNS) for r in stars))
        con.executemany(f"INSERT INTO double_star VALUES ({','.join('?' * len(DOUBLE_COLUMNS))})",
                        (row(r, DOUBLE_COLUMNS) for r in doubles))
        con.executemany(f"INSERT INTO variable_star VALUES ({','.join('?' * len(VARIABLE_COLUMNS))})",
                        (row(r, VARIABLE_COLUMNS) for r in variables))
        con.execute(f"PRAGMA user_version = {SCHEMA_VERSION}")
        con.commit()
        con.execute("VACUUM")
    finally:
        con.close()
    tmp.replace(OUT)
    print(f"{OUT.relative_to(ROOT)}: schema {SCHEMA_VERSION}, data {meta['data_version']}, "
          f"{len(dso)} dso, {len(stars)} stars, {len(doubles)} doubles, {len(variables)} variables, {OUT.stat().st_size / 1024:.0f} KiB")


if __name__ == "__main__":
    main()
