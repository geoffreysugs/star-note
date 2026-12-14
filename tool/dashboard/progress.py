"""開發進度（只讀）：把 docs/TASKS.md 的任務依代號分成階段，並對上 docs/DEVLOG.md 的紀錄。

使用者要看「開發過程的進度，詳細一點」：每個任務的狀態、完成日期、當時做了什麼（DEVLOG 原文），
以及每天的工作紀錄與 commit 數。TASKS.md 裡支線完成的任務（例如 T1.1、T1.6 在「支線 data」段落）
依代號歸回所屬階段，不會因為寫在別的標題底下就漏掉。
"""

from __future__ import annotations

import re
import subprocess
from collections import Counter
from pathlib import Path

TASK_RX = re.compile(r"^(\s*)-\s\[( |~|x|!)\]\s*(.*)$")
PARENT_RX = re.compile(r"^-\s+(T\d\.\d+)\s+(.*)$")  # 「- T1.3 地點（拆成以下子任務）」這種沒有勾選框的上層
DETAIL_RX = re.compile(r"^\s{2,}-\s(?!\[)(.*)$")
CODE_RX = re.compile(r"(T\d\.\d+[a-z]?|T[CD]\.\d+)")
RANGE_RX = re.compile(r"(T\d)\.(\d+)\s*[–~-]\s*T\d\.(\d+)")
ENTRY_RX = re.compile(r"^##\s+(\d{4}-\d\d-\d\d)\s*[—–-]+\s*(.*)$")

# 代號前綴 → 階段（順序就是頁面上的順序）
GROUPS = [
    ("T0", "P0", "技術驗證"),
    ("T1", "P1", "核心清單 v0.5"),
    ("T2", "P2", "v1.0"),
    ("T3", "P3", "帳號與同步 v1.1"),
    ("T4", "P4", "AI 與手機強化 v1.2"),
    ("T5", "P5", "豐富化 v1.3+"),
    ("TC", "教學", "教學中心內容"),
    ("TD", "工具", "開發工具"),
]


def code_key(code: str) -> tuple:
    m = re.match(r"T(\w)\.(\d+)([a-z]?)", code)
    return (m.group(1), int(m.group(2)), m.group(3)) if m else (code, 0, "")


def devlog_entries(text: str) -> list[dict]:
    entries, cur = [], None
    for line in text.splitlines():
        h = ENTRY_RX.match(line)
        if h:
            cur = {"date": h.group(1), "title": h.group(2).strip(), "body": []}
            entries.append(cur)
            continue
        if cur is not None:
            cur["body"].append(line)
    for i, e in enumerate(entries):
        e["id"] = i
        e["body"] = "\n".join(e["body"]).strip()[:5000]
        codes = set(CODE_RX.findall(e["title"]))
        for m in RANGE_RX.finditer(e["title"]):
            for n in range(int(m.group(2)), int(m.group(3)) + 1):
                codes.add(f"{m.group(1)}.{n}")
        e["codes"] = sorted(codes, key=code_key)
        t = e["title"]
        e["kind"] = ("任務" if codes else "審查" if "審查" in t else "除錯" if "除錯" in t else "流程")
    return entries


def parse_tasks(text: str) -> tuple[list[dict], list[dict]]:
    """回傳（任務清單, 還沒拆任務的後續階段）。"""
    items, future = [], []
    sub, parent = "", None
    for line in text.splitlines():
        h2 = re.match(r"^##\s+(.*)$", line)
        if h2:
            sub, parent = "", None
            name = h2.group(1).strip()
            fm = re.match(r"^(P[2-9](?:\s*v[\d.]+\+?)?(?:\s*·\s*P\d\s*v[\d.]+\+?)*)\s*(.*)$", name)
            if fm and re.match(r"^P[2-9]", name):
                future.append({"name": name})
            continue
        h3 = re.match(r"^###\s+(.*)$", line)
        if h3:
            sub = h3.group(1).strip()
            continue
        p = PARENT_RX.match(line)
        if p:
            parent = {"code": p.group(1), "title": re.sub(r"（.*$", "", p.group(2)).strip()}
            continue
        m = TASK_RX.match(line)
        if m:
            indent, mark, body = len(m.group(1)), m.group(2), m.group(3).strip()
            if indent == 0:
                parent = None
            cm = CODE_RX.match(body)
            code = cm.group(1) if cm else ""
            rest = body[len(code):].strip() if code else body
            lane = re.search(r"〔支線:(\w+)〕", rest)
            tags = re.findall(r"〔([^〕:]+)〕", rest)
            important = "[important]" in rest
            clean = re.sub(r"〔[^〕]*〕|\[important\]", "", rest).strip()
            title = re.sub(r"（.*$", "", clean).strip() or clean
            note = clean[len(title):].strip()
            if note.startswith("（") and note.endswith("）"):
                note = note[1:-1]
            if "：" in title and len(title) > 16:  # 「資料預處理：OpenNGC → …」→ 標題只留冒號前
                title, more = title.split("：", 1)
                note = (more + ("；" + note if note else "")).strip()
            items.append({
                "code": code, "mark": mark, "title": title, "note": note, "full": body,
                "lane": lane.group(1) if lane else "", "tags": tags, "important": important,
                "section": sub, "parent": parent if indent > 0 else None, "details": [],
            })
            continue
        d = DETAIL_RX.match(line)
        if d and items:
            items[-1]["details"].append(d.group(1).strip())
    return items, future


