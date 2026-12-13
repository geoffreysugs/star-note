"""Star Note 開發狀態網頁（只讀）。

只用 Python 標準函式庫。讀取專案裡的檔案與 git、agy 額度，提供：
  GET /            狀態網頁（tool/dashboard/index.html）
  GET /api/status  目前狀態的 JSON（網頁每幾秒抓一次）

預設只聽 127.0.0.1（只有這台電腦能開）。--lan 會讓同一個區域網路的其他電腦也能看，
但沒有登入保護，只在信任的家用網路使用。

啟動：scripts/start-dashboard.ps1（工作排程，登入時自動啟動，不開視窗）
手動：tool/.venv/Scripts/python tool/dashboard/server.py [--port 8765] [--lan]
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOG_DIR = ROOT / "logs" / "autopilot"
HERE = Path(__file__).resolve().parent
NO_WINDOW = 0x08000000 if os.name == "nt" else 0  # 不要在背景跳出主控台視窗
QUOTA_TTL = 60  # agy 額度每 60 秒重新查一次


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8-sig", errors="replace")
    except OSError:
        return ""


def tail(path: Path, n: int) -> list[str]:
    lines = read_text(path).splitlines()
    return [l for l in lines[-n:] if l.strip()]


def run(args: list[str], timeout: float = 20) -> str:
    exe = shutil.which(args[0])
    if not exe:
        return ""
    try:
        out = subprocess.run(
            [exe, *args[1:]], cwd=ROOT, capture_output=True, timeout=timeout,
            creationflags=NO_WINDOW,
        )
        return out.stdout.decode("utf-8", errors="replace")
    except (OSError, subprocess.SubprocessError):
        return ""


# ---------- 自動接力 ----------
def process_alive(pid: int) -> bool:
    if os.name != "nt":
        try:
            os.kill(pid, 0)
            return True
        except OSError:
            return False
    out = run(["tasklist", "/FI", f"PID eq {pid}", "/FO", "CSV", "/NH"], timeout=10)
    return f'"{pid}"' in out and "powershell" in out.lower()


PHASES = [
    (re.compile(r"agy（dev[^）]*）開始"), "agy 開發中"),
    (re.compile(r"Claude（review）開始"), "Claude 審查中"),
    (re.compile(r"Claude（debug）開始"), "Claude 除錯中"),
    (re.compile(r"檢查 flutter analyze"), "跑 analyze / test 檢查"),
    (re.compile(r"等待到 (\S+ \S+)（(.+)）"), None),
    (re.compile(r"自動接力已停止|立刻停止"), "已停止"),
    (re.compile(r"自動接力啟動"), "剛啟動"),
]


def autopilot_state(log_lines: list[str]) -> dict:
    pid_file = LOG_DIR / "autopilot.pid"
    pid = None
    txt = read_text(pid_file).strip()
    if txt.isdigit() and process_alive(int(txt)):
        pid = int(txt)
    phase, since = "沒有在執行", ""
    if pid:
        phase = "執行中"
        for line in reversed(log_lines):
            m_time = re.match(r"\[(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\]", line)
            for rx, label in PHASES:
                m = rx.search(line)
                if not m:
                    continue
                phase = label if label else f"等待到 {m.group(1)}（{m.group(2)}）"
                since = m_time.group(1)[11:16] if m_time else ""
                break
            else:
                continue
            break
    return {
        "running": bool(pid),
        "pid": pid,
        "phase": phase,
        "since": since,
        "stop_pending": (ROOT / "scripts" / "STOP").exists(),
    }


# ---------- git ----------
def git_state() -> dict:
    head = run(["git", "status", "-sb", "--porcelain"]).splitlines()
    branch_line = head[0] if head else ""
    ahead = re.search(r"ahead (\d+)", branch_line)
    behind = re.search(r"behind (\d+)", branch_line)
    log = run(["git", "log", "-n", "15", "--format=%h%x09%ad%x09%s", "--date=format:%m-%d %H:%M"])
    commits = []
    for line in log.splitlines():
        parts = line.split("\t", 2)
        if len(parts) == 3:
            commits.append({"hash": parts[0], "time": parts[1], "subject": parts[2]})
    return {
        "branch": branch_line.lstrip("# ").split("...")[0],
        "ahead": int(ahead.group(1)) if ahead else 0,
        "behind": int(behind.group(1)) if behind else 0,
        "dirty": max(0, len(head) - 1),
        "commits": commits,
    }


# ---------- 任務 / 審查 / 阻擋 ----------
TASK_RX = re.compile(r"^\s*-\s\[( |~|x|!)\]\s*(.*)$")


def tasks_state() -> dict:
    phases, current = [], None
    doing, nxt = [], None
    for line in read_text(ROOT / "docs" / "TASKS.md").splitlines():
        h = re.match(r"^##\s+(.*)", line)
        if h:
            current = {"name": h.group(1).strip(), "done": 0, "total": 0, "items": []}
            phases.append(current)
            continue
        m = TASK_RX.match(line)
        if not m or current is None:
            continue
        mark, text = m.group(1), m.group(2).strip()
        code = re.match(r"(T[\w.]+|TC\.\d+)", text)
        title = re.sub(r"（.*$", "", text)  # 去掉括號裡的長說明
        current["total"] += 1
        if mark == "x":
            current["done"] += 1
        current["items"].append({"mark": mark, "code": code.group(1) if code else "", "title": title[:90]})
        if mark == "~":
            doing.append(title[:90])
        if mark == " " and nxt is None and "〔支線" not in text:
            nxt = title[:90]
    phases = [p for p in phases if p["total"] > 0]
    return {"phases": phases, "doing": doing, "next": nxt}


def reviews_state() -> dict:
    rev_dir = ROOT / "docs" / "reviews"
    open_items = []
    for f in sorted(rev_dir.glob("*.md")):
        if f.name in ("README.md", "QUEUE.md", "REVIEWER.md", "MILESTONES.md"):
            continue
        t = read_text(f)
        if not re.search(r"(?m)^status:\s*open", t):
            continue
        title = re.search(r"(?m)^#\s+(.*)", t)
        sev = re.findall(r"嚴重度：(高|中|低)", t)
        open_items.append({"file": f.name, "title": title.group(1) if title else f.stem, "severity": sev})
    queue = read_text(rev_dir / "QUEUE.md")
    pending = re.findall(r"(?m)^- \[ \] ([0-9a-f]{7,40})\s*(.*)$", queue)
    return {"open": open_items, "pending": [{"hash": h, "scope": s[:100]} for h, s in pending]}


def blockers_state() -> list[str]:
    out = []
    for line in read_text(ROOT / "docs" / "BLOCKERS.md").splitlines():
        m = re.match(r"^\s*-\s\[ \]\s*(.*)$", line)
        if m:
            out.append(re.sub(r"\*\*", "", m.group(1))[:140])
    return out


# ---------- 額度與用量 ----------
_quota = {"at": 0.0, "data": None}
_quota_lock = threading.Lock()


def agy_quota() -> dict:
    with _quota_lock:
        if _quota["data"] is not None and time.time() - _quota["at"] < QUOTA_TTL:
            return _quota["data"]
    raw = run(["agy", "usage", "--json"], timeout=30)
    groups = []
    try:
        data = json.loads(raw)
        for g in data["command"]["data"]["groups"]:
            buckets = []
            for b in g.get("buckets", []):
                reset = b.get("reset_time")
                if reset:
                    reset = dt.datetime.fromisoformat(reset.replace("Z", "+00:00")).astimezone().strftime("%m-%d %H:%M")
                buckets.append({
                    "window": b.get("window"),
                    "name": "每週" if b.get("window") == "weekly" else "5 小時",
                    "remaining": round(float(b.get("remaining_fraction", 0)) * 100),
                    "reset": reset or "",
                })
            groups.append({"name": g.get("name"), "buckets": buckets})
    except (ValueError, KeyError, TypeError):
        groups = []
    result = {"groups": groups, "checked": dt.datetime.now().strftime("%H:%M:%S"), "ok": bool(groups)}
    with _quota_lock:
        _quota.update(at=time.time(), data=result)
    return result


def agy_model() -> str:
    try:
        p = Path.home() / ".gemini" / "antigravity-cli" / "settings.json"
        return json.loads(read_text(p)).get("model", "")
    except ValueError:
        return ""


def runs_state() -> dict:
    today = dt.date.today().isoformat()
    runs = []
    for line in read_text(LOG_DIR / "runs.jsonl").splitlines():
        try:
            runs.append(json.loads(line))
        except ValueError:
            continue
    todays = [r for r in runs if str(r.get("time", "")).startswith(today)]
    totals: dict[str, dict] = {}
    for r in todays:
        t = totals.setdefault(r.get("agent", "?"), {"runs": 0, "ok": 0, "tokens": 0, "seconds": 0, "commits": 0})
        t["runs"] += 1
        t["ok"] += 1 if r.get("ok") else 0
        t["tokens"] += int(r.get("tokens") or 0)
        t["seconds"] += int(r.get("seconds") or 0)
        t["commits"] += 1 if r.get("committed") else 0
    return {"recent": runs[-15:][::-1], "today": totals}


def live_state() -> list[dict]:
    out = []
    for line in tail(LOG_DIR / "live.log", 150):
        parts = line.split("\t", 2)
        if len(parts) == 3:
            out.append({"time": parts[0], "kind": parts[1], "text": parts[2]})
    return out


def status() -> dict:
    log_lines = tail(LOG_DIR / "autopilot.log", 150)
    return {
        "now": dt.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "autopilot": autopilot_state(log_lines),
        "log": log_lines[-80:],
        "live": live_state(),
        "git": git_state(),
        "tasks": tasks_state(),
        "reviews": reviews_state(),
        "blockers": blockers_state(),
        "quota": agy_quota(),
        "models": {"agy": agy_model(), "claude": "Claude Code 預設模型（Opus 5.5）"},
        "runs": runs_state(),
    }


class Handler(BaseHTTPRequestHandler):
    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:  # noqa: N802 (http.server API)
        path = self.path.split("?", 1)[0]
        if path in ("/", "/index.html"):
            self._send(200, (HERE / "index.html").read_bytes(), "text/html; charset=utf-8")
        elif path == "/api/status":
            try:
                body = json.dumps(status(), ensure_ascii=False).encode("utf-8")
                self._send(200, body, "application/json; charset=utf-8")
            except Exception as e:  # 任何錯誤都回報給網頁，不讓伺服器掛掉
                self._send(500, json.dumps({"error": str(e)}).encode("utf-8"), "application/json")
        elif path == "/api/ping":
            self._send(200, b'{"ok":true}', "application/json")
        else:
            self._send(404, b"not found", "text/plain")

    def log_message(self, *args) -> None:  # 不輸出存取紀錄
        pass


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--lan", action="store_true", help="讓區域網路內的其他電腦也能開（沒有登入保護）")
    args = ap.parse_args()
    host = "0.0.0.0" if args.lan else "127.0.0.1"
    ThreadingHTTPServer((host, args.port), Handler).serve_forever()


if __name__ == "__main__":
    main()
