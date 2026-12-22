"""Build the deep-sky and bright-star catalog JSON from OpenNGC and HYG.

Sources (both CC BY-SA 4.0, attribution in assets/data/ATTRIBUTION.md):
  - OpenNGC, tag OPENNGC_TAG (NGC.csv + addendum.csv), https://github.com/mattiaverga/OpenNGC
  - HYG Database v4.1, commit HYG_COMMIT, https://github.com/astronexus/HYG-Database

Inputs kept in the repo:
  - tool/catalog/names_zh.csv  hand-maintained Chinese names (draft until proofread)

Outputs (deterministic, no timestamps, one record per line for readable diffs):
  - assets/data/dso.json       Messier / Caldwell / NGC / IC (+ named addendum objects)
  - assets/data/stars.json     stars brighter than STAR_MAG_LIMIT, with spectral type
  - docs/data/NAMES_ZH_REVIEW.md   checklist of Chinese names awaiting human review

Usage (from repo root, standard library only):
    python tool/catalog/build_catalog.py
Downloads are cached in tool/.cache/catalog/ and checked against SHA256.
"""

from __future__ import annotations

import csv
import hashlib
import json
import pathlib
import re
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache" / "catalog"
SPECTRAL_FIXES = ROOT / "tool" / "catalog" / "spectral_fixes.csv"
NAMES_ZH = ROOT / "tool" / "catalog" / "names_zh.csv"
OUT_DSO = ROOT / "assets" / "data" / "dso.json"
OUT_STARS = ROOT / "assets" / "data" / "stars.json"
OUT_REVIEW = ROOT / "docs" / "data" / "NAMES_ZH_REVIEW.md"

OPENNGC_TAG = "v20260501"
HYG_COMMIT = "c7f7f883fe678cc7680169a50ccd7dcc49b060ce"
HYG_VERSION = "4.1"
STAR_MAG_LIMIT = 6.5

SOURCES = {
    "NGC.csv": f"https://raw.githubusercontent.com/mattiaverga/OpenNGC/{OPENNGC_TAG}/database_files/NGC.csv",
    "addendum.csv": f"https://raw.githubusercontent.com/mattiaverga/OpenNGC/{OPENNGC_TAG}/database_files/addendum.csv",
    "hygdata_v41.csv": f"https://raw.githubusercontent.com/astronexus/HYG-Database/{HYG_COMMIT}/hyg/CURRENT/hygdata_v41.csv",
}
# A mismatch means the pinned source changed under us; the output must not be
# silently regenerated from different data.
SHA256: dict[str, str | None] = {
    "NGC.csv": "840fe0c9ee1332e551b2e722a0e92726cd7b157914a3d2177602832aadd3aa9e",
    "addendum.csv": "1d8f0914e643ada325a5a94d88d8fefad6a4937a2f77cc34f21483af22b11983",
    "hygdata_v41.csv": "d9f69fd86bbf90a4e4d52b4c5c53eacfa6dfc0bfdef85bfd94f095e0bebe4ebd",
}

# OpenNGC object types that are not observing targets on their own:
# single/double stars catalogued by mistake, duplicates, non-existent, novae, other.
SKIP_TYPES = {"*", "**", "Dup", "NonEx", "Nova", "Other"}


def fetch(name: str) -> pathlib.Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / name
    if not path.exists():
        print(f"downloading {SOURCES[name]}")
        tmp = path.with_suffix(".part")
        with urllib.request.urlopen(SOURCES[name], timeout=120) as resp:
            tmp.write_bytes(resp.read())
        tmp.replace(path)
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    expected = SHA256[name]
    if expected is not None and digest != expected:
        sys.exit(f"{name}: sha256 {digest} != pinned {expected}")
    return path


