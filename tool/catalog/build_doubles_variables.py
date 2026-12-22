"""Build the double-star and variable-star JSON from WDS and AAVSO VSX.

Sources (via the CDS VizieR service; see assets/data/ATTRIBUTION.md):
  - B/wds/wds  Washington Double Star Catalog (USNO; Mason et al.)
  - B/vsx/vsx  AAVSO International Variable Star Index (Watson et al.)

Both catalogs are updated continuously, so a later download will differ. The
filtered JSON committed to the repo is the reviewable source of truth; delete
tool/.cache/catalog/{wds,vsx}.tsv to refresh from VizieR.

Outputs (one record per line):
  - assets/data/doubles.json
  - assets/data/variables.json

Usage (from repo root, standard library only):
    python -I tool/catalog/build_doubles_variables.py
    python -I tool/catalog/build_sqlite.py
"""

from __future__ import annotations

import datetime
import hashlib
import json
import pathlib
import ssl
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache" / "catalog"
OUT_DOUBLES = ROOT / "assets" / "data" / "doubles.json"
OUT_VARIABLES = ROOT / "assets" / "data" / "variables.json"

VIZIER = "https://vizier.cfa.harvard.edu/viz-bin/asu-tsv"

# Doubles: pairs a backyard instrument can show.
PRIMARY_MAG_LIMIT = 6.5
SECONDARY_MAG_LIMIT = 10.0
MIN_SEPARATION = 1.0  # arcsec
MAX_SEPARATION = 300.0
MIN_OBSERVATIONS = 3

# Variables: bright at maximum and with a change the eye can notice.
VARIABLE_MAX_MAG = 7.0
MIN_AMPLITUDE = 0.4
VISUAL_BANDS = {"", "V", "v", "Hp", "vis"}
# Eruptive one-off events are not targets that can be planned from a catalog.
SKIP_TYPE_PREFIXES = ("N", "SN", "GRB", "Transient", "PN", "non-cv")

QUERIES = {
    "wds.tsv": [
        ("-source", "B/wds/wds"),
        ("-out", "WDS,Disc,Comp,Obs2,Nobs,pa2,sep2,mag1,mag2,SpType,Notes,RAJ2000,DEJ2000"),
        ("mag1", f"<={PRIMARY_MAG_LIMIT}"),
        ("mag2", f"<={SECONDARY_MAG_LIMIT}"),
        ("-out.max", "unlimited"),
    ],
    "vsx.tsv": [
        ("-source", "B/vsx/vsx"),
        ("-out", "OID,Name,V,RAJ2000,DEJ2000,Type,max,n_max,f_min,min,n_min,Epoch,Period,Sp"),
        ("max", f"<={VARIABLE_MAX_MAG}"),
        ("-out.max", "unlimited"),
    ],
}


def tls_context() -> ssl.SSLContext:
    """Verifies with certifi's roots when installed (the Windows store can lack one)."""
    try:
        import certifi
    except ImportError:
        return ssl.create_default_context()
    return ssl.create_default_context(cafile=certifi.where())


def fetch(name: str) -> pathlib.Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / name
    if not path.exists():
        url = f"{VIZIER}?{urllib.parse.urlencode(QUERIES[name])}"
        print(f"downloading {url}")
        request = urllib.request.Request(url, headers={"User-Agent": "star-note-catalog-build"})
        tmp = path.with_suffix(".part")
        with urllib.request.urlopen(request, timeout=300, context=tls_context()) as resp:
            tmp.write_bytes(resp.read())
        tmp.replace(path)
    return path


def read_vizier(path: pathlib.Path) -> list[dict[str, str]]:
    """Parses VizieR TSV: '#' comments, header, units, dashes, rows."""
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    body = [ln for ln in lines if ln and not ln.startswith("#")]
    if len(body) < 3 or not body[2].startswith("-"):
        raise SystemExit(f"{path.name}: unexpected VizieR output")
    header = body[0].split("\t")
    rows = []
    for line in body[3:]:
        cells = line.split("\t")
        if len(cells) != len(header):
            raise SystemExit(f"{path.name}: ragged row {line!r}")
        rows.append({k: v.strip() for k, v in zip(header, cells)})
    return rows


def num(text: str) -> float | None:
    text = text.strip()
    if not text:
        return None
    try:
        return float(text)
    except ValueError:
        return None


def sexagesimal(text: str, hours: bool) -> float:
    """'06 45 08.9' / '-16 42 58' -> degrees."""
    negative = text.startswith("-")
    parts = [float(p) for p in text.lstrip("+-").replace(":", " ").split()]
    value = sum(p / 60**i for i, p in enumerate(parts))
    if hours:
        value *= 15
    return round(-value if negative else value, 5)


