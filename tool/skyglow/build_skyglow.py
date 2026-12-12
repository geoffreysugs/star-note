"""Build the light-pollution grid the app uses to estimate sky brightness.

Source (CC BY-NC 4.0, attribution in assets/data/ATTRIBUTION.md):
  Falchi, F. et al. (2016) Supplement to: The New World Atlas of Artificial
  Night Sky Brightness. GFZ Data Services. doi:10.5880/GFZ.1.4.2016.001
  World_Atlas_2015.tif: simulated *artificial* zenith luminance in mcd/m^2 on
  a 30 arcsecond grid (natural sky glow not included).

The app does not need 30" detail (the bundle would be ~3 GB), so the atlas is
reduced to CELLS_PER_DEGREE cells per degree. Each cell holds the *median* of
the atlas pixels it covers: the typical spot in the cell, not pulled up by one
lit motorway junction nor down by one dark reservoir. The user can always
correct the estimate in the app.

Each cell stores the ratio r = artificial / natural luminance as one byte:
    q = 0                              r < 10^LOG_RATIO_AT_Q0 (no measurable glow)
    q = round(Q_PER_DEX * (log10 r - LOG_RATIO_AT_Q0)), clamped to 1..255
which is a step of 0.025 dex (0.0625 mag) between levels.

Output assets/data/skyglow.bin, little-endian:
    0   4s   magic b"SNSG"
    4   u16  format version (FORMAT_VERSION)
    6   u16  cells per degree
    8   u16  tile size, degrees
    10  i16  southern edge of the grid, degrees
    12  i16  northern edge of the grid, degrees
    14  u16  reserved (0)
    16  f32  Q_PER_DEX
    20  f32  LOG_RATIO_AT_Q0
    24  u32  tile count N
    28  u32  offsets[N + 1], from the start of the file
    ..  zlib streams; tile k is bytes offsets[k]..offsets[k+1], empty when the
        whole tile is q = 0. Tiles run west to east from 180°W, then south to
        north; cells inside a tile likewise (row-major, southern row first).

Also writes test/fixtures/skyglow_reference.json: for a few known sites, the
full-resolution atlas pixel and the cell value, so the Dart reader is checked
against this pipeline and the reduction error stays visible.

Usage (from repo root; needs numpy, ~3 GB free in tool/.cache):
    python tool/skyglow/build_skyglow.py
"""

from __future__ import annotations

import hashlib
import json
import math
import pathlib
import struct
import sys
import urllib.request
import zipfile
import zlib

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / "tool" / ".cache" / "skyglow"
OUT_BIN = ROOT / "assets" / "data" / "skyglow.bin"
OUT_REF = ROOT / "test" / "fixtures" / "skyglow_reference.json"

ZIP_NAME = "World_Atlas_2015.zip"
ZIP_URL = "https://datapub.gfz-potsdam.de/download/10.5880.GFZ.1.4.2016.001/World_Atlas_2015.zip"
ZIP_SHA256: str | None = "9c6a624427463c40717efbca7696e3c6bb0f332c26d1b039e7a91e0dbc831fbf"
TIF_NAME = "World_Atlas_2015.tif"

FORMAT_VERSION = 1
CELLS_PER_DEGREE = 20
TILE_DEGREES = 5
Q_PER_DEX = 40.0
LOG_RATIO_AT_Q0 = -3.0

# Natural zenith sky luminance the atlas is relative to: 22.0 mag/arcsec^2,
# with L[cd/m^2] = 10.8e4 * 10^(-0.4 m) (Garstang 1986; Cinzano et al. 2001).
NATURAL_MCD = 10.8e4 * 10 ** (-0.4 * 22.0) * 1000.0

# (id, latitude, longitude) of sites written to the reference fixture.
SITES = [
    ("taipei_main_station", 25.0478, 121.5170),
    ("hong_kong_mong_kok", 22.3193, 114.1694),
    ("hehuanshan_dark_sky_park", 24.1440, 121.2730),
    ("lulin_observatory", 23.4686, 120.8736),
    ("mauna_kea_summit", 19.8207, -155.4681),
    ("cerro_paranal", -24.6275, -70.4044),
    ("pacific_ocean", 0.0, -140.0),
    ("fiji_taveuni_antimeridian", -16.80, 179.99),
]