def sha256_of(path: pathlib.Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def num(text: str) -> float | None:
    text = text.strip()
    return float(text) if text else None


def hms_to_deg(text: str) -> float:
    h, m, s = text.split(":")
    return (int(h) + int(m) / 60 + float(s) / 3600) * 15


def dms_to_deg(text: str) -> float:
    sign = -1 if text.startswith("-") else 1
    d, m, s = text.lstrip("+-").split(":")
    return sign * (int(d) + int(m) / 60 + float(s) / 3600)


def designation(name: str) -> str:
    """OpenNGC 'NGC0224' / 'NGC5194A' / 'Mel022' / 'ESO056-115' -> 'NGC 224' / 'NGC 5194A' / 'Mel 22' / 'ESO 56-115'."""
    m = re.fullmatch(r"([A-Za-z]+)0*(\d+)(.*)", name)
    if m:
        return f"{m[1]} {m[2]}{m[3]}"
    return name


def caldwell_numbers(row: dict[str, str]) -> list[int]:
    found = re.findall(r"(?:^|,)\s*C (\d{3})(?:,|$)", row["Identifiers"])
    m = re.fullmatch(r"C(\d{3})", row["Name"])
    if m:
        found.append(m[1])
    return sorted({int(x) for x in found})


def load_names_zh() -> dict[str, dict[str, object]]:
    names: dict[str, dict[str, object]] = {}
    with NAMES_ZH.open(encoding="utf-8", newline="") as f:
        lines = [ln for ln in f if not ln.startswith("#")]
    for row in csv.DictReader(lines):
        key = row["key"].strip()
        if key in names:
            sys.exit(f"names_zh.csv: duplicate key {key}")
        if row["status"] not in ("draft", "verified"):
            sys.exit(f"names_zh.csv: bad status for {key}: {row['status']}")
        names[key] = {
            "zh": row["zh"].strip(),
            "zhAlt": [a for a in row["zh_alt"].split("|") if a.strip()],
            "status": row["status"],
            "note": row["note"].strip(),
        }
    return names


def read_openngc(path: pathlib.Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f, delimiter=";"))


def build_dso(names_zh: dict[str, dict[str, object]]) -> tuple[list[dict], dict]:
    ngc_path, add_path = fetch("NGC.csv"), fetch("addendum.csv")
    main_rows = read_openngc(ngc_path)
    add_rows = read_openngc(add_path)
    by_name = {r["Name"]: r for r in main_rows + add_rows}

    messier: dict[str, int] = {}
    caldwell: dict[str, list[int]] = {}

    def assign(target: str, row: dict[str, str]) -> None:
        if row["M"]:
            m = int(row["M"])
            prev = messier.get(target)
            if prev is not None and prev != m:
                sys.exit(f"{target}: conflicting Messier numbers {prev} / {m}")
            messier[target] = m
        cs = caldwell_numbers(row)
        if cs:
            caldwell[target] = sorted(set(caldwell.get(target, [])) | set(cs))

    # OpenNGC follows NED and treats M102 as a re-observation of M101. Observing
    # lists (Messier marathon, most planetarium software) use NGC 5866 instead,
    # which keeps M102 as a real target.
    messier["NGC5866"] = 102

    for row in main_rows + add_rows:
        target = row["Name"]
        if target == "M102":
            continue
        if row["Type"] == "Dup":
            # Duplicates point at the real entry via the NGC / IC column.
            ref = ("NGC" + row["NGC"]) if row["NGC"] else ("IC" + row["IC"]) if row["IC"] else None
            if ref is None or ref not in by_name:
                if row["M"] or caldwell_numbers(row):
                    sys.exit(f"{target}: Dup with M/C id but no resolvable target")
                continue
            target = ref
        assign(target, row)

    addendum_ids = {id(r) for r in add_rows}
    objects = []
    for row in main_rows + add_rows:
        name = row["Name"]
        m = messier.get(name)
        cs = caldwell.get(name, [])
        from_addendum = id(row) in addendum_ids
        if row["Type"] in SKIP_TYPES and m is None and not cs:
            continue
        if from_addendum and m is None and not cs and not row["Common names"]:
            continue  # addendum is mostly obscure PGC/ESO galaxies; keep named ones only
        if not row["RA"] or not row["Dec"]:
            if m is not None or cs:
                sys.exit(f"{name}: Messier/Caldwell object without coordinates")
            continue
        rec: dict[str, object] = {"id": name, "des": designation(name)}
        if m is not None:
            rec["m"] = m
        if len(cs) > 1:
            sys.exit(f"{name}: several Caldwell numbers {cs}")
        if cs:
            rec["c"] = cs[0]
        rec["type"] = row["Type"]
        rec["ra"] = round(hms_to_deg(row["RA"]), 5)
        rec["dec"] = round(dms_to_deg(row["Dec"]), 5)
        rec["con"] = row["Const"]
        for key, col in (("maj", "MajAx"), ("min", "MinAx"), ("pa", "PosAng"), ("vmag", "V-Mag"),
                         ("bmag", "B-Mag"), ("sb", "SurfBr")):
            v = num(row[col])
            if v is not None:
                rec[key] = v
        if row["Hubble"]:
            rec["hubble"] = row["Hubble"]
        if row["Common names"]:
            rec["names"] = [n.strip() for n in row["Common names"].split(",") if n.strip()]
        objects.append(rec)

    # Chinese names: dso:M42 / dso:C14 / dso:<OpenNGC name>
    index: dict[str, dict] = {}
    for rec in objects:
        index[f"dso:{rec['id']}"] = rec
        if "m" in rec:
            index[f"dso:M{rec['m']}"] = rec
        if "c" in rec:
            index[f"dso:C{rec['c']}"] = rec
    for key, entry in names_zh.items():
        if not key.startswith("dso:"):
            continue
        if key not in index:
            sys.exit(f"names_zh.csv: {key} does not match any object")
        rec = index[key]
        if "zh" in rec:
            sys.exit(f"names_zh.csv: {key} names an object that already has a Chinese name")
        rec["zh"] = entry["zh"]
        if entry["zhAlt"]:
            rec["zhAlt"] = entry["zhAlt"]
        if entry["status"] != "verified":
            rec["zhDraft"] = True

    m_nums = sorted(v for v in messier.values())
    c_nums = sorted(c for cs in caldwell.values() for c in cs)
    if m_nums != list(range(1, 111)):
        missing = sorted(set(range(1, 111)) - set(m_nums))
        sys.exit(f"Messier coverage incomplete or duplicated; missing {missing}")
    if c_nums != list(range(1, 110)):
        missing = sorted(set(range(1, 110)) - set(c_nums))
        sys.exit(f"Caldwell coverage incomplete or duplicated; missing {missing}")

    objects.sort(key=sort_key)
    meta = {
        "source": "OpenNGC",
        "version": OPENNGC_TAG,
        "url": "https://github.com/mattiaverga/OpenNGC",
        "license": "CC BY-SA 4.0",
        "sha256": {"NGC.csv": sha256_of(ngc_path), "addendum.csv": sha256_of(add_path)},
        "epoch": "J2000",
        "units": {"ra": "deg", "dec": "deg", "maj": "arcmin", "min": "arcmin", "pa": "deg",
                  "sb": "mag/arcsec^2 (B band, as given by OpenNGC)"},
        "count": len(objects),
    }
    return objects, meta


