"""Generate the Windows application icon (`windows/runner/resources/app_icon.ico`).

Design follows `docs/design/DESIGN.md` ("Observatory Logbook & Brass Instrument"):
- Ink slate background (`#0F1214`) with a raised inner logbook field (`#171B1E`),
  crisp small-radius plate corners (3px-equivalent per DESIGN.md §2, never 16px+
  pill corners), rule border (`#2A3034`), and a left notebook binding spine rule.
- Single accent colour: Brass (`#C9A15B`), paired only with warm paper (`#D9D2C3`)
  and muted rule lines (`#2A3034` / `#8A8579`). Zero gradients, zero glow.
- Motif: A brass setting-circle ring with vernier graduations framing a four-point
  astronomical fiducial star (Norton's Star Atlas / brass astrolabe pointer) and
  fine equatorial crosshairs. Small sizes (16x16, 24x24) drop minor ticks and
  spine detail so title-bar and taskbar icons remain crisp at 100% DPI.

Deterministic, zero external dependencies (pure Python 3 standard library).

Usage (from repo root):
    python tool/icon/build_windows_icon.py
"""

from __future__ import annotations

import argparse
import math
import pathlib
import struct
import zlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT_ICO = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"

# DESIGN.md §3 Night palette tokens (R, G, B).
INK = (0x0F, 0x12, 0x14)
SURFACE = (0x17, 0x1B, 0x1E)
RULE = (0x2A, 0x30, 0x34)
PAPER = (0xD9, 0xD2, 0xC3)
MUTED = (0x8A, 0x85, 0x79)
BRASS = (0xC9, 0xA1, 0x5B)

SIZES = (16, 24, 32, 48, 64, 128, 256)


def _encode_png(width: int, height: int, rgba_rows: list[bytes]) -> bytes:
    """Encode top-to-bottom RGBA8888 scanlines into a standard PNG."""
    raw = bytearray()
    for row in rgba_rows:
        if len(row) != width * 4:
            raise ValueError(f"Expected row of {width * 4} bytes, got {len(row)}")
        raw.append(0)  # filter type 0 (None)
        raw.extend(row)

    compressed = zlib.compress(bytes(raw), level=9)

    def chunk(tag: bytes, payload: bytes) -> bytes:
        crc = zlib.crc32(tag + payload) & 0xFFFFFFFF
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", compressed)
        + chunk(b"IEND", b"")
    )


def _clamp01(v: float) -> float:
    if v <= 0.0:
        return 0.0
    if v >= 1.0:
        return 1.0
    return v