def fetch() -> pathlib.Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / ZIP_NAME
    if not path.exists():
        print(f"downloading {ZIP_URL} (650 MB)")
        tmp = path.with_suffix(".part")
        with urllib.request.urlopen(ZIP_URL, timeout=600) as resp, tmp.open("wb") as out:
            while chunk := resp.read(1 << 20):
                out.write(chunk)
        tmp.replace(path)
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 24):
            h.update(chunk)
    digest = h.hexdigest()
    if ZIP_SHA256 is not None and digest != ZIP_SHA256:
        sys.exit(f"{ZIP_NAME}: sha256 {digest} != pinned {ZIP_SHA256}")
    print(f"{ZIP_NAME} sha256 {digest}")
    tif = CACHE / TIF_NAME
    if not tif.exists():
        print(f"extracting {TIF_NAME}")
        with zipfile.ZipFile(path) as z:
            member = next(n for n in z.namelist() if n.endswith(TIF_NAME))
            tmp = tif.with_suffix(".part")
            with z.open(member) as src, tmp.open("wb") as out:
                while chunk := src.read(1 << 24):
                    out.write(chunk)
            tmp.replace(tif)
    return tif


# --- minimal GeoTIFF reader (uncompressed float32 strips, classic or BigTIFF) ---

TYPE_SIZES = {1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 6: 1, 7: 1, 8: 2, 9: 4, 10: 8, 11: 4, 12: 8, 16: 8, 17: 8, 18: 8}
TYPE_FORMATS = {1: "B", 3: "H", 4: "I", 8: "h", 9: "i", 11: "f", 12: "d", 16: "Q", 17: "q"}


def read_tags(f) -> tuple[str, dict[int, list]]:
    order = {b"II": "<", b"MM": ">"}[f.read(2)]
    magic = struct.unpack(order + "H", f.read(2))[0]
    if magic == 42:
        ifd = struct.unpack(order + "I", f.read(4))[0]
        count_fmt, entry_fmt, inline = "H", "HHII", 4
    elif magic == 43:
        f.read(4)
        ifd = struct.unpack(order + "Q", f.read(8))[0]
        count_fmt, entry_fmt, inline = "Q", "HHQQ", 8
    else:
        sys.exit(f"not a TIFF (magic {magic})")
    f.seek(ifd)
    (n,) = struct.unpack(order + count_fmt, f.read(struct.calcsize(count_fmt)))
    raw = [struct.unpack(order + entry_fmt, f.read(struct.calcsize(entry_fmt))) for _ in range(n)]
    tags: dict[int, list] = {}
    for tag, typ, count, value in raw:
        size = TYPE_SIZES[typ] * count
        if size <= inline:
            data = struct.pack(order + ("I" if inline == 4 else "Q"), value)[:size]
        else:
            f.seek(value)
            data = f.read(size)
        if typ == 2:
            tags[tag] = [data.rstrip(b"\0").decode("ascii", "replace")]
        else:
            tags[tag] = list(struct.unpack(order + TYPE_FORMATS[typ] * count, data))
    return order, tags


