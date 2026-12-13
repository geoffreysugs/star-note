"""桌機健康狀態（只讀）：CPU、記憶體、磁碟、GPU、開機時間、SSD 健康、吃資源最多的程式。

使用者擔心這台舊桌機 24 小時跑會壞，所以每 30 秒取樣一次，記憶體裡保留 24 小時，
並每 5 分鐘寫一行到 logs/autopilot/machine.jsonl（重開伺服器後歷史還在）。
只用 Python 標準函式庫；Windows 專用的數值用 ctypes 取得，GPU 用 nvidia-smi。
CPU 溫度需要系統管理員權限（MSAcpi_ThermalZoneTemperature），讀不到就照實顯示。
"""

from __future__ import annotations

import ctypes
import csv
import datetime as dt
import io
import json
import os
import shutil
import subprocess
import threading
import time
from collections import deque
from pathlib import Path

NO_WINDOW = 0x08000000 if os.name == "nt" else 0
SAMPLE_SEC = 30
KEEP = 24 * 3600 // SAMPLE_SEC
PERSIST_EVERY = 300

# 超過這些值就在頁面上標示（附文字，不只靠顏色）
LIMITS = {
    "ram_pct": (85, 95),     # 注意 / 危險
    "disk_free_pct": (15, 8),  # 剩餘低於
    "gpu_temp": (80, 90),
}


class _FILETIME(ctypes.Structure):
    _fields_ = [("lo", ctypes.c_uint32), ("hi", ctypes.c_uint32)]


class _MEMSTAT(ctypes.Structure):
    _fields_ = [("dwLength", ctypes.c_uint32), ("dwMemoryLoad", ctypes.c_uint32),
                ("ullTotalPhys", ctypes.c_uint64), ("ullAvailPhys", ctypes.c_uint64),
                ("ullTotalPageFile", ctypes.c_uint64), ("ullAvailPageFile", ctypes.c_uint64),
                ("ullTotalVirtual", ctypes.c_uint64), ("ullAvailVirtual", ctypes.c_uint64),
                ("ullAvailExtendedVirtual", ctypes.c_uint64)]


def _ft(f: _FILETIME) -> int:
    return (f.hi << 32) | f.lo


def _run(args: list[str], timeout: float = 15) -> str:
    exe = shutil.which(args[0])
    if not exe:
        return ""
    try:
        return subprocess.run([exe, *args[1:]], capture_output=True, timeout=timeout,
                              creationflags=NO_WINDOW).stdout.decode("utf-8", errors="replace")
    except (OSError, subprocess.SubprocessError):
        return ""