def _render_rows(size: int) -> list[bytes]:
    """Signed-distance analytical renderer with supersampling + smooth edge coverage."""
    ss = 2 if size >= 128 else 3
    px = 2.0 / size
    inv_2aa = 1.0 / (2.0 * px * (0.40 / ss))

    # Full-bleed plate at 16/24 for pixel-aligned crispness; subtle breathing margin at >=32.
    if size <= 24:
        margin = 0.0
        corner_r = 1.5 * px  # ~1.5px crisp corner
    else:
        margin = 0.045
        corner_r = 0.085  # crisp ~4.3% small corner radius per DESIGN.md §2 (2-4px look)

    half = 1.0 - margin
    box_hx = half - corner_r
    box_hy = half - corner_r

    inset = max(0.065, 1.25 * px)
    border_w = max(0.024, 1.0 * px)
    border_half_w = border_w * 0.5

    has_spine = size >= 32
    spine_x = -half + max(0.155, 3.2 * px)
    spine_half_w = max(0.015, 0.85 * px) * 0.5
    cx = 0.055 if has_spine else 0.0

    # Brass setting circle ring
    ring_r = 0.59 if size >= 32 else (0.62 if size == 24 else 0.60)
    ring_w = max(0.046 if size >= 48 else 0.062, 1.25 * px)
    ring_half_w = ring_w * 0.5

    has_cross = size >= 32
    hair_half_w = max(0.014, 0.75 * px) * 0.5
    cross_max_r = ring_r - ring_half_w - 0.02
    cross_min_r = 0.20

    # Graduated vernier ticks around the setting circle
    tick_angles: list[float] = [0.0, 90.0, 180.0, 270.0]
    if size >= 64:
        # Every 30 degrees on 64..256
        tick_angles.extend([30.0, 60.0, 120.0, 150.0, 210.0, 240.0, 300.0, 330.0])
    elif size >= 32:
        # Intercardinals on 32 and 48
        tick_angles.extend([45.0, 135.0, 225.0, 315.0])

    if size <= 16:
        # On 16x16, inward-only cardinal ticks keep the outer ring crisp against the frame
        card_in = ring_r - ring_half_w - 0.11
        card_out = ring_r + ring_half_w
    else:
        card_in = ring_r - ring_half_w - 0.095
        card_out = ring_r + ring_half_w + 0.068
    card_hw = max(0.025, 0.82 * px) * 0.5

    minor_in = ring_r - ring_half_w - 0.055
    minor_out = ring_r - ring_half_w + 0.005  # neat inward vernier marks
    minor_hw = max(0.016, 0.68 * px) * 0.5

    ticks: list[tuple[float, float, float, float, float, tuple[int, int, int]]] = []
    for deg in tick_angles:
        rad = math.radians(deg)
        ux = math.cos(rad)
        uy = math.sin(rad)
        if deg % 90.0 == 0.0:
            ticks.append((ux, uy, 0.5 * (card_in + card_out), 0.5 * (card_out - card_in), card_hw, BRASS))
        else:
            ticks.append((ux, uy, 0.5 * (minor_in + minor_out), 0.5 * (minor_out - minor_in), minor_hw, MUTED))

    tick_min_r = card_in - 0.06
    tick_max_r = card_out + 0.06

    star_r = 0.43 if size >= 32 else (0.45 if size == 24 else 0.44)
    waist = 0.105 if size >= 32 else 0.135
    major_hyph = math.hypot(star_r, waist)

    has_minor_star = size >= 48
    m_star_r = star_r * 0.50
    m_waist = waist * 0.52
    minor_hyph = math.hypot(m_star_r, m_waist)
    inv_sqrt2 = math.sqrt(0.5)

    core_r = max(0.052, 0.85 * px)

    hypot = math.hypot
    n_sub = ss * ss
    inv_sub = 1.0 / n_sub
    step = 2.0 / (size * ss)

    rows: list[bytes] = []
    for py in range(size):
        row = bytearray(size * 4)
        base_sy = py * ss
        for px_i in range(size):
            base_sx = px_i * ss
            acc_r = 0.0
            acc_g = 0.0
            acc_b = 0.0
            acc_a = 0.0

            for sy in range(ss):
                y = 1.0 - (base_sy + sy + 0.5) * step
                qy = abs(y) - box_hy
                qy_pos = qy if qy > 0.0 else 0.0

                for sx in range(ss):
                    x = (base_sx + sx + 0.5) * step - 1.0
                    qx = abs(x) - box_hx
                    qx_pos = qx if qx > 0.0 else 0.0
                    q_max = qx if qx > qy else qy
                    plate_sdf = (
                        (hypot(qx_pos, qy_pos) if (qx_pos > 0.0 or qy_pos > 0.0) else 0.0)
                        + (q_max if q_max < 0.0 else 0.0)
                        - corner_r
                    )

                    plate_cov = _clamp01(0.5 - plate_sdf * inv_2aa)
                    if plate_cov <= 0.0:
                        continue

                    cr, cg, cb = float(INK[0]), float(INK[1]), float(INK[2])

                    # Inner surface field (#171B1E)
                    inner_sdf = plate_sdf + inset
                    c = _clamp01(0.5 - inner_sdf * inv_2aa)
                    if c > 0.0:
                        omc = 1.0 - c
                        cr = SURFACE[0] * c + cr * omc
                        cg = SURFACE[1] * c + cg * omc
                        cb = SURFACE[2] * c + cb * omc

                    # Outer rule border hairline
                    border_sdf = abs(plate_sdf + border_half_w) - border_half_w
                    c = _clamp01(0.5 - border_sdf * inv_2aa)
                    if c > 0.0:
                        omc = 1.0 - c
                        cr = RULE[0] * c + cr * omc
                        cg = RULE[1] * c + cg * omc
                        cb = RULE[2] * c + cb * omc

                    # Left logbook spine rule (>= 32px)
                    if has_spine and inner_sdf < 0.02:
                        spine_sdf = abs(x - spine_x) - spine_half_w
                        sc = _clamp01(0.5 - spine_sdf * inv_2aa) * _clamp01(0.5 - inner_sdf * inv_2aa)
                        if sc > 0.0:
                            omc = 1.0 - sc
                            cr = RULE[0] * sc + cr * omc
                            cg = RULE[1] * sc + cg * omc
                            cb = RULE[2] * sc + cb * omc

                    dx = x - cx
                    dy = y
                    r = hypot(dx, dy)

                    # Equatorial/horizon crosshairs inside ring (>= 32px)
                    if has_cross and cross_min_r - 0.04 < r < cross_max_r + 0.04:
                        adx = abs(dx)
                        ady = abs(dy)
                        min_axis = adx if adx < ady else ady
                        d_axis = min_axis - hair_half_w
                        d_in = r - cross_max_r
                        d_out = cross_min_r - r
                        d_rad = d_in if d_in > d_out else d_out
                        cross_sdf = d_axis if d_axis > d_rad else d_rad
                        c = _clamp01(0.5 - cross_sdf * inv_2aa)
                        if c > 0.0:
                            omc = 1.0 - c
                            cr = RULE[0] * c + cr * omc
                            cg = RULE[1] * c + cg * omc
                            cb = RULE[2] * c + cb * omc

                    # Vernier graduated ticks (drawn before ring so minor inward ticks tuck cleanly)
                    if tick_min_r <= r <= tick_max_r:
                        for ux, uy, seg_mid, seg_half, t_hw, t_col in ticks:
                            along = dx * ux + dy * uy
                            da = abs(along - seg_mid) - seg_half
                            if da > 0.04:
                                continue
                            dp = abs(-dx * uy + dy * ux) - t_hw
                            if dp > 0.04:
                                continue
                            da_pos = da if da > 0.0 else 0.0
                            dp_pos = dp if dp > 0.0 else 0.0
                            d_max = da if da > dp else dp
                            t_sdf = (
                                (hypot(da_pos, dp_pos) if (da_pos > 0.0 or dp_pos > 0.0) else 0.0)
                                + (d_max if d_max < 0.0 else 0.0)
                            )
                            tc = _clamp01(0.5 - t_sdf * inv_2aa)
                            if tc > 0.0:
                                omc = 1.0 - tc
                                cr = t_col[0] * tc + cr * omc
                                cg = t_col[1] * tc + cg * omc
                                cb = t_col[2] * tc + cb * omc

                    # Brass setting circle ring
                    ring_sdf = abs(r - ring_r) - ring_half_w
                    c = _clamp01(0.5 - ring_sdf * inv_2aa)
                    if c > 0.0:
                        omc = 1.0 - c
                        cr = BRASS[0] * c + cr * omc
                        cg = BRASS[1] * c + cg * omc
                        cb = BRASS[2] * c + cb * omc

                    # Minor diagonal star rays (>= 48px)
                    if has_minor_star and r <= m_star_r + 0.05:
                        rx = abs((dx + dy) * inv_sqrt2)
                        ry = abs((dy - dx) * inv_sqrt2)
                        dh = hypot(rx - m_star_r, ry) if rx > m_star_r else (rx * m_waist + (ry - m_waist) * m_star_r) / minor_hyph
                        dv = hypot(ry - m_star_r, rx) if ry > m_star_r else (ry * m_waist + (rx - m_waist) * m_star_r) / minor_hyph
                        m_sdf = dh if dh < dv else dv
                        mc = _clamp01(0.5 - m_sdf * inv_2aa)
                        if mc > 0.0:
                            omc = 1.0 - mc
                            cr = BRASS[0] * mc + cr * omc
                            cg = BRASS[1] * mc + cg * omc
                            cb = BRASS[2] * mc + cb * omc

                    # Major 4-point astronomical fiducial star
                    if r <= star_r + 0.05:
                        ax = abs(dx)
                        ay = abs(dy)
                        dh = hypot(ax - star_r, ay) if ax > star_r else (ax * waist + (ay - waist) * star_r) / major_hyph
                        dv = hypot(ay - star_r, ax) if ay > star_r else (ay * waist + (ax - waist) * star_r) / major_hyph
                        s_sdf = dh if dh < dv else dv
                        sc = _clamp01(0.5 - s_sdf * inv_2aa)
                        if sc > 0.0:
                            omc = 1.0 - sc
                            cr = BRASS[0] * sc + cr * omc
                            cg = BRASS[1] * sc + cg * omc
                            cb = BRASS[2] * sc + cb * omc

                    # Warm paper magnitude core dot
                    if r <= core_r + 0.04:
                        cc = _clamp01(0.5 - (r - core_r) * inv_2aa)
                        if cc > 0.0:
                            omc = 1.0 - cc
                            cr = PAPER[0] * cc + cr * omc
                            cg = PAPER[1] * cc + cg * omc
                            cb = PAPER[2] * cc + cb * omc

                    acc_r += cr * plate_cov
                    acc_g += cg * plate_cov
                    acc_b += cb * plate_cov
                    acc_a += plate_cov

            out_i = px_i * 4
            if acc_a > 1e-9:
                a_mean = acc_a * inv_sub
                inv_a = 1.0 / acc_a
                r_out = int(round(acc_r * inv_a))
                g_out = int(round(acc_g * inv_a))
                b_out = int(round(acc_b * inv_a))
                a_out = int(round(a_mean * 255.0))
                row[out_i] = 0 if r_out < 0 else (255 if r_out > 255 else r_out)
                row[out_i + 1] = 0 if g_out < 0 else (255 if g_out > 255 else g_out)
                row[out_i + 2] = 0 if b_out < 0 else (255 if b_out > 255 else b_out)
                row[out_i + 3] = 0 if a_out < 0 else (255 if a_out > 255 else a_out)

        rows.append(bytes(row))
    return rows


