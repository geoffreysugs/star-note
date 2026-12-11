"""Build the offline coordinate -> IANA time zone lookup (assets/geo/timezones.bin).

Source: timezone-boundary-builder release RELEASE, "timezones-1970" shapefile
(zones that agree since 1970 are merged; no ocean polygons). Data is ODbL,
derived from OpenStreetMap; attribution in assets/geo/ATTRIBUTION.md.

Method
  The world is cut into 48 x 24 root tiles of 7.5 deg. Each tile is rasterised at
  2**DEPTH pixels per side (scanline fill, pixel centres, even-odd rule) and
  stored as a quadtree: a node is a leaf as soon as the land zones inside it are
  all the same. Ocean pixels are "don't care" while merging, so a cell that
  holds one zone plus sea becomes that zone (the polygons already include
  territorial waters). Cells with no land at all become OCEAN, which the app
  resolves to the nautical zone Etc/GMT+-N from the longitude.
  Leaf size at full depth is 7.5 deg / 2**DEPTH (about 1.6 km), which bounds the
  error near borders; the app lets the user override the zone.

File format (little-endian)
  "SNTZ"                       magic
  u16 version (1), u16 depth
  u8 length + ASCII            data release tag, e.g. 2026f
  u16 zone count, then per zone: u8 length + ASCII IANA id
  padding to a multiple of 4
  u32 node count, then u32 nodes
    The first 48 * 24 nodes are the root tiles, row-major from the north-west
    (row 0 = 90..82.5 N, column 0 = 180..172.5 W). A node with the high bit set
    is a leaf whose low 16 bits are a zone index (0xFFFF = OCEAN); otherwise it
    is the index of the first of four children (NW, NE, SW, SE).

Usage (from repo root; needs numpy):
    python tool/geo/build_tz_grid.py
Downloads are cached in tool/.cache/geo/ and checked against SHA256.
"""

from __future__ import annotations

import hashlib
import io
import pathlib
import struct
import sys
import urllib.request
import zipfile

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache" / "geo"
OUT = ROOT / "assets" / "geo" / "timezones.bin"

RELEASE = "2026f"
ASSET = "timezones-1970.shapefile.zip"
URL = (
    "https://github.com/evansiroky/timezone-boundary-builder/releases/download/"
    f"{RELEASE}/{ASSET}"
)
# A mismatch means the pinned release changed under us.
SHA256 = "f9b5e254c22b8d0edd98094e641e083d0a2c9cba8d410b6012abd15aa07d7179"

TILE_DEG = 7.5
COLS, ROWS = 48, 24
DEPTH = 9
SIDE = 1 << DEPTH
PIX = TILE_DEG / SIDE
NONE = 0xFFFF
LEAF = 0x80000000


def fetch() -> bytes:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / ASSET
    if not path.exists():
        print(f"downloading {URL}")
        tmp = path.with_suffix(".part")
        with urllib.request.urlopen(URL, timeout=600) as resp:
            tmp.write_bytes(resp.read())
        tmp.replace(path)
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if digest != SHA256:
        sys.exit(f"{ASSET}: sha256 {digest} != pinned {SHA256}")
    return data


def read_dbf(raw: bytes) -> list[str]:
    count = struct.unpack_from("<I", raw, 4)[0]
    header_len, record_len = struct.unpack_from("<HH", raw, 8)
    fields = []
    pos = 32
    offset = 1  # deletion flag
    while raw[pos] != 0x0D:
        name = raw[pos : pos + 11].split(b"\0")[0].decode("ascii")
        length = raw[pos + 16]
        fields.append((name, offset, length))
        offset += length
        pos += 32
    name, off, length = next(f for f in fields if f[0].lower() == "tzid")
    out = []
    for i in range(count):
        start = header_len + i * record_len + off
        out.append(raw[start : start + length].decode("utf-8").strip())
    return out


def read_shp(raw: bytes) -> list[tuple[np.ndarray, np.ndarray, np.ndarray]]:
    """Per record: edges (x0, y0, x1, y1 stacked as N x 4) and bbox."""
    records = []
    pos = 100
    while pos < len(raw):
        _num, words = struct.unpack_from(">ii", raw, pos)
        content = pos + 8
        shape_type = struct.unpack_from("<i", raw, content)[0]
        if shape_type != 5:
            sys.exit(f"unexpected shape type {shape_type}")
        bbox = np.array(struct.unpack_from("<4d", raw, content + 4))
        n_parts, n_points = struct.unpack_from("<ii", raw, content + 36)
        parts = np.frombuffer(raw, "<i4", n_parts, content + 44)
        pts = np.frombuffer(raw, "<f8", n_points * 2, content + 44 + 4 * n_parts)
        pts = pts.reshape(-1, 2)
        ends = np.append(parts[1:], n_points)
        edges = []
        for s, e in zip(parts, ends):
            ring = pts[s:e]
            if len(ring) < 2:
                continue
            a, b = ring[:-1], ring[1:]
            if not np.array_equal(ring[0], ring[-1]):
                a = np.vstack([a, ring[-1:]])
                b = np.vstack([b, ring[:1]])
            edges.append(np.hstack([a, b]))
        records.append((np.vstack(edges), bbox))
        pos = content + words * 2
    return records