class Machine:
    def __init__(self, root: Path) -> None:
        self.root = root
        self.log = root / "logs" / "autopilot" / "machine.jsonl"
        self.samples: deque[dict] = deque(maxlen=KEEP)
        self.lock = threading.Lock()
        self._prev_cpu: tuple[int, int, int] | None = None
        self._last_persist = 0.0
        self.static: dict = {}
        self.slow: dict = {"disks": [], "top": [], "cpu_temp": None, "cpu_temp_note": "", "at": 0.0}
        self._load_history()

    # ---------- 取樣 ----------
    def _cpu_pct(self) -> float | None:
        if os.name != "nt":
            return None
        idle, kern, user = _FILETIME(), _FILETIME(), _FILETIME()
        if not ctypes.windll.kernel32.GetSystemTimes(ctypes.byref(idle), ctypes.byref(kern), ctypes.byref(user)):
            return None
        cur = (_ft(idle), _ft(kern), _ft(user))
        prev, self._prev_cpu = self._prev_cpu, cur
        if not prev:
            return None
        d_idle, d_total = cur[0] - prev[0], (cur[1] - prev[1]) + (cur[2] - prev[2])  # kernel 已含 idle
        return round(100.0 * (1 - d_idle / d_total), 1) if d_total > 0 else None

    @staticmethod
    def _mem() -> dict:
        if os.name != "nt":
            return {}
        m = _MEMSTAT()
        m.dwLength = ctypes.sizeof(_MEMSTAT)
        ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
        total, avail = m.ullTotalPhys, m.ullAvailPhys
        return {"ram_total_gb": round(total / 2**30, 1), "ram_used_gb": round((total - avail) / 2**30, 1),
                "ram_pct": round(100 * (total - avail) / total, 1)}

    @staticmethod
    def _gpu() -> dict:
        out = _run(["nvidia-smi", "--query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.total,fan.speed,power.draw",
                    "--format=csv,noheader,nounits"])
        parts = [p.strip() for p in out.strip().split(",")] if out.strip() else []
        if len(parts) < 7:
            return {}

        def num(s: str) -> float | None:
            try:
                return float(s)
            except ValueError:
                return None
        return {"gpu_name": parts[0], "gpu_temp": num(parts[1]), "gpu_util": num(parts[2]),
                "gpu_mem_used": num(parts[3]), "gpu_mem_total": num(parts[4]),
                "gpu_fan": num(parts[5]), "gpu_power": num(parts[6])}

    def _disk(self) -> dict:
        try:
            u = shutil.disk_usage(self.root.anchor or "C:\\")
        except OSError:
            return {}
        return {"disk_total_gb": round(u.total / 2**30), "disk_free_gb": round(u.free / 2**30, 1),
                "disk_free_pct": round(100 * u.free / u.total, 1)}

    def _slow_refresh(self) -> None:
        """每 5 分鐘：SSD 健康、CPU 溫度（多半讀不到）、吃資源最多的程式。"""
        ps = ("Get-PhysicalDisk | Select-Object FriendlyName,MediaType,HealthStatus,OperationalStatus,Size "
              "| ConvertTo-Json -Compress")
        disks = []
        try:
            raw = json.loads(_run(["powershell", "-NoProfile", "-Command", ps], timeout=30) or "[]")
            for d in raw if isinstance(raw, list) else [raw]:
                disks.append({"name": d.get("FriendlyName"), "type": str(d.get("MediaType")),
                              "health": str(d.get("HealthStatus")), "status": str(d.get("OperationalStatus")),
                              "size_gb": round((d.get("Size") or 0) / 1e9)})
        except ValueError:
            pass
        temp, note = None, ""
        t = _run(["powershell", "-NoProfile", "-Command",
                  "try { (Get-CimInstance -Namespace root/wmi MSAcpi_ThermalZoneTemperature -ErrorAction Stop | "
                  "Select-Object -First 1).CurrentTemperature } catch { 'denied' }"], timeout=30).strip()
        if t.isdigit():
            temp = round(int(t) / 10 - 273.15, 1)
        else:
            note = "Windows 需要系統管理員權限才能讀 CPU 溫度，目前讀不到；可先看 GPU 溫度與 CPU 使用率。"
        top = []
        out = _run(["tasklist", "/FO", "CSV", "/NH"], timeout=20)
        agg: dict[str, list[float]] = {}
        for row in csv.reader(io.StringIO(out)):
            if len(row) < 5:
                continue
            mem = float("".join(ch for ch in row[4] if ch.isdigit()) or 0) / 1024  # KB → MB
            a = agg.setdefault(row[0], [0.0, 0])
            a[0] += mem
            a[1] += 1
        for name, (mb, n) in sorted(agg.items(), key=lambda kv: -kv[1][0])[:8]:
            top.append({"name": name, "mb": round(mb), "count": n})
        self.slow = {"disks": disks, "top": top, "cpu_temp": temp, "cpu_temp_note": note, "at": time.time()}

    def sample(self) -> None:
        s = {"t": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S"), "cpu": self._cpu_pct()}
        s.update(self._mem())
        s.update(self._disk())
        g = self._gpu()
        s.update({k: g.get(k) for k in ("gpu_temp", "gpu_util", "gpu_mem_used", "gpu_fan", "gpu_power")})
        if g and not self.static.get("gpu_name"):
            self.static["gpu_name"] = g.get("gpu_name")
            self.static["gpu_mem_total"] = g.get("gpu_mem_total")
        with self.lock:
            self.samples.append(s)
        if time.time() - self._last_persist >= PERSIST_EVERY:
            self._last_persist = time.time()
            try:
                self.log.parent.mkdir(parents=True, exist_ok=True)
                with self.log.open("a", encoding="utf-8") as f:
                    f.write(json.dumps(s, ensure_ascii=False) + "\n")
            except OSError:
                pass

    def _load_history(self) -> None:
        cutoff = (dt.datetime.now() - dt.timedelta(hours=24)).strftime("%Y-%m-%dT%H:%M:%S")
        try:
            lines = self.log.read_text(encoding="utf-8").splitlines()[-400:]
        except OSError:
            return
        for line in lines:
            try:
                s = json.loads(line)
            except ValueError:
                continue
            if s.get("t", "") >= cutoff:
                self.samples.append(s)

    def loop(self) -> None:
        self._cpu_pct()  # 第一次只建立基準
        next_slow = 0.0
        while True:
            try:
                if time.time() >= next_slow:
                    self._slow_refresh()
                    next_slow = time.time() + 300
                self.sample()
            except Exception:  # 取樣失敗不能讓整個網頁伺服器掛掉
                pass
            time.sleep(SAMPLE_SEC)

    def start(self) -> None:
        threading.Thread(target=self.loop, daemon=True).start()

    # ---------- 給網頁 ----------
    def snapshot(self) -> dict:
        with self.lock:
            hist = list(self.samples)
        latest = hist[-1] if hist else {}
        if len(hist) > 360:  # 手機每次都要下載，24 小時抽樣成最多 360 點（最後一點一定保留）
            step = len(hist) / 360
            hist = [hist[int(i * step)] for i in range(360)] + [latest]
        boot = None
        if os.name == "nt":
            f = ctypes.windll.kernel32.GetTickCount64
            f.restype = ctypes.c_uint64
            ms = int(f())
            boot = (dt.datetime.now() - dt.timedelta(milliseconds=ms)).strftime("%Y-%m-%d %H:%M")
        cpu_name = ""
        if os.name == "nt":
            cpu_name = os.environ.get("PROCESSOR_IDENTIFIER", "")
        return {
            "now": dt.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            "boot": boot,
            "cpu_name": cpu_name,
            "cpu_count": os.cpu_count(),
            "static": self.static,
            "slow": self.slow,
            "limits": LIMITS,
            "latest": latest,
            "history": hist,
            "sample_sec": SAMPLE_SEC,
        }