def build_doubles() -> list[dict]:
    pairs = []
    for row in read_vizier(fetch("wds.tsv")):
        sep, mag1, mag2 = num(row["sep2"]), num(row["mag1"]), num(row["mag2"])
        if sep is None or mag1 is None or mag2 is None or not row["RAJ2000"] or not row["DEJ2000"]:
            continue
        if not MIN_SEPARATION <= sep <= MAX_SEPARATION:
            continue
        if mag1 > PRIMARY_MAG_LIMIT or mag2 > SECONDARY_MAG_LIMIT:
            continue
        # Note X: the pair is bogus or could not be confirmed.
        if "X" in row["Notes"]:
            continue
        if (num(row["Nobs"]) or 0) < MIN_OBSERVATIONS:
            continue
        rec: dict[str, object] = {
            "id": f"WDS{row['WDS']}:{row['Disc']}:{row['Comp']}".replace(" ", ""),
            "wds": row["WDS"],
            "disc": " ".join(row["Disc"].split()),
            "ra": sexagesimal(row["RAJ2000"], hours=True),
            "dec": sexagesimal(row["DEJ2000"], hours=False),
            "mag1": mag1,
            "mag2": mag2,
            "sep": sep,
        }
        if row["Comp"]:
            rec["comp"] = row["Comp"]
        if num(row["pa2"]) is not None:
            rec["pa"] = num(row["pa2"])
        if num(row["Obs2"]) is not None:
            rec["year"] = int(num(row["Obs2"]))
        if row["SpType"]:
            rec["sp"] = row["SpType"]
        pairs.append(rec)
    pairs.sort(key=lambda r: (r["mag1"], r["id"], r["sep"]))
    seen: set[str] = set()
    unique = []
    for rec in pairs:
        if rec["id"] not in seen:
            seen.add(rec["id"])
            unique.append(rec)
    return unique


def build_variables() -> list[dict]:
    stars = []
    for row in read_vizier(fetch("vsx.tsv")):
        # V = 0: confirmed variable (1 suspected, 2 constant, 3 duplicate).
        if row["V"] != "0" or not row["RAJ2000"] or not row["DEJ2000"]:
            continue
        kind = row["Type"]
        if not kind or kind.startswith(SKIP_TYPE_PREFIXES):
            continue
        maximum, minimum = num(row["max"]), num(row["min"])
        if maximum is None or minimum is None or row["n_max"] not in VISUAL_BANDS:
            continue
        if maximum > VARIABLE_MAX_MAG:
            continue
        if row["f_min"] == "(":
            # The minimum column holds an amplitude.
            minimum = round(maximum + minimum, 3)
        elif row["n_min"] not in VISUAL_BANDS:
            continue
        if minimum - maximum < MIN_AMPLITUDE:
            continue
        rec: dict[str, object] = {
            "id": f"VSX{row['OID']}",
            "name": " ".join(row["Name"].split()),
            "type": kind,
            "ra": round(float(row["RAJ2000"]), 5),
            "dec": round(float(row["DEJ2000"]), 5),
            "max": maximum,
            "min": minimum,
        }
        period, epoch = num(row["Period"]), num(row["Epoch"])
        if period is not None and period > 0:
            rec["period"] = period
        if epoch is not None:
            rec["epoch"] = epoch
        if row["Sp"]:
            rec["sp"] = row["Sp"]
        stars.append(rec)
    stars.sort(key=lambda r: (r["max"], r["id"]))
    return stars


def write_json(path: pathlib.Path, meta: dict, records: list[dict]) -> None:
    def dump(value: object) -> str:
        return json.dumps(value, ensure_ascii=False, separators=(",", ":"))

    lines = ["{", f'"meta":{dump(meta)},', '"objects":[']
    lines += [dump(r) + ("," if i < len(records) - 1 else "") for i, r in enumerate(records)]
    lines += ["]", "}"]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def meta_for(name: str, source: str, catalog: str, records: list[dict]) -> dict:
    path = CACHE / name
    retrieved = datetime.date.fromtimestamp(path.stat().st_mtime)
    return {
        "source": source,
        "catalog": catalog,
        "version": retrieved.isoformat(),
        "sha256": {name: hashlib.sha256(path.read_bytes()).hexdigest()},
        "epoch": "J2000",
        "count": len(records),
    }


def main() -> None:
    doubles = build_doubles()
    variables = build_variables()
    if not doubles or not variables:
        raise SystemExit("empty result; VizieR column names or filters are wrong")
    write_json(OUT_DOUBLES, meta_for("wds.tsv", "WDS", "B/wds/wds", doubles), doubles)
    write_json(OUT_VARIABLES, meta_for("vsx.tsv", "AAVSO VSX", "B/vsx/vsx", variables), variables)
    print(f"doubles: {len(doubles)}, variables: {len(variables)}")


if __name__ == "__main__":
    main()