def rasterise_band(
    band: int, records: list[tuple[np.ndarray, np.ndarray]], zone_of: list[int]
) -> np.ndarray:
    top = 90.0 - band * TILE_DEG
    bottom = top - TILE_DEG
    width = COLS * SIDE
    raster = np.full((SIDE, width), NONE, dtype=np.uint16)
    for rec, (edges, bbox) in enumerate(records):
        if bbox[3] <= bottom or bbox[1] >= top:
            continue
        x0, y0, x1, y1 = edges.T
        ylo = np.minimum(y0, y1)
        yhi = np.maximum(y0, y1)
        sel = (ylo < top) & (yhi > bottom) & (y0 != y1)
        if not sel.any():
            continue
        x0, y0, x1, y1, ylo, yhi = (v[sel] for v in (x0, y0, x1, y1, ylo, yhi))
        # Rows whose centre yc satisfies ylo < yc <= yhi.
        rlo = np.clip(np.ceil((top - yhi) / PIX - 0.5), 0, SIDE).astype(np.int64)
        rhi = np.clip(np.ceil((top - ylo) / PIX - 0.5), 0, SIDE).astype(np.int64)
        counts = np.maximum(rhi - rlo, 0)
        total = int(counts.sum())
        if total == 0:
            continue
        idx = np.repeat(np.arange(len(counts)), counts)
        starts = np.repeat(np.cumsum(counts) - counts, counts)
        rows = rlo[idx] + (np.arange(total) - starts)
        yc = top - (rows + 0.5) * PIX
        xs = x0[idx] + (yc - y0[idx]) * (x1[idx] - x0[idx]) / (y1[idx] - y0[idx])
        order = np.lexsort((xs, rows))
        rows, xs = rows[order], xs[order]
        if len(rows) % 2 or not np.array_equal(rows[0::2], rows[1::2]):
            sys.exit(f"record {rec}: odd number of crossings in band {band}")
        ra = rows[0::2]
        ca = np.clip(np.ceil((xs[0::2] + 180.0) / PIX - 0.5), 0, width).astype(np.int64)
        cb = np.clip(np.ceil((xs[1::2] + 180.0) / PIX - 0.5), 0, width).astype(np.int64)
        # Work only inside the polygon's column range.
        c0 = int(ca.min())
        c1 = int(cb.max())
        if c1 <= c0:
            continue
        acc = np.zeros((SIDE, c1 - c0 + 1), dtype=np.int32)
        np.add.at(acc, (ra, ca - c0), 1)
        np.add.at(acc, (ra, cb - c0), -1)
        mask = np.cumsum(acc, axis=1)[:, : c1 - c0] > 0
        raster[:, c0:c1][mask] = zone_of[rec]
    return raster


def build_tree(tile: np.ndarray, nodes: list[int], slot: int) -> None:
    """Fill nodes[slot] for this tile region, appending children as needed."""
    # Breadth-first so the four children of a node are consecutive.
    queue = [(tile, slot)]
    while queue:
        nxt = []
        for region, at in queue:
            hi = np.where(region == NONE, -1, region.astype(np.int32)).max()
            if hi < 0:
                nodes[at] = LEAF | NONE
                continue
            lo = np.where(region == NONE, 1 << 20, region.astype(np.int32)).min()
            if lo == hi:
                nodes[at] = LEAF | int(hi)
                continue
            half = region.shape[0] // 2
            first = len(nodes)
            nodes[at] = first
            nodes.extend([0, 0, 0, 0])
            nxt.append((region[:half, :half], first))
            nxt.append((region[:half, half:], first + 1))
            nxt.append((region[half:, :half], first + 2))
            nxt.append((region[half:, half:], first + 3))
        queue = nxt


def main() -> None:
    data = fetch()
    with zipfile.ZipFile(io.BytesIO(data)) as zf:
        names = zf.namelist()
        shp = zf.read(next(n for n in names if n.endswith(".shp")))
        dbf = zf.read(next(n for n in names if n.endswith(".dbf")))
    tzids = read_dbf(dbf)
    records = read_shp(shp)
    if len(tzids) != len(records):
        sys.exit("shp / dbf record count mismatch")
    zones = sorted(set(tzids))
    if len(zones) >= NONE:
        sys.exit("too many zones")
    index = {z: i for i, z in enumerate(zones)}
    zone_of = [index[t] for t in tzids]
    print(f"{len(records)} polygons, {len(zones)} zones")

    nodes: list[int] = [0] * (COLS * ROWS)
    for band in range(ROWS):
        raster = rasterise_band(band, records, zone_of)
        for col in range(COLS):
            tile = raster[:, col * SIDE : (col + 1) * SIDE]
            build_tree(tile, nodes, band * COLS + col)
        print(f"band {band + 1}/{ROWS}: {len(nodes)} nodes")

    out = bytearray(b"SNTZ")
    out += struct.pack("<HH", 1, DEPTH)
    out += struct.pack("<B", len(RELEASE)) + RELEASE.encode("ascii")
    out += struct.pack("<H", len(zones))
    for z in zones:
        out += struct.pack("<B", len(z)) + z.encode("ascii")
    out += b"\0" * (-len(out) % 4)
    out += struct.pack("<I", len(nodes))
    out += np.array(nodes, dtype="<u4").tobytes()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(bytes(out))
    print(f"wrote {OUT.relative_to(ROOT)}: {len(out)} bytes")


if __name__ == "__main__":
    main()
