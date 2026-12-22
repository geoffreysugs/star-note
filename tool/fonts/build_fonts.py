"""Build the app's bundled fonts from the official Google Fonts sources.

Reproducible: downloads pinned upstream files, makes static weight instances
of the variable fonts, subsets the Chinese serif to the Big5 common set, and
writes the results plus OFL licences to assets/fonts/.

Usage (from repo root):
    python -m venv tool/.venv
    tool/.venv/Scripts/python -m pip install fonttools brotli
    tool/.venv/Scripts/python tool/fonts/build_fonts.py
"""

from __future__ import annotations

import io
import pathlib
import sqlite3
import urllib.request

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / "fonts" / ".cache"
OUT = ROOT / "assets" / "fonts"
RAW = "https://raw.githubusercontent.com/google/fonts/main/ofl"

SOURCES = {
    "fraunces": "Fraunces%5BSOFT,WONK,opsz,wght%5D.ttf",
    "ibmplexsans": "IBMPlexSans%5Bwdth,wght%5D.ttf",
    "ibmplexmono/regular": "IBMPlexMono-Regular.ttf",
    "ibmplexmono/medium": "IBMPlexMono-Medium.ttf",
    "notoseriftc": "NotoSerifTC%5Bwght%5D.ttf",
}

# (source key, output file, axis location)
INSTANCES = [
    # Fraunces: display optical size, no "wonky" glyphs, gentle softness.
    ("fraunces", "Fraunces-Regular.ttf", {"wght": 400, "opsz": 72, "SOFT": 50, "WONK": 0}),
    ("fraunces", "Fraunces-SemiBold.ttf", {"wght": 600, "opsz": 72, "SOFT": 50, "WONK": 0}),
    ("ibmplexsans", "IBMPlexSans-Regular.ttf", {"wght": 400, "wdth": 100}),
    ("ibmplexsans", "IBMPlexSans-Medium.ttf", {"wght": 500, "wdth": 100}),
    ("ibmplexsans", "IBMPlexSans-SemiBold.ttf", {"wght": 600, "wdth": 100}),
    ("notoseriftc", "NotoSerifTC-Medium.ttf", {"wght": 500}),
    ("notoseriftc", "NotoSerifTC-SemiBold.ttf", {"wght": 600}),
]

LICENSES = {"fraunces": "Fraunces", "ibmplexsans": "IBMPlexSans",
            "ibmplexmono": "IBMPlexMono", "notoseriftc": "NotoSerifTC"}


def fetch(path: str) -> bytes:
    target = CACHE / path.replace("/", "_").replace("%5B", "[").replace("%5D", "]")
    if not target.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(f"{RAW}/{path}", timeout=120) as r:  # noqa: S310
            target.write_bytes(r.read())
    return target.read_bytes()


def big5_common_text() -> str:
    """Big5 level-1 (frequently used) hanzi, 0xA440–0xC67E, plus punctuation."""
    chars: list[str] = []
    for lead in range(0xA4, 0xC7):
        for trail in list(range(0x40, 0x7F)) + list(range(0xA1, 0xFF)):
            if (lead, trail) > (0xC6, 0x7E):
                break
            try:
                chars.append(bytes([lead, trail]).decode("big5"))
            except UnicodeDecodeError:
                pass
    punct = "，。、；：？！「」『』（）《》〈〉—–−…·×±≤≥≈→～　°′″"
    ascii_ = "".join(chr(c) for c in range(0x20, 0x7F))
    # Every character the app itself can show: UI strings, JSON data assets,
    # and all Chinese catalogue names stored in catalog.sqlite (star names such
    # as 昴宿 include characters outside Big5 level-1).
    extra = []
    for path in list((ROOT / "lib" / "l10n").glob("*.arb")) + list((ROOT / "assets" / "data").glob("*.json")):
        extra.append(path.read_text(encoding="utf-8"))
    # Lunar landmark names shown as headings.
    extra.append((ROOT / "lib" / "core" / "astro" / "moon_features.dart").read_text(encoding="utf-8"))
    catalog_db = ROOT / "assets" / "data" / "catalog.sqlite"
    if catalog_db.exists():
        conn = sqlite3.connect(f"file:{catalog_db}?mode=ro", uri=True)
        try:
            for table in ("dso", "star"):
                for col in ("zh", "zh_alt"):
                    for (val,) in conn.execute(f"SELECT {col} FROM {table} WHERE {col} IS NOT NULL"):
                        extra.append(str(val))
        finally:
            conn.close()
    return "".join(chars) + punct + ascii_ + "".join(extra)


def subset_font(font: TTFont, text: str) -> TTFont:
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    sub = subset.Subsetter(options=opts)
    sub.populate(text=text)
    sub.subset(font)
    return font


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    cjk_text = big5_common_text()

    for key, out_name, loc in INSTANCES:
        font = TTFont(io.BytesIO(fetch(f"{key}/{SOURCES[key]}")))
        static = instancer.instantiateVariableFont(font, loc, updateFontNames=False)
        if key == "notoseriftc":
            static = subset_font(static, cjk_text)
        static.save(OUT / out_name)
        print(f"{out_name:32s} {(OUT / out_name).stat().st_size / 1024:8.0f} KB")

    for key, out_name in (("ibmplexmono/regular", "IBMPlexMono-Regular.ttf"),
                          ("ibmplexmono/medium", "IBMPlexMono-Medium.ttf")):
        (OUT / out_name).write_bytes(fetch(f"ibmplexmono/{SOURCES[key]}"))
        print(f"{out_name:32s} {(OUT / out_name).stat().st_size / 1024:8.0f} KB")

    for folder, name in LICENSES.items():
        (OUT / f"OFL-{name}.txt").write_bytes(fetch(f"{folder}/OFL.txt"))


if __name__ == "__main__":
    main()
