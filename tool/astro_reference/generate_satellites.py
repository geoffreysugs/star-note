"""Generate independent SGP4 (Vallado WGS72) and Skyfield reference values
for T5.3 artificial satellite pass prediction.

Output: test/fixtures/satellites_reference.json, consumed by
test/core/events/satellites/sgp4_reference_test.dart.

Usage (from repo root):
    tool/.venv/Scripts/python tool/astro_reference/generate_satellites.py
"""

from __future__ import annotations

import json
import pathlib
from datetime import datetime, timedelta, timezone

from sgp4.api import WGS72, Satrec
from skyfield.api import EarthSatellite, Loader, wgs84

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache"
OUT = ROOT / "test" / "fixtures" / "satellites_reference.json"

load = Loader(str(CACHE))
ts = load.timescale()
eph = load("de421.bsp")

# Well-known valid TLEs covering circular LEO, polar sun-sync, medium LEO,
# eccentric LEO (Vallado #00005), and low-perigee simple-drag LEO.
TLES = [
    {
        "key": "iss",
        "name": "ISS (ZARYA)",
        "line1": "1 25544U 98067A   26165.50000000  .00016717  00000+0  29980-3 0  9998",
        "line2": "2 25544  51.6416 247.4627 0006703 130.5360 325.0288 15.50120000456789",
    },
    {
        "key": "css",
        "name": "CSS (TIANHE)",
        "line1": "1 48274U 21035A   26165.50000000  .00021500  00000+0  24800-3 0  9995",
        "line2": "2 48274  41.4730 112.3450 0005120  85.1200 274.9800 15.61200000291234",
    },
    {
        "key": "hst",
        "name": "HST",
        "line1": "1 20580U 90037B   26165.50000000  .00001820  00000+0  85200-4 0  9993",
        "line2": "2 20580  28.4690  45.1200 0002850 210.4500 149.6100 15.13450000789012",
    },
    {
        "key": "noaa19",
        "name": "NOAA 19",
        "line1": "1 33591U 09005A   26165.50000000  .00000120  00000+0  91000-4 0  9995",
        "line2": "2 33591  99.0510 198.7600 0014200 120.3000 239.9500 14.12850000891234",
    },
    {
        "key": "ajisai",
        "name": "AJISAI (EGS)",
        "line1": "1 16908U 86061A   26165.50000000 -.00000050  00000+0  10000-4 0  9992",
        "line2": "2 16908  50.0110 310.2200 0011500 265.4000  94.5500 12.44480000678901",
    },
    {
        "key": "vanguard1",
        "name": "VANGUARD 1",
        "line1": "1 00005U 58002B   00179.78495062  .00000023  00000-0  28098-4 0  4753",
        "line2": "2 00005  34.2682 348.7242 1859667 331.7664  19.3264 10.82419157413667",
    },
    {
        "key": "low_perigee",
        "name": "LOW PERIGEE TEST",
        "line1": "1 99991U 26001A   26165.50000000  .00120000  00000+0  55000-3 0  9996",
        "line2": "2 99991  51.6000 180.0000 0020000  90.0000 270.0000 16.25000000001000",
    },
]

SITES = {
    "taipei": (25.0330, 121.5654, 10.0),
    "sydney": (-33.8688, 151.2093, 30.0),
    "tromso": (69.6492, 18.9553, 10.0),
}


def fix_checksum(line: str) -> str:
    body = line[:68]
    s = 0
    for ch in body:
        if "0" <= ch <= "9":
            s += int(ch)
        elif ch == "-":
            s += 1
    return f"{body}{s % 10}"


def iso(dt: datetime) -> str:
    return dt.replace(microsecond=0).isoformat().replace("+00:00", "Z")


