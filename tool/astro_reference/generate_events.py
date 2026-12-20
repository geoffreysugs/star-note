"""Generate independent Skyfield + DE421 reference values for T5.1 celestial events.

Output: test/fixtures/events_reference.json, consumed by
test/core/events/events_reference_test.dart.

Also prints bright zodiacal stars (V <= 3.8, |ecliptic lat| <= 6.5 deg) from
assets/data/stars.json when invoked with --print-zodiac-stars.

Usage (from repo root):
    tool/.venv/Scripts/python tool/astro_reference/generate_events.py
"""

from __future__ import annotations

import csv
import hashlib
import json
import math
import pathlib
import sys
import urllib.request
from datetime import datetime, timedelta, timezone

import numpy as np
from skyfield import almanac
from skyfield.api import Loader, Star, wgs84
from skyfield.framelib import ecliptic_J2000_frame, ecliptic_frame

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache"
CATALOG_CACHE = CACHE / "catalog"
STARS_JSON = ROOT / "assets" / "data" / "stars.json"
OUT = ROOT / "test" / "fixtures" / "events_reference.json"

HYG_COMMIT = "c7f7f883fe678cc7680169a50ccd7dcc49b060ce"
HYG_URL = f"https://raw.githubusercontent.com/astronexus/HYG-Database/{HYG_COMMIT}/hyg/CURRENT/hygdata_v41.csv"
HYG_SHA256 = "d9f69fd86bbf90a4e4d52b4c5c53eacfa6dfc0bfdef85bfd94f095e0bebe4ebd"

MOON_RADIUS_KM = 1737.4
AU_KM = 149597870.7

load = Loader(str(CACHE))
ts = load.timescale()
eph = load("de421.bsp")
earth = eph["earth"]
sun = eph["sun"]
moon = eph["moon"]

PLANETS = {
    "mercury": "mercury",
    "venus": "venus",
    "mars": "mars barycenter",
    "jupiter": "jupiter barycenter",
    "saturn": "saturn barycenter",
    "uranus": "uranus barycenter",
    "neptune": "neptune barycenter",
}

SITES = {
    "taipei": (25.0330, 121.5654, 10.0),
    "sydney": (-33.8688, 151.2093, 30.0),
    "new_york": (40.7128, -74.0060, 10.0),
}


def iso(t) -> str:
    return t.utc_datetime().replace(microsecond=0).isoformat().replace("+00:00", "Z")


def iso_dt(d: datetime) -> str:
    return d.replace(microsecond=0).isoformat().replace("+00:00", "Z")


def fetch_hyg_csv() -> pathlib.Path:
    CATALOG_CACHE.mkdir(parents=True, exist_ok=True)
    path = CATALOG_CACHE / "hygdata_v41.csv"
    if not path.exists():
        print(f"downloading {HYG_URL}", file=sys.stderr)
        tmp = path.with_suffix(".part")
        with urllib.request.urlopen(HYG_URL, timeout=120) as resp:
            tmp.write_bytes(resp.read())
        tmp.replace(path)
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != HYG_SHA256:
        sys.exit(f"hygdata_v41.csv: sha256 {digest} != pinned {HYG_SHA256}")
    return path


def load_hyg_proper_motions(hips: set[int]) -> dict[int, tuple[float, float]]:
    path = fetch_hyg_csv()
    pm: dict[int, tuple[float, float]] = {}
    with path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            hip_str = (row.get("hip") or "").strip()
            if not hip_str:
                continue
            hip = int(float(hip_str))
            if hip not in hips:
                continue
            pmra = float((row.get("pmra") or "0").strip() or "0")
            pmdec = float((row.get("pmdec") or "0").strip() or "0")
            pm[hip] = (round(pmra, 2), round(pmdec, 2))
    return pm


