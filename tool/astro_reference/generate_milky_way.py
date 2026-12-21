"""Compute Skyfield (DE421) reference values for Milky Way core rise/transit/set.

Prints Galactic Centre (Sgr A*, J2000 RA 17.761122 h, Dec -29.007806 deg)
rise, transit, and set UTC times, azimuths, and transit altitude with standard
atmospheric refraction (0 deg apparent horizon) for Taipei and Sydney on
2026-07-14, plus July 2026 Moon illumination values for unit test selection.

Usage (from repo root):
    tool/.venv/Scripts/python tool/astro_reference/generate_milky_way.py
"""

from __future__ import annotations

import pathlib
from datetime import datetime, timedelta, timezone

from skyfield import almanac
from skyfield.api import Loader, Star, wgs84

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache"

load = Loader(str(CACHE))
ts = load.timescale()
eph = load("de421.bsp")
earth = eph["earth"]

CORE = Star(ra_hours=17.761122, dec_degrees=-29.007806)

CASES = [
    # name, lat, lon, elev_m, local_noon_utc
    ("taipei", 25.033, 121.565, 20, datetime(2026, 7, 14, 4, 0, tzinfo=timezone.utc)),
    ("sydney", -33.8688, 151.2093, 10, datetime(2026, 7, 14, 2, 0, tzinfo=timezone.utc)),
]


def solve_case(name: str, lat: float, lon: float, elev_m: float, start_utc: datetime) -> None:
    topos = wgs84.latlon(lat, lon, elevation_m=elev_m)
    observer = earth + topos
    # Scan every 1 minute for 24 hours, then refine crossings to 1 second.
    minutes = 24 * 60
    times_dt = [start_utc + timedelta(minutes=m) for m in range(minutes + 1)]
    t_arr = ts.from_datetimes(times_dt)
    alt, az, _ = observer.at(t_arr).observe(CORE).apparent().altaz("standard")
    alts = alt.degrees
    azs = az.degrees

    rise_idx = next(i for i in range(minutes) if alts[i] < 0.0 <= alts[i + 1])
    set_idx = next(i for i in range(minutes) if alts[i] >= 0.0 > alts[i + 1])
    peak_idx = int(alts.argmax())

    def refine_crossing(idx: int) -> tuple[datetime, float]:
        t0 = times_dt[idx]
        t1 = times_dt[idx + 1]
        a0 = alts[idx]
        for _ in range(20):
            mid = t0 + (t1 - t0) / 2
            tm = ts.from_datetime(mid)
            am, _, _ = observer.at(tm).observe(CORE).apparent().altaz("standard")
            if (a0 < 0.0 and am.degrees < 0.0) or (a0 >= 0.0 and am.degrees >= 0.0):
                t0 = mid
                a0 = am.degrees
            else:
                t1 = mid
        t_mid = t0 + (t1 - t0) / 2
        _, az_m, _ = observer.at(ts.from_datetime(t_mid)).observe(CORE).apparent().altaz("standard")
        return t_mid, float(az_m.degrees)

    rise_t, rise_az = refine_crossing(rise_idx)
    set_t, set_az = refine_crossing(set_idx)

    # Refine transit around peak_idx +/- 2 minutes at 1-second steps.
    p_start = times_dt[max(0, peak_idx - 2)]
    p_dts = [p_start + timedelta(seconds=s) for s in range(241)]
    p_alt, p_az, _ = observer.at(ts.from_datetimes(p_dts)).observe(CORE).apparent().altaz("standard")
    p_best = int(p_alt.degrees.argmax())
    transit_t = p_dts[p_best]
    transit_alt = float(p_alt.degrees[p_best])
    transit_az = float(p_az.degrees[p_best])

    print(f"=== {name} ===")
    print(f"  rise:    {rise_t.replace(microsecond=0).isoformat()}  az={rise_az:.3f} deg")
    print(f"  transit: {transit_t.replace(microsecond=0).isoformat()}  alt={transit_alt:.3f} deg  az={transit_az:.3f} deg")
    print(f"  set:     {set_t.replace(microsecond=0).isoformat()}  az={set_az:.3f} deg")


def print_july_moon() -> None:
    print("=== July 2026 Moon illumination at Taipei midnight (16:00 UTC) ===")
    for day in range(13, 32):
        dt = datetime(2026, 7, day, 16, 0, tzinfo=timezone.utc)
        t = ts.from_datetime(dt)
        illum = almanac.fraction_illuminated(eph, "moon", t)
        print(f"  2026-07-{day:02d}: illum={illum:.3f}")


def main() -> None:
    for case in CASES:
        solve_case(*case)
    print_july_moon()


if __name__ == "__main__":
    main()