def main() -> None:
    tles_fixed = []
    for entry in TLES:
        tles_fixed.append(
            {
                "key": entry["key"],
                "name": entry["name"],
                "line1": fix_checksum(entry["line1"]),
                "line2": fix_checksum(entry["line2"]),
            }
        )

    # 1. Pure SGP4 WGS72 TEME state vectors
    tsince_list = [0.0, 30.0, 120.0, 360.0, 1440.0, 4320.0]
    sgp4_cases = []
    for entry in tles_fixed:
        sat = Satrec.twoline2rv(entry["line1"], entry["line2"], WGS72)
        states = []
        for tsince in tsince_list:
            e, r, v = sat.sgp4_tsince(tsince)
            states.append(
                {
                    "tsince_min": tsince,
                    "error": e,
                    "r_km": [round(x, 8) for x in r],
                    "v_km_s": [round(x, 10) for x in v],
                }
            )
        sgp4_cases.append(
            {
                "key": entry["key"],
                "name": entry["name"],
                "line1": entry["line1"],
                "line2": entry["line2"],
                "jdsatepoch": sat.jdsatepoch,
                "jdsatepochF": sat.jdsatepochF,
                "states": states,
            }
        )

    # 2. Skyfield topocentric az/alt/range/sunlit samples
    topo_cases = []
    sample_times = [
        datetime(2026, 6, 14, 12, 0, 0, tzinfo=timezone.utc),
        datetime(2026, 6, 14, 12, 35, 0, tzinfo=timezone.utc),
        datetime(2026, 6, 15, 11, 20, 0, tzinfo=timezone.utc),
        datetime(2026, 6, 16, 19, 10, 0, tzinfo=timezone.utc),
    ]
    for entry in tles_fixed[:3]:
        esat = EarthSatellite(entry["line1"], entry["line2"], entry["name"], ts)
        for site_key, (lat, lon, elev) in SITES.items():
            obs = wgs84.latlon(lat, lon, elevation_m=elev)
            for dt in sample_times:
                t = ts.from_datetime(dt)
                diff = (esat - obs).at(t)
                alt, az, dist = diff.altaz()
                sunlit = bool(esat.at(t).is_sunlit(eph))
                topo_cases.append(
                    {
                        "key": entry["key"],
                        "site": site_key,
                        "time_utc": iso(dt),
                        "az_deg": round(az.degrees, 5),
                        "alt_deg": round(alt.degrees, 5),
                        "range_km": round(dist.km, 4),
                        "sunlit": sunlit,
                    }
                )

    # 3. Skyfield find_events passes (min altitude 10 deg, 3 days from epoch)
    pass_cases = []
    start_dt = datetime(2026, 6, 14, 12, 0, 0, tzinfo=timezone.utc)
    end_dt = start_dt + timedelta(days=3)
    t0 = ts.from_datetime(start_dt)
    t1 = ts.from_datetime(end_dt)

    for entry in tles_fixed[:2]:  # ISS and CSS
        esat = EarthSatellite(entry["line1"], entry["line2"], entry["name"], ts)
        for site_key in ("taipei", "sydney"):
            lat, lon, elev = SITES[site_key]
            obs = wgs84.latlon(lat, lon, elevation_m=elev)
            times, events = esat.find_events(obs, t0, t1, altitude_degrees=10.0)
            passes = []
            cur = {}
            for ti, ev in zip(times, events):
                dt = ti.utc_datetime().replace(microsecond=0)
                if ev == 0:
                    cur = {"rise_utc": iso(dt)}
                elif ev == 1 and "rise_utc" in cur:
                    alt, az, dist = (esat - obs).at(ti).altaz()
                    cur["max_utc"] = iso(dt)
                    cur["max_alt_deg"] = round(alt.degrees, 4)
                    cur["max_az_deg"] = round(az.degrees, 4)
                    cur["max_range_km"] = round(dist.km, 3)
                elif ev == 2 and "max_utc" in cur:
                    cur["set_utc"] = iso(dt)
                    passes.append(cur)
                    cur = {}
            pass_cases.append(
                {
                    "key": entry["key"],
                    "site": site_key,
                    "from_utc": iso(start_dt),
                    "days": 3,
                    "min_alt_deg": 10.0,
                    "passes": passes,
                }
            )

    payload = {
        "generated_by": "tool/astro_reference/generate_satellites.py",
        "sites": {
            k: {"lat_deg": v[0], "lon_deg": v[1], "elev_m": v[2]}
            for k, v in SITES.items()
        },
        "sgp4_cases": sgp4_cases,
        "topo_cases": topo_cases,
        "pass_cases": pass_cases,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    print(
        f"wrote {OUT} ({len(sgp4_cases)} sgp4, {len(topo_cases)} topo, "
        f"{sum(len(p['passes']) for p in pass_cases)} passes)"
    )


if __name__ == "__main__":
    main()