def git_log(root: Path) -> list[tuple[str, str, str]]:
    """（日期, hash, 標題），新的在前。"""
    try:
        out = subprocess.run(["git", "log", "--format=%ad%x09%h%x09%s", "--date=short"], cwd=root, capture_output=True,
                             timeout=20, creationflags=0x08000000 if hasattr(subprocess, "CREATE_NO_WINDOW") else 0
                             ).stdout.decode("utf-8", "replace")
    except (OSError, subprocess.SubprocessError):
        return []
    return [tuple(l.split("\t", 2)) for l in out.splitlines() if l.count("\t") >= 2]


def progress(root: Path, read_text) -> dict:
    items, future = parse_tasks(read_text(root / "docs" / "TASKS.md"))
    # 已經拆出任務的階段（例如 P2 → T2.x）不再列在「之後的階段」
    split = {it["code"][:2] for it in items}
    future = [f for f in future if "T" + f["name"][1:2] not in split]
    entries = devlog_entries(read_text(root / "docs" / "DEVLOG.md"))
    by_code: dict[str, list[int]] = {}
    for e in entries:
        for c in e["codes"]:
            by_code.setdefault(c, []).append(e["id"])
    log = git_log(root)
    commits_of: dict[str, list[dict]] = {}
    for date, h, subj in log:
        for c in set(CODE_RX.findall(subj)):
            commits_of.setdefault(c, []).append({"date": date, "hash": h, "subject": subj})
    for it in items:
        ids = by_code.get(it["code"], [])
        it["log"] = ids
        it["commits"] = commits_of.get(it["code"], [])[:8]
        # DEVLOG 新的在上面，最早那筆就是完成日；沒有 DEVLOG 就看 commit 標題
        if it["mark"] == "x":
            it["date"] = entries[ids[-1]]["date"] if ids else (it["commits"][-1]["date"] if it["commits"] else "")
        else:
            it["date"] = ""

    groups = []
    for prefix, label, name in GROUPS:
        g_items = [it for it in items if it["code"].startswith(prefix)]
        if not g_items:
            continue
        g_items.sort(key=lambda it: code_key(it["code"]))
        dates = sorted(it["date"] for it in g_items if it["date"])
        groups.append({
            "id": prefix, "label": label, "name": name, "items": g_items,
            "total": len(g_items),
            "done": sum(it["mark"] == "x" for it in g_items),
            "doing": sum(it["mark"] == "~" for it in g_items),
            "blocked": sum(it["mark"] == "!" for it in g_items),
            "first": dates[0] if dates else "", "last": dates[-1] if dates else "",
        })
    others = [it for it in items if not any(it["code"].startswith(p) for p, _, _ in GROUPS)]
    if others:
        groups.append({"id": "X", "label": "其他", "name": "其他", "items": others, "total": len(others),
                       "done": sum(it["mark"] == "x" for it in others), "doing": 0, "blocked": 0, "first": "", "last": ""})

    commits = Counter(d for d, _, _ in log)
    started = min(commits) if commits else ""
    entry_days = Counter(e["date"] for e in entries)
    done_days = Counter(it["date"] for it in items if it["date"])
    days = sorted(set(commits) | set(entry_days), reverse=True)
    return {
        "groups": groups,
        "future": future,
        "entries": entries,
        "days": [{"date": d, "commits": commits.get(d, 0), "entries": entry_days.get(d, 0),
                  "done": done_days.get(d, 0)} for d in days],
        "started": started,
        "totals": {"total": len(items), "done": sum(it["mark"] == "x" for it in items),
                   "doing": sum(it["mark"] == "~" for it in items), "blocked": sum(it["mark"] == "!" for it in items),
                   "commits": sum(commits.values())},
    }
