"""Generate reference values for the astronomy engine tests.

Independent implementation: Skyfield with the JPL DE421 ephemeris. Output:
test/fixtures/astro_reference.json, consumed by test/core/astro/reference_test.dart.

Usage (from repo root):
    tool/.venv/Scripts/python -m pip install skyfield
    tool/.venv/Scripts/python tool/astro_reference/generate.py
"""

from __future__ import annotations

import json
import math
import pathlib
from datetime import datetime, timedelta, timezone

from skyfield import almanac
from skyfield.api import Loader, Star, wgs84

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache"
OUT = ROOT / "test" / "fixtures" / "astro_reference.json"

load = Loader(str(CACHE))
ts = load.timescale()
eph = load("de421.bsp")
earth = eph["earth"]

SITES = [
    # name, lat, lon (east +), elevation m
    ("taipei", 25.0330, 121.5654, 10),
    ("hehuan_mountain", 24.1373, 121.2717, 3150),
    ("sydney", -33.8688, 151.2093, 30),
    ("new_york", 40.7128, -74.0060, 10),
    ("quito", -0.1807, -78.4678, 2850),
    ("tromso", 69.6492, 18.9553, 10),
    ("longyearbyen", 78.2232, 15.6267, 10),
]

DATES = [(2026, 3, 20), (2026, 6, 21), (2026, 9, 23), (2026, 12, 21), (2027, 4, 15)]

BODIES = {
    "sun": "sun",
    "moon": "moon",
    "mercury": "mercury",
    "venus": "venus",
    "mars": "mars barycenter",
    "jupiter": "jupiter barycenter",
    "saturn": "saturn barycenter",
}

# J2000 catalogue positions (hours, degrees).
STARS = [
    ("polaris", 2.530301, 89.264109),
    ("vega", 18.615649, 38.783689),
    ("sirius", 6.752481, -16.716116),
    ("betelgeuse", 5.919529, 7.407064),
    ("acrux", 12.443304, -63.099093),
    ("m42", 5.588139, -5.391111),
]


def iso(t) -> str:
    return t.utc_datetime().replace(microsecond=0).isoformat().replace("+00:00", "Z")


def iso_dt(d: datetime) -> str:
    return d.replace(microsecond=0).isoformat().replace("+00:00", "Z")


def altaz(site, t, target):
    alt, az, _ = site.at(t).observe(target).apparent().altaz()
    return {"az": round(az.degrees, 6), "alt": round(alt.degrees, 6)}


def night(site_topos, start: datetime) -> dict:
    t0 = ts.from_datetime(start)
    t1 = ts.from_datetime(start + timedelta(days=1))
    result: dict[str, str | None] = {
        k: None
        for k in ("sunset", "civil_dusk", "nautical_dusk", "astronomical_dusk",
                  "astronomical_dawn", "nautical_dawn", "civil_dawn", "sunrise")
    }
    # dark_twilight_day: 0 dark, 1 astronomical, 2 nautical, 3 civil, 4 day.
    f = almanac.dark_twilight_day(eph, site_topos)
    times, states = almanac.find_discrete(t0, t1, f)
    prev = int(f(t0))
    names_down = {(4, 3): "sunset", (3, 2): "civil_dusk", (2, 1): "nautical_dusk",
                  (1, 0): "astronomical_dusk"}
    names_up = {(0, 1): "astronomical_dawn", (1, 2): "nautical_dawn",
                (2, 3): "civil_dawn", (3, 4): "sunrise"}
    for t, s in zip(times, states):
        s = int(s)
        key = names_down.get((prev, s)) or names_up.get((prev, s))
        if key and result[key] is None:
            result[key] = iso(t)
        prev = s
    return result


def main() -> None:
    cases = []
    nights = []
    for name, lat, lon, elev in SITES:
        topos = wgs84.latlon(lat, lon, elevation_m=elev)
        site = earth + topos
        for (y, m, d) in DATES:
            # Approximate local noon in UTC from longitude.
            start = datetime(y, m, d, 12, tzinfo=timezone.utc) - timedelta(hours=lon / 15)
            start = start.replace(minute=0, second=0, microsecond=0)
            nights.append({"site": name, "lat": lat, "lon": lon, "elev": elev,
                           "start": iso_dt(start), **night(topos, start)})
            for offset_h in (9, 13):
                when = start + timedelta(hours=offset_h)
                t = ts.from_datetime(when)
                bodies = {k: altaz(site, t, eph[v]) for k, v in BODIES.items()}
                stars = [{"name": s, "ra": ra, "dec": dec,
                          **altaz(site, t, Star(ra_hours=ra, dec_degrees=dec))}
                         for s, ra, dec in STARS]
                cases.append({"site": name, "lat": lat, "lon": lon, "elev": elev,
                              "time": iso_dt(when), "bodies": bodies, "stars": stars,
                              "moon_phase": round(almanac.moon_phase(eph, t).degrees, 6)})

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({
        "generator": "skyfield + DE421 (tool/astro_reference/generate.py)",
        "notes": "Positions are apparent and unrefracted. Nights use the Sun's "
                 "centre at -18/-12/-6 deg and -0.8333 deg for rise/set.",
        "cases": cases,
        "nights": nights,
    }, indent=1), encoding="utf-8")
    print(f"{len(cases)} position cases, {len(nights)} nights -> {OUT}")


if __name__ == "__main__":
    main()