def render_icon_png(size: int) -> bytes:
    return _encode_png(size, size, _render_rows(size))


def build_ico(sizes: tuple[int, ...] = SIZES) -> bytes:
    """Pack PNG frames into a standard Windows Vista+ multi-resolution ICO."""
    pngs = [(s, render_icon_png(s)) for s in sizes]
    return _pack_ico(pngs)


def _pack_ico(pngs: list[tuple[int, bytes]]) -> bytes:
    count = len(pngs)
    header = struct.pack("<HHH", 0, 1, count)
    offset = 6 + 16 * count
    entries = bytearray()
    payloads = bytearray()
    for size, data in pngs:
        dim_byte = 0 if size >= 256 else size
        entries.extend(
            struct.pack(
                "<BBBBHHII",
                dim_byte,  # bWidth (0 means 256)
                dim_byte,  # bHeight (0 means 256)
                0,         # bColorCount
                0,         # bReserved
                1,         # wPlanes
                32,        # wBitCount (32-bit RGBA)
                len(data),
                offset,
            )
        )
        payloads.extend(data)
        offset += len(data)
    return header + bytes(entries) + bytes(payloads)


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Star Note Windows .ico")
    parser.add_argument(
        "--preview-dir",
        type=pathlib.Path,
        default=None,
        help="Optional folder to also write individual PNG frames for visual inspection",
    )
    args = parser.parse_args()

    pngs = [(s, render_icon_png(s)) for s in SIZES]
    if args.preview_dir is not None:
        args.preview_dir.mkdir(parents=True, exist_ok=True)
        for s, data in pngs:
            (args.preview_dir / f"icon_{s}.png").write_bytes(data)

    ico_bytes = _pack_ico(pngs)
    OUT_ICO.parent.mkdir(parents=True, exist_ok=True)
    OUT_ICO.write_bytes(ico_bytes)
    print(f"Wrote {OUT_ICO} ({len(ico_bytes):,} bytes, sizes={list(SIZES)})")


if __name__ == "__main__":
    main()
