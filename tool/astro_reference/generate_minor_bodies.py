"""Generate independent Skyfield + JPL DE421 reference ephemerides for T5.4
comets and asteroids (elliptical, parabolic, near-parabolic, and hyperbolic).

Output: test/fixtures/minor_bodies_reference.json, consumed by
test/core/events/minor_bodies/minor_bodies_reference_test.dart.

Usage (from repo root):
    tool/.venv/Scripts/python tool/astro_reference/generate_minor_bodies.py
"""

from __future__ import annotations

import json
import math
import pathlib
from datetime import datetime, timezone

import numpy as np
from skyfield.api import Loader, wgs84
from skyfield.constants import GM_SUN_Pitjeva_2005_km3_s2 as GM_SUN
from skyfield.data.spice import inertial_frames
from skyfield.keplerlib import _KeplerOrbit

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache"
OUT = ROOT / "test" / "fixtures" / "minor_bodies_reference.json"

load = Loader(str(CACHE))
ts = load.timescale()
eph = load("de421.bsp")
sun = eph["sun"]
earth = eph["earth"]

# Standard MPC Soft00Cmt.txt / CometEls.txt lines covering elliptical,
# near-parabolic, parabolic, and hyperbolic orbits.
COMET_LINES = [
    # 12P/Pons-Brooks (elliptical, e ~ 0.9545)
    "0012P         2024 04 21.1380  0.780791  0.954516  198.9866  255.8548   74.1912  20240417   5.0  4.0  12P/Pons-Brooks",
    # C/2023 A3 (Tsuchinshan-ATLAS) (hyperbolic, e > 1)
    "    CJ23A030  2024 09 27.7418  0.391426  1.000105  308.4926   21.5590  139.1157  20241017   4.5  4.0  C/2023 A3 (Tsuchinshan-ATLAS)",
    # Synthetic pure parabolic comet (e == 1.0)
    "    CK26A010  2026 07 15.5000  0.850000  1.000000  120.0000   45.0000   35.0000  20260701   6.0  4.0  C/2026 A1 (Parabolic)",
    # Synthetic near-parabolic elliptical comet (e = 0.99995)
    "    CK26B020  2026 09 01.2500  1.100000  0.999950   75.2500  210.5000   62.3000  20260801   7.2  3.5  C/2026 B2 (NearParabolic)",
]

# Standard MPCORB / Soft00Bright.txt lines for (1) Ceres and (4) Vesta.
# Exact 202-column layout matching MPC specification.
def _format_mpcorb(
    packed: str,
    h: float,
    g: float,
    epoch: str,
    mean_anom: float,
    arg_peri: float,
    node: float,
    inc: float,
    e: float,
    n_deg_day: float,
    a: float,
    readable: str,
) -> str:
    # Cols 1-7: packed, 9-13: H, 15-19: G, 21-25: epoch,
    # 27-35: M, 38-46: w, 49-57: Om, 60-68: i, 71-79: e,
    # 81-91: n, 93-103: a, 167-194: readable
    buf = [" "] * 202
    def put(start_1based: int, text: str) -> None:
        idx = start_1based - 1
        for k, ch in enumerate(text):
            if idx + k < len(buf):
                buf[idx + k] = ch

    put(1, f"{packed:<7}")
    put(9, f"{h:5.2f}")
    put(15, f"{g:5.2f}")
    put(21, f"{epoch:<5}")
    put(27, f"{mean_anom:9.5f}")
    put(38, f"{arg_peri:9.5f}")
    put(49, f"{node:9.5f}")
    put(60, f"{inc:9.5f}")
    put(71, f"{e:9.7f}")
    put(81, f"{n_deg_day:11.8f}")
    put(93, f"{a:11.7f}")
    put(167, f"{readable:<28}")
    return "".join(buf)


ASTEROID_SPECS = [
    {
        "packed": "00001",
        "h": 3.34,
        "g": 0.12,
        "epoch": "K265V",  # 2026-05-31 TT
        "mean_anom": 142.35000,
        "arg_peri": 73.59769,
        "node": 80.30553,
        "inc": 10.59407,
        "e": 0.0758228,
        "a": 2.7675059,
        "readable": "(1) Ceres",
    },
    {
        "packed": "00004",
        "h": 3.22,
        "g": 0.32,
        "epoch": "K265V",  # 2026-05-31 TT
        "mean_anom": 215.12000,
        "arg_peri": 151.19853,
        "node": 103.85136,
        "inc": 7.14043,
        "e": 0.0887402,
        "a": 2.3614180,
        "readable": "(4) Vesta",
    },
]