class Atlas:
    """Row access to an uncompressed, tiled, single-band float32 GeoTIFF.

    World_Atlas_2015.tif is 43200 x 17406 pixels in 128 x 128 tiles,
    PixelIsArea, west edge 180°W, north edge 85°03'15" (85 + 6.5/120 degrees,
    i.e. its rows sit half a pixel off the 1/120 degree lines; columns do not).
    """

    def __init__(self, path: pathlib.Path):
        with path.open("rb") as f:
            order, t = read_tags(f)
        self.width, self.height = t[256][0], t[257][0]
        if t.get(259, [1])[0] != 1 or t[258][0] != 32 or t.get(339, [1])[0] != 3 or t.get(277, [1])[0] != 1:
            sys.exit("expected an uncompressed single-band float32 GeoTIFF")
        if 322 not in t:
            sys.exit("expected a tiled TIFF")
        self.tw, self.th = t[322][0], t[323][0]
        self.across = -(-self.width // self.tw)
        down = -(-self.height // self.th)
        self.offsets = t[324]
        if len(self.offsets) != self.across * down or any(c != self.tw * self.th * 4 for c in t[325]):
            sys.exit("unexpected tile layout")
        # GeoKey 1025 (GTRasterTypeGeoKey) must be 1 = PixelIsArea: the tie
        # point is the outer corner of the first pixel.
        keys = t[34735]
        raster_type = {keys[i]: keys[i + 3] for i in range(4, len(keys), 4)}.get(1025)
        if raster_type != 1:
            sys.exit(f"expected PixelIsArea, got raster type {raster_type}")
        dx, dy = t[33550][0], t[33550][1]
        # The file stores 1/120 rounded to 0.00833333; use the exact value or
        # the error adds up to ~0.5 pixel across the globe.
        if not (math.isclose(dx, 1 / 120, rel_tol=1e-5) and math.isclose(dy, 1 / 120, rel_tol=1e-5)):
            sys.exit(f"expected 30 arcsecond pixels, got {dx} x {dy}")
        self.pixel = 1 / 120
        _, _, _, self.west, self.north, _ = t[33922][:6]
        if not math.isclose(self.west, -180.0, abs_tol=1e-6) or self.width * self.pixel != 360:
            sys.exit(f"atlas does not span 180°W..180°E (west {self.west}, width {self.width})")
        self.dtype = np.dtype(order + "f4")
        self.raw = np.memmap(path, dtype=np.uint8, mode="r")  # tile offsets are not 4-byte aligned
        self._band: tuple[int, np.ndarray] | None = None
        print(f"atlas {self.width}x{self.height}, west {self.west}, north {self.north}, "
              f"nodata {t.get(42113, [None])[0]}")

    def _tile_band(self, k: int) -> np.ndarray:
        if self._band is None or self._band[0] != k:
            tiles = []
            for i in range(self.across):
                start = self.offsets[k * self.across + i]
                data = np.frombuffer(self.raw[start:start + self.tw * self.th * 4].tobytes(), dtype=self.dtype)
                tiles.append(data.reshape(self.th, self.tw))
            self._band = (k, np.hstack(tiles)[:, :self.width])
        return self._band[1]

    def rows(self, r0: int, r1: int) -> np.ndarray:
        """Pixel rows r0..r1-1 (from the north) as float64; nodata and negatives become 0."""
        parts = []
        r = r0
        while r < r1:
            k = r // self.th
            stop = min(r1, (k + 1) * self.th)
            parts.append(self._tile_band(k)[r - k * self.th:stop - k * self.th])
            r = stop
        out = np.vstack(parts).astype(np.float64)
        return np.where(np.isfinite(out) & (out > 0), out, 0.0)

    def row_center_lat(self, r: int) -> float:
        return self.north - (r + 0.5) * self.pixel

    def pixel_at(self, lat: float, lon: float) -> float:
        r = math.floor((self.north - lat) / self.pixel)
        c = math.floor((lon - self.west) / self.pixel) % self.width
        return float(self.rows(r, r + 1)[0, c])


def quantize(ratio: np.ndarray) -> np.ndarray:
    with np.errstate(divide="ignore", invalid="ignore"):
        q = np.rint(Q_PER_DEX * (np.log10(ratio) - LOG_RATIO_AT_Q0))
    q = np.where(np.isfinite(q), q, 0)
    q = np.where(ratio >= 10 ** LOG_RATIO_AT_Q0, np.clip(q, 1, 255), 0)
    return q.astype(np.uint8)


def dequantize(q: int) -> float:
    return 0.0 if q == 0 else 10 ** (q / Q_PER_DEX + LOG_RATIO_AT_Q0)


def cell_row(lat: float, lat_south: int) -> int:
    # The epsilon puts a latitude lying exactly on a cell edge (as every 6th
    # atlas row centre does) into the cell north of it, as the app's floor() would.
    return math.floor((lat - lat_south) * CELLS_PER_DEGREE + 1e-9)


def reduce(atlas: Atlas) -> tuple[np.ndarray, int, int]:
    """Median-reduces the atlas to the output grid; returns (q[row from south], lat_south, lat_north).

    Atlas pixels go to the cell containing their centre. Because the atlas rows
    are offset half a pixel, a cell's 6 pixel rows reach 1/240° (~460 m) past
    its northern edge; that is below what the cells can resolve anyway.
    """
    block = round(1 / CELLS_PER_DEGREE / atlas.pixel)
    south = atlas.north - atlas.height * atlas.pixel
    lat_north = math.ceil(atlas.north / TILE_DEGREES) * TILE_DEGREES
    lat_south = math.floor(south / TILE_DEGREES) * TILE_DEGREES
    rows = (lat_north - lat_south) * CELLS_PER_DEGREE
    cols = 360 * CELLS_PER_DEGREE
    q = np.zeros((rows, cols), dtype=np.uint8)  # rows outside the atlas: no glow
    r = 0
    while r < atlas.height:
        cr = cell_row(atlas.row_center_lat(r), lat_south)
        end = r + 1
        while end < atlas.height and cell_row(atlas.row_center_lat(end), lat_south) == cr:
            end += 1
        band = atlas.rows(r, end)
        n = end - r
        cells = band.reshape(n, cols, block).transpose(1, 0, 2).reshape(cols, n * block)
        q[cr] = quantize(np.median(cells, axis=1) / NATURAL_MCD)
        if cr % 200 == 0:
            print(f"  cell row {cr} ({n} atlas rows)")
        r = end
    return q, lat_south, lat_north


def encode(q: np.ndarray, lat_south: int, lat_north: int) -> bytes:
    n = TILE_DEGREES * CELLS_PER_DEGREE
    tile_rows, tile_cols = q.shape[0] // n, q.shape[1] // n
    payloads = []
    for tr in range(tile_rows):
        for tc in range(tile_cols):
            tile = q[tr * n:(tr + 1) * n, tc * n:(tc + 1) * n]
            payloads.append(b"" if not tile.any() else zlib.compress(np.ascontiguousarray(tile).tobytes(), 9))
    count = len(payloads)
    header = struct.pack(
        "<4sHHHhhHffI", b"SNSG", FORMAT_VERSION, CELLS_PER_DEGREE, TILE_DEGREES,
        lat_south, lat_north, 0, Q_PER_DEX, LOG_RATIO_AT_Q0, count,
    )
    offsets = [len(header) + 4 * (count + 1)]
    for p in payloads:
        offsets.append(offsets[-1] + len(p))
    return header + struct.pack(f"<{count + 1}I", *offsets) + b"".join(payloads)


def reference(atlas: Atlas, q: np.ndarray, lat_south: int) -> list[dict]:
    out = []
    for site, lat, lon in SITES:
        px = atlas.pixel_at(lat, lon)
        cell = int(q[cell_row(lat, lat_south), math.floor((lon + 180) * CELLS_PER_DEGREE) % q.shape[1]])
        out.append({
            "site": site, "lat": lat, "lon": lon,
            "atlasMcd": round(px, 6),
            "atlasRatio": round(px / NATURAL_MCD, 6),
            "cellQ": cell,
            "cellRatio": round(dequantize(cell), 6),
        })
    return out


def main() -> None:
    tif = fetch()
    atlas = Atlas(tif)
    q, lat_south, lat_north = reduce(atlas)
    data = encode(q, lat_south, lat_north)
    OUT_BIN.write_bytes(data)
    print(f"wrote {OUT_BIN.relative_to(ROOT)}: {len(data)} bytes, grid {lat_south}..{lat_north}, "
          f"sha256 {hashlib.sha256(data).hexdigest()[:16]}")
    ref = {
        "source": "Falchi et al. 2016, doi:10.5880/GFZ.1.4.2016.001",
        "naturalMcd": NATURAL_MCD,
        "cellsPerDegree": CELLS_PER_DEGREE,
        "sites": reference(atlas, q, lat_south),
    }
    OUT_REF.write_text(json.dumps(ref, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    for s in ref["sites"]:
        print(f"  {s['site']:28} atlas r={s['atlasRatio']:9.3f}  cell r={s['cellRatio']:9.3f}")


if __name__ == "__main__":
    main()