def load_zodiac_stars(mag_limit: float = 3.8, max_lat_deg: float = 6.5) -> list[dict]:
    data = json.loads(STARS_JSON.read_text(encoding="utf-8"))
    # Mean obliquity of the ecliptic at J2000 (deg)
    eps = math.radians(23.4392911)
    cos_eps = math.cos(eps)
    sin_eps = math.sin(eps)
    out = []
    for s in data["objects"]:
        mag = s.get("mag")
        if mag is None or mag > mag_limit:
            continue
        ra_rad = math.radians(s["ra"])
        dec_rad = math.radians(s["dec"])
        sin_beta = math.sin(dec_rad) * cos_eps - math.cos(dec_rad) * sin_eps * math.sin(ra_rad)
        beta_deg = math.degrees(math.asin(max(-1.0, min(1.0, sin_beta))))
        if abs(beta_deg) <= max_lat_deg and s.get("hip"):
            out.append({
                "hip": s["hip"],
                "name": s.get("name") or f"{s.get('bayer', '')} {s.get('con', '')}".strip(),
                "bayer": f"{s.get('bayer', '')} {s.get('con', '')}".strip(),
                "ra_hours": round(s["ra"] / 15.0, 7),
                "dec_deg": round(s["dec"], 6),
                "mag": mag,
                "ecliptic_lat_deg": round(beta_deg, 3),
                "zh": s.get("zh"),
            })
    pm_map = load_hyg_proper_motions({s["hip"] for s in out})
    for s in out:
        pmra, pmdec = pm_map.get(s["hip"], (0.0, 0.0))
        s["pmra"] = pmra
        s["pmdec"] = pmdec
    out.sort(key=lambda x: x["mag"])
    return out


def golden_min(f, t0_dt: datetime, t1_dt: datetime, tol_sec: float = 1.0):
    phi = (math.sqrt(5.0) - 1.0) / 2.0
    a = t0_dt.timestamp()
    b = t1_dt.timestamp()
    c = b - phi * (b - a)
    d = a + phi * (b - a)
    fc = f(datetime.fromtimestamp(c, tz=timezone.utc))
    fd = f(datetime.fromtimestamp(d, tz=timezone.utc))
    while (b - a) > tol_sec:
        if fc < fd:
            b, d, fd = d, c, fc
            c = b - phi * (b - a)
            fc = f(datetime.fromtimestamp(c, tz=timezone.utc))
        else:
            a, c, fc = c, d, fd
            d = a + phi * (b - a)
            fd = f(datetime.fromtimestamp(d, tz=timezone.utc))
    mid = (a + b) / 2.0
    mid_dt = datetime.fromtimestamp(mid, tz=timezone.utc)
    return mid_dt, f(mid_dt)


def bisect_root(f, t0_dt: datetime, t1_dt: datetime, tol_sec: float = 0.5):
    a = t0_dt.timestamp()
    b = t1_dt.timestamp()
    fa = f(datetime.fromtimestamp(a, tz=timezone.utc))
    while (b - a) > tol_sec:
        m = (a + b) / 2.0
        fm = f(datetime.fromtimestamp(m, tz=timezone.utc))
        if (fa <= 0.0 and fm <= 0.0) or (fa >= 0.0 and fm >= 0.0):
            a, fa = m, fm
        else:
            b = m
    return datetime.fromtimestamp((a + b) / 2.0, tz=timezone.utc)


def compute_oppositions() -> list[dict]:
    t0 = ts.utc(2026, 1, 1)
    t1 = ts.utc(2028, 1, 1)
    results = []
    for name in ("mars", "jupiter", "saturn", "uranus", "neptune"):
        body = eph[PLANETS[name]]
        f = almanac.oppositions_conjunctions(eph, body)
        times, events = almanac.find_discrete(t0, t1, f)
        for t, ev in zip(times, events):
            # For superior planets, 0 = conjunction, 1 = opposition
            if int(ev) == 1:
                dist = earth.at(t).observe(body).distance().au
                results.append({
                    "body": name,
                    "time": iso(t),
                    "distance_au": round(float(dist), 5),
                })
    results.sort(key=lambda x: x["time"])
    return results