ASTEROID_LINES = [
    _format_mpcorb(
        packed=s["packed"],
        h=s["h"],
        g=s["g"],
        epoch=s["epoch"],
        mean_anom=s["mean_anom"],
        arg_peri=s["arg_peri"],
        node=s["node"],
        inc=s["inc"],
        e=s["e"],
        n_deg_day=0.9856076686 / (s["a"] ** 1.5),
        a=s["a"],
        readable=s["readable"],
    )
    for s in ASTEROID_SPECS
]

SITES = {
    "taipei": (25.0330, 121.5654, 10.0),
    "sydney": (-33.8688, 151.2093, 30.0),
}

TIMES_UTC = [
    datetime(2026, 6, 15, 14, 0, 0, tzinfo=timezone.utc),
    datetime(2026, 8, 20, 16, 0, 0, tzinfo=timezone.utc),
    datetime(2026, 10, 10, 12, 0, 0, tzinfo=timezone.utc),
]


def _comet_row(line: str) -> dict:
    year = int(line[14:18])
    month = int(line[19:21])
    day = float(line[22:29])
    q = float(line[30:39])
    e = float(line[41:49])
    w = float(line[51:59])
    om = float(line[61:69])
    inc = float(line[71:79])
    h = float(line[91:95])
    k = float(line[96:100])
    name = line[102:158].strip()
    return {
        "designation": name,
        "perihelion_year": year,
        "perihelion_month": month,
        "perihelion_day": day,
        "perihelion_distance_au": q,
        "eccentricity": e,
        "argument_of_perihelion_degrees": w,
        "longitude_of_ascending_node_degrees": om,
        "inclination_degrees": inc,
        "magnitude_g": h,
        "magnitude_k": k,
    }


def _asteroid_row(s: dict) -> dict:
    return {
        "designation": s["readable"],
        "epoch_packed": s["epoch"],
        "mean_anomaly_degrees": s["mean_anom"],
        "argument_of_perihelion_degrees": s["arg_peri"],
        "longitude_of_ascending_node_degrees": s["node"],
        "inclination_degrees": s["inc"],
        "eccentricity": s["e"],
        "semimajor_axis_au": s["a"],
        "mean_daily_motion_degrees": 0.9856076686 / (s["a"] ** 1.5),
        "magnitude_H": s["h"],
        "magnitude_G": s["g"],
    }


def _comet_mag(h: float, k: float, r_au: float, delta_au: float) -> float:
    return h + 5.0 * math.log10(delta_au) + 2.5 * k * math.log10(r_au)


def _asteroid_mag(
    h: float, g: float, r_au: float, delta_au: float, phase_deg: float
) -> float:
    beta = math.radians(phase_deg)
    t = math.tan(0.5 * beta)
    phi1 = math.exp(-3.33 * (t ** 0.63))
    phi2 = math.exp(-1.87 * (t ** 1.22))
    return h + 5.0 * math.log10(r_au * delta_au) - 2.5 * math.log10(
        (1.0 - g) * phi1 + g * phi2
    )


def _build_comet_orbit(row: dict) -> _KeplerOrbit:
    e = row["eccentricity"]
    p = row["perihelion_distance_au"] * (1.0 + e)
    t_peri = ts.tt(
        row["perihelion_year"],
        row["perihelion_month"],
        row["perihelion_day"],
    )
    orbit = _KeplerOrbit._from_periapsis(
        p,
        e,
        row["inclination_degrees"],
        row["longitude_of_ascending_node_degrees"],
        row["argument_of_perihelion_degrees"],
        t_peri,
        GM_SUN,
        10,
        row["designation"],
    )
    orbit._rotation = inertial_frames["ECLIPJ2000"].T
    return orbit