def sort_key(rec: dict) -> tuple:
    m = re.fullmatch(r"(NGC|IC)(\d+)(.*)", rec["id"])
    if m:
        return (0 if m[1] == "NGC" else 1, int(m[2]), m[3])
    return (2, 0, rec["id"])


def load_spectral_fixes() -> dict[int, tuple[str, str]]:
    """HYG id -> (HYG spectral type, corrected spectral type)."""
    with SPECTRAL_FIXES.open(encoding="utf-8", newline="") as f:
        rows = csv.DictReader(line for line in f if not line.startswith("#"))
        return {int(r["id"]): (r["hyg_sp"], r["sp"]) for r in rows}


def build_stars(names_zh: dict[str, dict[str, object]]) -> tuple[list[dict], dict]:
    path = fetch("hygdata_v41.csv")
    fixes = load_spectral_fixes()
    stars = []
    with path.open(encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            if row["id"] == "0":
                continue  # the Sun
            mag = float(row["mag"])
            if mag > STAR_MAG_LIMIT:
                continue
            rec: dict[str, object] = {"id": int(row["id"])}
            for key, col in (("hip", "hip"), ("hr", "hr"), ("hd", "hd")):
                if row[col]:
                    rec[key] = int(row[col])
            if row["proper"]:
                rec["name"] = row["proper"]
            if row["bayer"]:
                rec["bayer"] = row["bayer"]
            if row["flam"]:
                rec["flam"] = int(row["flam"])
            if row["con"]:
                rec["con"] = row["con"]
            rec["ra"] = round(float(row["ra"]) * 15, 5)
            rec["dec"] = round(float(row["dec"]), 5)
            rec["mag"] = mag
            if row["spect"]:
                rec["sp"] = row["spect"]
            if rec["id"] in fixes:
                old, new = fixes.pop(rec["id"])
                if row["spect"] != old:
                    sys.exit(f"spectral_fixes.csv: HYG {rec['id']} is {row['spect']!r}, not {old!r}")
                rec["sp"] = new
            if row["ci"]:
                rec["bv"] = float(row["ci"])
            if row["pmra"] and row["pmdec"]:
                rec["pmra"] = float(row["pmra"])
                rec["pmdec"] = float(row["pmdec"])
            if row["var"]:
                rec["var"] = row["var"]
            stars.append(rec)
    if fixes:
        sys.exit(f"spectral_fixes.csv: unknown stars {sorted(fixes)}")
    stars.sort(key=lambda r: (r["mag"], r["id"]))

    # Components of a double star can share one proper name (e.g. "p Eridani");
    # a Chinese name must then not be attached by name alone.
    by_name: dict[str, dict] = {}
    ambiguous: set[str] = set()
    for rec in stars:
        if "name" in rec:
            if rec["name"] in by_name:
                ambiguous.add(rec["name"])
            by_name[rec["name"]] = rec
    for key, entry in names_zh.items():
        if not key.startswith("star:"):
            continue
        name = key[len("star:"):]
        if name not in by_name:
            sys.exit(f"names_zh.csv: star {name!r} not found among stars <= {STAR_MAG_LIMIT} mag")
        if name in ambiguous:
            sys.exit(f"names_zh.csv: star name {name!r} is shared by several HYG entries")
        rec = by_name[name]
        rec["zh"] = entry["zh"]
        if entry["zhAlt"]:
            rec["zhAlt"] = entry["zhAlt"]
        if entry["status"] != "verified":
            rec["zhDraft"] = True

    meta = {
        "source": "HYG Database",
        "version": HYG_VERSION,
        "commit": HYG_COMMIT,
        "url": "https://github.com/astronexus/HYG-Database",
        "license": "CC BY-SA 4.0",
        "sha256": {"hygdata_v41.csv": sha256_of(path)},
        "epoch": "J2000",
        "magLimit": STAR_MAG_LIMIT,
        "units": {"ra": "deg", "dec": "deg", "pmra": "mas/yr", "pmdec": "mas/yr", "bv": "B-V mag"},
        "count": len(stars),
    }
    return stars, meta


def write_json(path: pathlib.Path, meta: dict, records: list[dict]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    dump = lambda o: json.dumps(o, ensure_ascii=False, separators=(",", ":"))  # noqa: E731
    lines = ["{", f'"meta":{dump(meta)},', '"objects":[']
    lines += [dump(r) + ("," if i < len(records) - 1 else "") for i, r in enumerate(records)]
    lines += ["]", "}"]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def write_review(names_zh: dict[str, dict[str, object]], dso: list[dict], stars: list[dict]) -> None:
    lookup: dict[str, str] = {}
    for rec in dso:
        label = rec["des"]
        if "m" in rec:
            label = f"M {rec['m']} ({label})"
        elif "c" in rec:
            label = f"C {rec['c']} ({label})"
        en = ", ".join(rec.get("names", []))
        for key in (f"dso:{rec['id']}", f"dso:M{rec.get('m')}", f"dso:C{rec.get('c')}"):
            lookup[key] = f"{label} | {en}"
    for rec in stars:
        if "name" in rec:
            des = " ".join(x for x in (rec.get("bayer"), rec.get("con")) if x)
            lookup[f"star:{rec['name']}"] = f"{rec['name']} | {des} · HIP {rec.get('hip', '-')}"

    pending = [(k, v) for k, v in names_zh.items() if v["status"] != "verified"]
    out = [
        "# 中文名稱人工校對清單",
        "",
        "由 `tool/catalog/build_catalog.py` 自動產生，請勿手改；校對結果改在 `tool/catalog/names_zh.csv`",
        "（把 status 改為 `verified`，note 註明依據，例如教育部《天文學名詞》、臺北市立天文館星名對照），再重新執行腳本。",
        "",
        f"待校對：{len(pending)} / {len(names_zh)}",
        "",
        "| key | 天體 | 英文名 / 星名 | 中文名 | 其他名稱 | 備註 |",
        "|---|---|---|---|---|---|",
    ]
    for key, v in pending:
        out.append(f"| `{key}` | {lookup[key]} | {v['zh']} | {'、'.join(v['zhAlt'])} | {v['note']} |")
    OUT_REVIEW.parent.mkdir(parents=True, exist_ok=True)
    OUT_REVIEW.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")


def main() -> None:
    names_zh = load_names_zh()
    dso, dso_meta = build_dso(names_zh)
    stars, star_meta = build_stars(names_zh)
    write_json(OUT_DSO, dso_meta, dso)
    write_json(OUT_STARS, star_meta, stars)
    write_review(names_zh, dso, stars)
    types: dict[str, int] = {}
    for rec in dso:
        types[rec["type"]] = types.get(rec["type"], 0) + 1
    print(f"dso: {len(dso)} objects; types {dict(sorted(types.items(), key=lambda kv: -kv[1]))}")
    print(f"stars: {len(stars)} (mag <= {STAR_MAG_LIMIT}), "
          f"with spectral type {sum('sp' in s for s in stars)}")
    print(f"zh names: {len(names_zh)}")


if __name__ == "__main__":
    main()