def compute_max_elongations() -> list[dict]:
    results = []
    start = datetime(2026, 1, 1, tzinfo=timezone.utc)
    end = datetime(2027, 7, 1, tzinfo=timezone.utc)
    for name in ("mercury", "venus"):
        body = eph[PLANETS[name]]

        def neg_elong(dt: datetime) -> float:
            t = ts.from_datetime(dt)
            e_at = earth.at(t)
            sep = e_at.observe(body).apparent().separation_from(
                e_at.observe(sun).apparent()
            )
            return -float(sep.degrees)

        # Sample daily
        days = int((end - start).total_seconds() // 86400)
        vals = [neg_elong(start + timedelta(days=i)) for i in range(days + 1)]
        for i in range(1, days):
            if vals[i] < vals[i - 1] and vals[i] < vals[i + 1]:
                t_peak, neg_val = golden_min(
                    neg_elong,
                    start + timedelta(days=i - 1),
                    start + timedelta(days=i + 1),
                    tol_sec=2.0,
                )
                t_sf = ts.from_datetime(t_peak)
                e_at = earth.at(t_sf)
                _, plon, _ = e_at.observe(body).apparent().frame_latlon(ecliptic_frame)
                _, slon, _ = e_at.observe(sun).apparent().frame_latlon(ecliptic_frame)
                diff = (plon.degrees - slon.degrees + 540.0) % 360.0 - 180.0
                side = "eastern" if diff > 0 else "western"
                results.append({
                    "body": name,
                    "time": iso_dt(t_peak),
                    "side": side,
                    "elongation_deg": round(-neg_val, 4),
                })
    results.sort(key=lambda x: x["time"])
    return results


def compute_solar_longitudes() -> list[dict]:
    # Major meteor shower peak solar longitudes in 2026
    showers = [
        ("QUA", 283.15, datetime(2026, 1, 1, tzinfo=timezone.utc)),
        ("LYR", 32.32, datetime(2026, 4, 15, tzinfo=timezone.utc)),
        ("PER", 140.0, datetime(2026, 8, 5, tzinfo=timezone.utc)),
        ("ORI", 208.0, datetime(2026, 10, 15, tzinfo=timezone.utc)),
        ("LEO", 235.27, datetime(2026, 11, 10, tzinfo=timezone.utc)),
        ("GEM", 262.2, datetime(2026, 12, 8, tzinfo=timezone.utc)),
    ]
    results = []
    for code, target_lon, approx_start in showers:
        def lon_err(dt: datetime) -> float:
            t = ts.from_datetime(dt)
            _, slon, _ = earth.at(t).observe(sun).frame_latlon(ecliptic_J2000_frame)
            return ((slon.degrees - target_lon + 540.0) % 360.0) - 180.0

        t_hit = bisect_root(
            lon_err,
            approx_start,
            approx_start + timedelta(days=15),
            tol_sec=1.0,
        )
        results.append({
            "code": code,
            "solar_longitude_deg": target_lon,
            "time": iso_dt(t_hit),
        })
    return results


def compute_conjunctions() -> list[dict]:
    # Topocentric close approaches in 2026 from Taipei
    lat, lon, elev = SITES["taipei"]
    site = earth + wgs84.latlon(lat, lon, elevation_m=elev)
    results = []

    # 1. Moon-Jupiter and Moon-Venus close approaches in Jan-Apr 2026
    start = datetime(2026, 1, 1, tzinfo=timezone.utc)
    end = datetime(2026, 4, 1, tzinfo=timezone.utc)
    for body_name in ("venus", "jupiter", "saturn"):
        body = eph[PLANETS[body_name]]

        def sep_deg(dt: datetime) -> float:
            t = ts.from_datetime(dt)
            s_at = site.at(t)
            return float(
                s_at.observe(moon).apparent().separation_from(
                    s_at.observe(body).apparent()
                ).degrees
            )

        steps = int((end - start).total_seconds() // (6 * 3600))
        vals = [sep_deg(start + timedelta(hours=6 * i)) for i in range(steps + 1)]
        for i in range(1, steps):
            if vals[i] < vals[i - 1] and vals[i] < vals[i + 1] and vals[i] <= 6.0:
                t_min, s_min = golden_min(
                    sep_deg,
                    start + timedelta(hours=6 * (i - 1)),
                    start + timedelta(hours=6 * (i + 1)),
                    tol_sec=2.0,
                )
                if s_min <= 6.0:
                    results.append({
                        "kind": "lunar",
                        "site": "taipei",
                        "primary": "moon",
                        "secondary": body_name,
                        "time": iso_dt(t_min),
                        "separation_deg": round(s_min, 4),
                    })

    # 2. Planetary conjunctions in 2026 (Venus-Saturn, Venus-Jupiter, Mars-Saturn, etc.)
    p_start = datetime(2026, 1, 1, tzinfo=timezone.utc)
    p_end = datetime(2026, 12, 31, tzinfo=timezone.utc)
    pairs = [("venus", "saturn"), ("venus", "jupiter"), ("mars", "saturn"), ("mercury", "venus")]
    for b1, b2 in pairs:
        e1 = eph[PLANETS[b1]]
        e2 = eph[PLANETS[b2]]

        def p_sep(dt: datetime) -> float:
            t = ts.from_datetime(dt)
            s_at = site.at(t)
            return float(
                s_at.observe(e1).apparent().separation_from(
                    s_at.observe(e2).apparent()
                ).degrees
            )

        days = int((p_end - p_start).total_seconds() // 86400)
        vals = [p_sep(p_start + timedelta(days=i)) for i in range(days + 1)]
        for i in range(1, days):
            if vals[i] < vals[i - 1] and vals[i] < vals[i + 1] and vals[i] <= 3.0:
                t_min, s_min = golden_min(
                    p_sep,
                    p_start + timedelta(days=i - 1),
                    p_start + timedelta(days=i + 1),
                    tol_sec=2.0,
                )
                if s_min <= 3.0:
                    results.append({
                        "kind": "planetary",
                        "site": "taipei",
                        "primary": b1,
                        "secondary": b2,
                        "time": iso_dt(t_min),
                        "separation_deg": round(s_min, 4),
                    })

    results.sort(key=lambda x: x["time"])
    return results


def compute_occultations(zodiac_stars: list[dict]) -> list[dict]:
    # Find real topocentric lunar occultations across all 44 zodiacal stars in
    # 2026 at Taipei & Sydney, ensuring at least one high-proper-motion star
    # (Zavijava HIP 57757 or Porrima HIP 61941) is included.
    high_pm_hips = {57757, 61941}
    ordered_stars = [s for s in zodiac_stars if s["hip"] in high_pm_hips] + [
        s for s in zodiac_stars if s["hip"] not in high_pm_hips
    ]
    results = []
    start = datetime(2026, 1, 1, tzinfo=timezone.utc)
    end = datetime(2027, 1, 1, tzinfo=timezone.utc)
    for site_name in ("taipei", "sydney", "new_york"):
        lat, lon, elev = SITES[site_name]
        site = earth + wgs84.latlon(lat, lon, elevation_m=elev)
        # Coarse 4-hour sampling of Moon astrometric J2000
        hours = int((end - start).total_seconds() // 3600)
        step_h = 4
        times_dt = [start + timedelta(hours=h) for h in range(0, hours + 1, step_h)]
        t_arr = ts.from_datetimes(times_dt)
        moon_astrom = site.at(t_arr).observe(moon)
        m_ra, m_dec, _ = moon_astrom.radec()
        m_ra_rad = np.radians(m_ra.hours * 15.0)
        m_dec_rad = np.radians(m_dec.degrees)
        mx = np.cos(m_dec_rad) * np.cos(m_ra_rad)
        my = np.cos(m_dec_rad) * np.sin(m_ra_rad)
        mz = np.sin(m_dec_rad)

        site_count = 0
        max_per_site = 5 if site_name != "new_york" else 3
        for st in ordered_stars:
            s_ra = math.radians(st["ra_hours"] * 15.0)
            s_dec = math.radians(st["dec_deg"])
            sx = math.cos(s_dec) * math.cos(s_ra)
            sy = math.cos(s_dec) * math.sin(s_ra)
            sz = math.sin(s_dec)
            dots = np.clip(mx * sx + my * sy + mz * sz, -1.0, 1.0)
            seps = np.degrees(np.arccos(dots))
            star_obj = Star(
                ra_hours=st["ra_hours"],
                dec_degrees=st["dec_deg"],
                ra_mas_per_year=st["pmra"],
                dec_mas_per_year=st["pmdec"],
                epoch=ts.J2000,
            )

            for i in range(1, len(seps) - 1):
                if seps[i] > seps[i - 1] or seps[i] > seps[i + 1] or seps[i] > 4.0:
                    continue

                def sep_minus_sd(dt: datetime) -> tuple[float, float]:
                    t = ts.from_datetime(dt)
                    s_at = site.at(t)
                    m_obs = s_at.observe(moon)
                    st_obs = s_at.observe(star_obj)
                    sep = float(m_obs.separation_from(st_obs).degrees)
                    dist_km = float(m_obs.distance().au) * AU_KM
                    sd = math.degrees(math.asin(MOON_RADIUS_KM / dist_km))
                    return sep, sd

                t_min, s_min = golden_min(
                    lambda d: sep_minus_sd(d)[0],
                    times_dt[i - 1],
                    times_dt[i + 1],
                    tol_sec=1.0,
                )
                _, sd_min = sep_minus_sd(t_min)
                if s_min >= sd_min:
                    continue
                # Avoid duplicate across adjacent intervals
                if any(
                    r["site"] == site_name
                    and r["hip"] == st["hip"]
                    and abs(
                        datetime.fromisoformat(r["closest_approach"].replace("Z", "+00:00")).timestamp()
                        - t_min.timestamp()
                    ) < 7200
                    for r in results
                ):
                    continue
                t_imm = bisect_root(
                    lambda d: sep_minus_sd(d)[0] - sep_minus_sd(d)[1],
                    t_min - timedelta(minutes=90),
                    t_min,
                    tol_sec=0.5,
                )
                t_em = bisect_root(
                    lambda d: sep_minus_sd(d)[0] - sep_minus_sd(d)[1],
                    t_min,
                    t_min + timedelta(minutes=90),
                    tol_sec=0.5,
                )
                alt_imm, _, _ = site.at(ts.from_datetime(t_imm)).observe(star_obj).apparent().altaz()
                alt_em, _, _ = site.at(ts.from_datetime(t_em)).observe(star_obj).apparent().altaz()
                if alt_imm.degrees <= 0 and alt_em.degrees <= 0:
                    continue
                results.append({
                    "site": site_name,
                    "hip": st["hip"],
                    "star": st["name"],
                    "immersion": iso_dt(t_imm),
                    "closest_approach": iso_dt(t_min),
                    "emersion": iso_dt(t_em),
                    "closest_separation_arcmin": round(s_min * 60.0, 3),
                    "moon_semidiameter_arcmin": round(sd_min * 60.0, 3),
                })
                site_count += 1
                if site_count >= max_per_site:
                    break
            if site_count >= max_per_site:
                break

    results.sort(key=lambda x: x["closest_approach"])
    return results


def main() -> None:
    zodiac = load_zodiac_stars()
    if "--print-zodiac-stars" in sys.argv:
        print(f"Found {len(zodiac)} zodiacal stars (V <= 3.8, |beta| <= 6.5 deg):")
        for s in zodiac:
            print(json.dumps(s, ensure_ascii=False))
        return

    payload = {
        "generator": "skyfield + DE421 (tool/astro_reference/generate_events.py)",
        "sites": {k: {"lat": v[0], "lon": v[1], "elev": v[2]} for k, v in SITES.items()},
        "oppositions": compute_oppositions(),
        "max_elongations": compute_max_elongations(),
        "solar_longitudes": compute_solar_longitudes(),
        "conjunctions": compute_conjunctions(),
        "lunar_occultations": compute_occultations(zodiac),
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(payload, indent=1), encoding="utf-8")
    print(
        f"oppositions={len(payload['oppositions'])}, "
        f"elongations={len(payload['max_elongations'])}, "
        f"solar_longitudes={len(payload['solar_longitudes'])}, "
        f"conjunctions={len(payload['conjunctions'])}, "
        f"occultations={len(payload['lunar_occultations'])} -> {OUT}"
    )


if __name__ == "__main__":
    main()