def _build_asteroid_orbit(row: dict) -> _KeplerOrbit:
    e = row["eccentricity"]
    a = row["semimajor_axis_au"]
    p = a * (1.0 - e * e)
    # K265V -> 2026-05-31 TT
    t_epoch = ts.tt(2026, 5, 31)
    orbit = _KeplerOrbit._from_mean_anomaly(
        p,
        e,
        row["inclination_degrees"],
        row["longitude_of_ascending_node_degrees"],
        row["argument_of_perihelion_degrees"],
        row["mean_anomaly_degrees"],
        t_epoch,
        GM_SUN,
        10,
        row["designation"],
    )
    orbit._rotation = inertial_frames["ECLIPJ2000"].T
    return orbit


def main() -> None:
    samples = []

    for line in COMET_LINES:
        row = _comet_row(line)
        body = sun + _build_comet_orbit(row)
        for site_key, (lat, lon, elev) in SITES.items():
            obs = earth + wgs84.latlon(lat, lon, elevation_m=elev)
            for dt in TIMES_UTC:
                t = ts.from_datetime(dt)
                astrom = obs.at(t).observe(body)
                ra, dec, delta = astrom.radec()
                # Heliocentric distance at light-time backdated instant
                t_emit = ts.tt_jd(t.tt - delta.au / 173.1446326846693)
                r_vec = (body - sun).at(t_emit).position.au
                r_au = float(np.linalg.norm(r_vec))
                sun_astrom = obs.at(t).observe(sun)
                elong_deg = float(astrom.separation_from(sun_astrom).degrees)
                phase_deg = float(astrom.phase_angle(sun).degrees)
                mag = _comet_mag(
                    row["magnitude_g"], row["magnitude_k"], r_au, float(delta.au)
                )
                samples.append(
                    {
                        "kind": "comet",
                        "name": row["designation"],
                        "site": site_key,
                        "timeUtc": dt.isoformat().replace("+00:00", "Z"),
                        "raHours": round(float(ra.hours), 7),
                        "decDeg": round(float(dec.degrees), 6),
                        "heliocentricAu": round(r_au, 6),
                        "geocentricAu": round(float(delta.au), 6),
                        "elongationDeg": round(elong_deg, 4),
                        "phaseAngleDeg": round(phase_deg, 4),
                        "magnitude": round(mag, 3),
                    }
                )

    for s in ASTEROID_SPECS:
        row = _asteroid_row(s)
        body = sun + _build_asteroid_orbit(row)
        for site_key, (lat, lon, elev) in SITES.items():
            obs = earth + wgs84.latlon(lat, lon, elevation_m=elev)
            for dt in TIMES_UTC:
                t = ts.from_datetime(dt)
                astrom = obs.at(t).observe(body)
                ra, dec, delta = astrom.radec()
                t_emit = ts.tt_jd(t.tt - delta.au / 173.1446326846693)
                r_vec = (body - sun).at(t_emit).position.au
                r_au = float(np.linalg.norm(r_vec))
                sun_astrom = obs.at(t).observe(sun)
                elong_deg = float(astrom.separation_from(sun_astrom).degrees)
                phase_deg = float(astrom.phase_angle(sun).degrees)
                mag = _asteroid_mag(
                    row["magnitude_H"],
                    row["magnitude_G"],
                    r_au,
                    float(delta.au),
                    phase_deg,
                )
                samples.append(
                    {
                        "kind": "asteroid",
                        "name": row["designation"],
                        "site": site_key,
                        "timeUtc": dt.isoformat().replace("+00:00", "Z"),
                        "raHours": round(float(ra.hours), 7),
                        "decDeg": round(float(dec.degrees), 6),
                        "heliocentricAu": round(r_au, 6),
                        "geocentricAu": round(float(delta.au), 6),
                        "elongationDeg": round(elong_deg, 4),
                        "phaseAngleDeg": round(phase_deg, 4),
                        "magnitude": round(mag, 3),
                    }
                )

    payload = {
        "source": "Skyfield + JPL DE421 (skyfield.data.mpc)",
        "sites": {
            k: {"lat": v[0], "lon": v[1], "elevM": v[2]}
            for k, v in SITES.items()
        },
        "cometLines": COMET_LINES,
        "asteroidLines": ASTEROID_LINES,
        "samples": samples,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(samples)} reference samples to {OUT}")


if __name__ == "__main__":
    main()
