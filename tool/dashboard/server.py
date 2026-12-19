"""Star Note 開發狀態網頁（只讀）。

只用 Python 標準函式庫。讀取專案裡的檔案與 git、agy 額度，提供：
  GET /             狀態網頁（tool/dashboard/index.html）
  GET /api/status   目前狀態的 JSON（網頁每幾秒抓一次，含白話事件、總結與看門狗檢查）
  GET /api/progress 開發進度與歷程（任務依階段、DEVLOG、每日 commit）
  GET /machine      電腦健康狀態頁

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
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[2]
LOG_DIR = ROOT / "logs" / "autopilot"
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from machine import Machine  # noqa: E402  電腦健康狀態（另開的 /machine 頁）
from progress import progress  # noqa: E402  開發進度與歷程

MACHINE = Machine(ROOT)
NO_WINDOW = 0x08000000 if os.name == "nt" else 0  # 不要在背景跳出主控台視窗
QUOTA_TTL = 60  # agy 額度每 60 秒重新查一次
WATCHDOG_OVERDUE_MIN = 15  # 超過 next_check 幾分鐘沒新紀錄視為看門狗沒在跑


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


def parse_iso_local(text: str) -> dt.datetime | None:
    """解析 ISO 時間字串為本機無時區 datetime，避免 aware / naive 比較失敗。"""
    s = (text or "").strip()
    if not s:
        return None
    try:
        parsed = dt.datetime.fromisoformat(s.replace("Z", "+00:00"))
    except ValueError:
        return None
    if parsed.tzinfo is not None:
        parsed = parsed.astimezone().replace(tzinfo=None)
    return parsed


# ---------- 模組名稱與路徑白話化 ----------
_modules_cache: dict[str, object] = {"mtime": None, "data": {}}


def load_modules(path: Path | None = None) -> dict[str, str]:
    """讀取 modules.json（key → 冒號前的中文模組短名）。"""
    target = path or (HERE / "modules.json")
    if path is None:
        mtime = target.stat().st_mtime if target.exists() else -1.0
        if _modules_cache["mtime"] == mtime:
            return dict(_modules_cache["data"])  # type: ignore[arg-type]
    raw_txt = read_text(target)
    out: dict[str, str] = {}
    if raw_txt:
        try:
            obj = json.loads(raw_txt)
            if isinstance(obj, dict):
                for k, v in obj.items():
                    if not k.startswith("_") and isinstance(v, str) and v.strip():
                        short = re.split(r"[：:]", v, maxsplit=1)[0].strip()
                        out[k.strip("/")] = short
        except ValueError:
            out = {}
    if path is None:
        _modules_cache["mtime"] = target.stat().st_mtime if target.exists() else -1.0
        _modules_cache["data"] = out
    return out


def _root_prefixes(root: Path) -> list[str]:
    norm = str(root).replace("\\", "/").rstrip("/")
    prefixes = [norm]
    if "/.lanes/" in norm:
        prefixes.append(norm.split("/.lanes/", 1)[0])
    # 長的先比對，確保先剝掉 worktree 再剝主目錄
    return sorted(set(p for p in prefixes if p), key=len, reverse=True)


def clean_path(raw: str, root: Path = ROOT) -> str:
    """把檔案路徑去掉專案根目錄與 .lanes/<名稱>/，統一成正斜線相對路徑。"""
    p = (raw or "").strip().strip("\"'")
    if not p:
        return ""
    if p.startswith("file:///"):
        p = unquote(p[len("file:///"):])
    p = re.sub(r"#L\d+(?:-L?\d+)?$", "", p)
    p = p.replace("\\", "/")
    for pref in _root_prefixes(root):
        if p.lower() == pref.lower():
            return "."
        if p.lower().startswith(pref.lower() + "/"):
            p = p[len(pref) + 1:]
            break
    # 無論根目錄在哪台機器，只要路徑含 .lanes/<名稱>/ 就一併剝除
    p = re.sub(r"^(?:.*?/)?\.lanes/[^/]+/", "", p, flags=re.I)
    p = re.sub(r"^\./+", "", p)
    return p.strip("/") if p != "." else "."


def clean_text_paths(text: str, root: Path = ROOT) -> str:
    """把任意指令或錯誤訊息裡夾帶的專案根目錄與 .lanes/<名稱>\\ 剝掉。"""
    s = text or ""
    if not s:
        return ""
    for pref in _root_prefixes(root):
        for variant in (pref, pref.replace("/", "\\")):
            pattern = re.compile(
                re.escape(variant) + r"(?:[/\\]\.lanes[/\\][^/\\\s\"']+)?[/\\]?",
                re.I,
            )
            s = pattern.sub("", s)
    s = re.sub(r"(?:[A-Za-z]:[/\\][^\s\"']*?[/\\])?\.lanes[/\\][^/\\\s\"']+[/\\]", "", s, flags=re.I)
    return s


def _match_module_prefix(sub_path: str, modules: dict[str, str]) -> str:
    """在 modules 對照表中找最長符合的目錄前綴。"""
    parts = [x for x in sub_path.split("/") if x]
    # 檢查目錄前綴（不含最後的檔名；若本身就是目錄也一併檢查）
    for end in range(len(parts), 0, -1):
        cand = "/".join(parts[:end])
        if cand in modules:
            return modules[cand]
    return ""


def describe_file(raw_path: str, modules: dict[str, str] | None = None, root: Path = ROOT) -> str:
    """回傳「模組中文名 › 檔名」；認不得模組時回傳清理後的相對路徑。"""
    mods = load_modules() if modules is None else modules
    rel = clean_path(raw_path, root)
    if not rel or rel == ".":
        return "專案根目錄"
    parts = rel.split("/")
    filename = parts[-1]

    if parts[0] == "lib" and len(parts) >= 2:
        sub = "/".join(parts[1:-1])
        mod_label = (_match_module_prefix(sub, mods) if sub else "") or (mods.get("app", "") if len(parts) == 2 else "")
        if mod_label:
            return f"{mod_label} › {filename}"
        return rel

    if parts[0] == "test" and len(parts) >= 2:
        sub = "/".join(parts[1:-1])
        mod_label = (_match_module_prefix(sub, mods) if sub else "") or (mods.get("app", "") if len(parts) == 2 else "")
        if mod_label:
            return f"{mod_label}（測試） › {filename}"
        return f"測試 › {filename}" if len(parts) == 2 else rel

    if len(parts) >= 2:
        dir_part = "/".join(parts[:-1])
        mod_label = _match_module_prefix(dir_part, mods)
        if mod_label:
            return f"{mod_label} › {filename}"

    # 本身是資料夾（例如 list_dir lib/features/location）
    whole_mod = mods.get(rel) or (mods.get(rel[4:]) if rel.startswith("lib/") else "")
    if whole_mod:
        return whole_mod

    return rel


# ---------- live.log 事件翻成白話中文 ----------
_PARAM_RX = re.compile(
    r"^(Path|TargetFile|AbsolutePath|DirectoryPath|SearchPath|File|ScriptPath|Query|Url|CommandLine)=(.*)$",
    re.I,
)


def _extract_param(detail: str) -> str:
    s = (detail or "").strip()
    m = _PARAM_RX.match(s)
    if m:
        s = m.group(2).strip()
    return s.strip("\"'")


def _split_chained_commands(cmd: str) -> list[str]:
    """在引號外的 ; 或 && 切開串接指令；管線 | 保留給單段處理。"""
    parts: list[str] = []
    buf: list[str] = []
    quote = ""
    i = 0
    while i < len(cmd):
        ch = cmd[i]
        if quote:
            buf.append(ch)
            if ch == quote:
                quote = ""
            i += 1
            continue
        if ch in ("\"", "'"):
            quote = ch
            buf.append(ch)
            i += 1
            continue
        if ch == ";":
            seg = "".join(buf).strip()
            if seg:
                parts.append(seg)
            buf = []
            i += 1
            continue
        if cmd[i:i + 2] == "&&":
            seg = "".join(buf).strip()
            if seg:
                parts.append(seg)
            buf = []
            i += 2
            continue
        buf.append(ch)
        i += 1
    tail_seg = "".join(buf).strip()
    if tail_seg:
        parts.append(tail_seg)
    return parts


def _extract_commit_message(cmd: str) -> str:
    """從 git commit 指令取出第一個 -m 的訊息（含被 160 字截斷而未閉合的引號）。"""
    m = re.search(r"""(?:\s|^)-m\s+(?:"([^"]*)"|'([^']*)')""", cmd)
    if m:
        return (m.group(1) if m.group(1) is not None else m.group(2) or "").strip()
    # 被 live.log 160 字截斷、引號尚未閉合
    m_trunc = re.search(r"""(?:\s|^)-m\s+["']([^"']+)$""", cmd)
    if m_trunc:
        return m_trunc.group(1).strip()
    m_bare = re.search(r"""(?:\s|^)-m\s+(\S+)""", cmd)
    return m_bare.group(1).strip() if m_bare else ""


def _translate_single_command(cmd: str, modules: dict[str, str], root: Path) -> str:
    # 管線（例如 Get-ChildItem ... | Select-Object ...）以第一段主指令代表意圖
    primary = _split_pipe_head(cmd).strip()
    low = primary.lower()

    # Flutter / Dart
    if re.match(r"^flutter(?:\.bat)?\s+test\b", low):
        rest = re.sub(r"^flutter(?:\.bat)?\s+test\s*", "", primary, flags=re.I).strip()
        if not rest or rest.startswith("-"):
            return "正在跑測試（flutter test）"
        target = clean_path(rest.split()[0], root)
        if target.startswith("integration_test"):
            return "正在跑整合測試（flutter test）"
        name = Path(target).name
        return f"正在跑測試（flutter test：{name}）" if name else "正在跑測試（flutter test）"

    if re.match(r"^flutter(?:\.bat)?\s+analyze\b", low):
        return "正在檢查程式（flutter analyze）"
    if re.match(r"^dart(?:\.exe)?\s+analyze\b", low):
        return "正在檢查程式（dart analyze）"

    m_build = re.match(r"^flutter(?:\.bat)?\s+build\s+(\w+)\b", low)
    if m_build:
        plat = m_build.group(1)
        if plat == "windows":
            return "正在建置 Windows 版"
        if plat in ("apk", "appbundle"):
            return "正在建置 Android 版"
        return f"正在建置 {plat} 版"

    if re.match(r"^flutter(?:\.bat)?\s+gen-l10n\b", low):
        return "正在產生多語系文字檔（flutter gen-l10n）"
    if re.match(r"^(?:flutter|dart)(?:\.bat|\.exe)?\s+pub\s+get\b", low):
        return "正在更新套件（flutter pub get）"
    if re.match(r"^flutter(?:\.bat)?\s+drive\b", low):
        return "正在跑實機／模擬器驗證（flutter drive）"
    if re.match(r"^flutter(?:\.bat)?\s+doctor\b", low):
        return "檢查開發環境（flutter doctor）"
    if re.match(r"^dart(?:\.exe)?\s+format\b", low):
        return "正在整理程式排版（dart format）"

    # Python
    m_py = re.match(
        r"^(?:[\w./\\:-]*?[/\\])?(?:python|py)(?:\.exe)?\s+(.*)$",
        primary,
        flags=re.I,
    )
    if m_py:
        py_rest = m_py.group(1).strip()
        if re.match(r"^-m\s+venv\b", py_rest, re.I):
            return "正在建立 Python 虛擬環境"
        if re.match(r"^(?:-m\s+)?pip\s+install\b", py_rest, re.I):
            return "正在安裝 Python 套件"
        if re.match(r"^(?:--version|-V)\b", py_rest):
            return "檢查 Python 版本"
        if re.match(r"^-m\s+unittest\b", py_rest, re.I):
            return "正在跑測試（Python unittest）"
        m_script = re.search(r"""("[^"]+\.py"|'[^']+\.py'|\S+\.py)""", py_rest)
        if m_script:
            sp = clean_path(m_script.group(1), root)
            sname = Path(sp).name
            if sname.startswith("test_") or sname.endswith("_test.py"):
                return f"正在跑測試（{sname}）"
            return f"正在執行工具：{describe_file(sp, modules, root)}"

    # Git
    m_git = re.match(r"^git(?:\.exe)?\s+(\S+)(?:\s+(.*))?$", primary, flags=re.I)
    if m_git:
        sub = m_git.group(1).lower()
        g_rest = (m_git.group(2) or "").strip()
        if sub == "commit":
            msg = _extract_commit_message(g_rest)
            return f"提交了 commit：{msg}" if msg else "提交了 commit"
        if sub == "status":
            return "檢查檔案修改狀態（git status）"
        if sub == "diff":
            return "查看修改內容（git diff）"
        if sub == "log":
            return "查看提交紀錄（git log）"
        if sub == "show":
            toks = [t for t in g_rest.split() if not t.startswith("-")]
            if toks:
                ref = clean_text_paths(toks[0], root)
                if ":" in ref:
                    rev, fpath = ref.split(":", 1)
                    return f"查看舊版檔案：{describe_file(fpath, modules, root)}（{rev}）"
                return f"查看提交內容（{ref[:12]}）"
            return "查看提交內容（git show）"
        if sub == "add":
            return "準備提交修改的檔案（git add）"
        if sub == "rm":
            toks = [t for t in g_rest.split() if not t.startswith("-")]
            return f"刪除檔案：{describe_file(toks[0], modules, root)}" if toks else "刪除檔案（git rm）"
        if sub == "mv":
            return "搬移或改名檔案（git mv）"
        if sub == "restore":
            return "還原檔案修改（git restore）"
        if sub == "stash":
            return "操作暫存修改（git stash）"
        if sub in ("branch", "switch"):
            return "查看或切換分支"
        if sub == "merge":
            return "合併分支（git merge）"
        if sub == "grep":
            return "搜尋程式碼（git grep）"
        if sub in ("rev-parse", "ls-files", "merge-base", "blame"):
            return "查詢 Git 狀態資訊"

    # PowerShell / 唯讀檔案瀏覽指令
    if re.match(r"^(?:Get-ChildItem|ls|dir)\b", primary, re.I):
        target = _first_path_arg(primary, skip_flags={"-path", "-literalpath", "-filter", "-include", "-exclude", "-depth"})
        if target:
            cleaned = clean_path(target.rstrip(","), root)
            mod = modules.get(cleaned) or (modules.get(cleaned[4:]) if cleaned.startswith("lib/") else "")
            return f"查看資料夾：{mod or cleaned}"
        return "查看資料夾內容"

    if re.match(r"^(?:Get-Content|cat|type)\b", primary, re.I):
        target = _first_path_arg(primary, skip_flags={"-path", "-literalpath", "-tail", "-head", "-totalcount", "-encoding"})
        if target:
            return f"正在看：{describe_file(target, modules, root)}"
        return "正在看檔案內容"

    if re.match(r"^(?:Select-String|findstr)\b", primary, re.I):
        m_pat = re.search(r"""-Pattern\s+(?:"([^"]+)"|'([^']+)'|(\S+))""", primary, re.I)
        if m_pat:
            pat = m_pat.group(1) or m_pat.group(2) or m_pat.group(3)
            return f"搜尋檔案文字：{pat}"
        return "搜尋檔案中的文字"

    if re.match(r"^(?:mkdir|New-Item)\b", primary, re.I):
        return "建立資料夾"

    if re.match(r"^(?:Test-Path|Get-Item|Get-Command|where|Resolve-Path|Get-Location)\b", primary, re.I):
        return "檢查檔案或環境路徑"

    return f"執行指令：{clean_text_paths(cmd, root).strip()}"


def _split_pipe_head(cmd: str) -> str:
    """回傳引號外第一個 | 之前的指令。"""
    quote = ""
    for i, ch in enumerate(cmd):
        if quote:
            if ch == quote:
                quote = ""
            continue
        if ch in ("\"", "'"):
            quote = ch
        elif ch == "|":
            return cmd[:i]
    return cmd


def _first_path_arg(cmd: str, skip_flags: set[str]) -> str:
    """從 PowerShell 指令擷取第一個路徑參數（支援 -Path 與引號空白路徑）。"""
    tokens = re.findall(r""""[^"]+"|'[^']+'|\S+""", cmd)
    if len(tokens) <= 1:
        return ""
    # 優先找 -Path <val>
    for idx in range(1, len(tokens) - 1):
        if tokens[idx].lower() in ("-path", "-literalpath"):
            return tokens[idx + 1].strip("\"',")
    skip_next = False
    for tok in tokens[1:]:
        if skip_next:
            skip_next = False
            continue
        low = tok.lower()
        if low in skip_flags:
            skip_next = True
            continue
        if tok.startswith("-"):
            continue
        return tok.strip("\"',")
    return ""


def translate_command(cmd: str, modules: dict[str, str] | None = None, root: Path = ROOT) -> str:
    """把 run_command 的指令字串翻成白話中文。"""
    mods = load_modules() if modules is None else modules
    s = (cmd or "").strip()
    if not s:
        return "執行指令"
    segments = _split_chained_commands(s)
    translated: list[str] = []
    for seg in segments:
        t = _translate_single_command(seg, mods, root)
        if not translated or translated[-1] != t:
            translated.append(t)
    return " → ".join(translated) if translated else f"執行指令：{clean_text_paths(s, root)}"


def translate_live_event(
    kind: str,
    text: str,
    modules: dict[str, str] | None = None,
    root: Path = ROOT,
) -> str:
    """把 live.log 的單筆事件翻成白話中文；agy 說的話（say）與不認得的事件原樣保留。"""
    mods = load_modules() if modules is None else modules
    raw = text or ""
    if kind == "say":
        return raw

    if kind == "start":
        m = re.match(r"^agy\s*開始（(.*)）$", raw.strip())
        if m:
            model = m.group(1).strip()
            return f"開始這一輪開發（模型：{model}）" if model else "開始這一輪開發"
        return raw

    if kind == "end":
        m = re.match(r"^agy\s*結束：(.+?)（(.*)）$", raw.strip())
        if m:
            return f"這一輪結束：{m.group(1)}（{m.group(2)}）"
        return raw

    if kind == "claude":
        return raw

    if kind == "error":
        tool_part, sep, err_msg = raw.partition(" — ")
        tool_part = tool_part.strip()
        err_msg = err_msg.strip()
        if re.search(r"(?i)(permission check failed|\bdenied\b|not allowed|disallowed)", err_msg) or "被拒絕" in raw:
            t_name, _, t_detail = tool_part.partition(" ")
            t_detail = t_detail.strip()
            if t_name == "run_command" and t_detail:
                what = clean_text_paths(_extract_param(t_detail), root)
            elif t_name in ("write_file", "write_to_file", "edit_file", "replace_file_content", "read_file", "view_file") and t_detail:
                what = describe_file(_extract_param(t_detail), mods, root)
            else:
                what = clean_text_paths(tool_part, root)
            return f"被權限擋下：{what}"
        if "target content not found" in err_msg.lower():
            _, _, t_detail = tool_part.partition(" ")
            fdesc = describe_file(_extract_param(t_detail), mods, root) if t_detail else "檔案"
            return f"修改時找不到對應段落（會重讀再改）：{fdesc}"
        if re.search(r"(?i)(file does not exist|cannot find path|no such file)", err_msg):
            _, _, t_detail = tool_part.partition(" ")
            fdesc = describe_file(_extract_param(t_detail), mods, root) if t_detail else clean_text_paths(tool_part, root)
            return f"找不到檔案：{fdesc}"
        if sep:
            translated_tool = translate_live_event("tool", tool_part, mods, root)
            action = translated_tool if translated_tool != tool_part else clean_text_paths(tool_part, root)
            return f"步驟出錯：{action}（{clean_text_paths(err_msg, root)}）"
        return clean_text_paths(raw, root)

    if kind == "tool":
        stripped = raw.strip()
        if not stripped:
            return raw
        parts = stripped.split(" ", 1)
        name = parts[0]
        detail = parts[1].strip() if len(parts) > 1 else ""
        val = _extract_param(detail)

        if name in ("read_file", "view_file"):
            return f"正在看：{describe_file(val, mods, root)}" if val else "正在看檔案"
        if name in ("edit_file", "replace_file_content", "multi_replace_file_content", "sed_file", "notebook_edit"):
            return f"正在修改：{describe_file(val, mods, root)}" if val else "正在修改檔案"
        if name in ("write_file", "write_to_file"):
            return f"正在寫入：{describe_file(val, mods, root)}" if val else "正在寫入檔案"
        if name == "list_dir":
            return f"查看資料夾：{describe_file(val, mods, root)}" if val else "查看資料夾"
        if name == "find_by_name":
            return f"正在找檔案：{clean_text_paths(val, root)}" if val else "正在找檔案"
        if name == "grep_search":
            return f"搜尋程式碼：{clean_text_paths(val, root)}" if val else "搜尋程式碼"
        if name == "update_steps":
            return "更新工作步驟清單"
        if name == "search_web":
            return f"上網查資料：{val}" if val else "上網查資料"
        if name in ("read_url_content", "read_url", "open_browser_url"):
            return f"讀取網頁：{val}" if val else "讀取網頁"
        if name == "invoke_subagent":
            return f"派發子任務：{val}" if val else "派發子任務"
        if name in ("manage_task", "command_status"):
            return "檢查背景工作進度"
        if name == "run_command":
            return translate_command(val or detail, mods, root)

        # 不認得的工具事件照原樣顯示
        return raw

    return raw


def parse_live_lines(
    lines: list[str],
    modules: dict[str, str] | None = None,
    root: Path = ROOT,
) -> list[dict]:
    mods = load_modules() if modules is None else modules
    out = []
    for line in lines:
        parts = line.split("\t", 2)
        if len(parts) == 3:
            t_str, kind, raw_txt = parts
            out.append({
                "time": t_str,
                "kind": kind,
                "text": translate_live_event(kind, raw_txt, mods, root),
                "raw": raw_txt,
            })
    return out


# ---------- autopilot.log 常見狀態的白話說明 ----------
def explain_autopilot_line(line: str) -> dict:
    """為 autopilot.log 的常見狀態加上白話說明（代表什麼、需不需要使用者處理）。"""
    s = (line or "").strip()
    note = ""
    level = ""
    action_needed = False

    if "看門狗發現自動接力意外結束，重新啟動" in s:
        note = "背景程式曾意外中斷，看門狗已自動幫你重新啟動，不需要處理。"
        level = "warn"
    elif "需要人工處理" in s or "請人工檢查" in s:
        note = "合併或還原時遇到無法自動解決的衝突，系統已暫停該動作保護檔案，需要你回電腦前處理。"
        level = "bad"
        action_needed = True
    elif re.search(r"等待到\s+[^\s（]+\s+[^\s（]+（(.*)）", s):
        m = re.search(r"等待到\s+([^\s（]+\s+[^\s（]+)（(.*)）", s)
        when_s = m.group(1)[6:] if m and len(m.group(1)) > 6 else (m.group(1) if m else "")
        why = m.group(2) if m else ""
        if any(k in why for k in ("額度用完", "已達用量上限", "上限")):
            note = f"AI 額度暫時用完，等到 {when_s} 重置後會自動繼續開發，不需要處理。"
            level = "wait"
        elif "失敗後重試" in why:
            note = f"上一輪沒有順利完成，系統休息到 {when_s} 會自動重試，暫時不需要處理。"
            level = "warn"
        elif "沒有可做的任務" in why:
            note = "目前可自動完成的任務都做完了；若有標為擋住的項目請看「待處理 → 要你處理」。"
            level = "ok"
        elif "canary 心跳間隔" in why:
            note = "測試線正常待機中，每 10 分鐘記錄一次心跳，不需要處理。"
            level = "ok"
        elif "待審" in why:
            note = f"目前沒有待審查的新程式，{when_s} 會再自動檢查，不需要處理。"
            level = "ok"
        else:
            note = f"系統按排程等待至 {when_s} 後自動繼續，不需要處理。"
            level = "wait"
    elif "被拒絕：" in s or "有工具被拒絕" in s or "因權限被拒而中止" in s:
        note = "AI 嘗試執行未開放的指令被安全白名單擋下，下一輪會自動重開並換合法做法；只有一直卡在同一指令才需調整設定。"
        level = "warn"
    elif "執行失敗" in s or "沒有產生新的 commit，視為失敗" in s or "意外錯誤" in s:
        m_streak = re.search(r"第\s*(\d+)\s*次連續", s)
        streak = int(m_streak.group(1)) if m_streak else 1
        if streak >= 2:
            note = f"已連續失敗 {streak} 次，系統會自動請 Claude 進場除錯，暫時不需要處理。"
        else:
            note = "這一輪沒有完成提交，系統稍後會自動重試（連續失敗會改派 Claude 除錯），不需要處理。"
        level = "bad"
    elif "改派 Claude 除錯" in s:
        note = "檢查或開發遇到問題，已自動切換由 Claude 修補錯誤，不需要處理。"
        level = "warn"
    elif "額度用完" in s and "改用" in s:
        note = "這組 AI 額度已用完，系統已自動改用備用模型繼續工作，不需要處理。"
        level = "wait"
    elif "合併支線" in s and "有衝突" in s:
        note = "主線與支線改到相近位置，支線下一輪會自動合併解決，不需要處理。"
        level = "warn"
    elif "合併 main 時有衝突" in s:
        note = "支線正在自動解決與主線的合併衝突，不需要處理。"
        level = "warn"
    elif "上傳 GitHub 失敗" in s or "從 GitHub 取得最新進度失敗" in s:
        note = "網路或 GitHub 暫時連線失敗，本機進度都完整保留，下一輪會自動重試，不需要處理。"
        level = "warn"
    elif "立刻停止" in s or "自動接力已停止" in s or "預定結束時間" in s:
        note = "自動接力已依指示或預定時間停止；要繼續開發時再啟動即可。"
        level = "off"
    elif "analyze / test 都通過" in s or "已上傳到 GitHub" in s or re.search(r"開發\s*完成：", s):
        level = "ok"

    return {
        "raw": clean_text_paths(s, ROOT),
        "note": note,
        "level": level,
        "action_needed": action_needed,
    }


def annotate_autopilot_log(lines: list[str]) -> list[dict]:
    return [explain_autopilot_line(l) for l in lines]


# ---------- 自動接力與頁首白話總結 ----------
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
    (re.compile(r"agy（review[^）]*）開始"), "agy 審查中"),
    (re.compile(r"agy（plan[^）]*）開始"), "agy 拆任務中"),
    (re.compile(r"Claude（dev）開始"), "Claude 開發中"),
    (re.compile(r"Claude（review）開始"), "Claude 審查中"),
    (re.compile(r"Claude（debug）開始"), "Claude 除錯中"),
    (re.compile(r"檢查 flutter analyze"), "跑 analyze / test 檢查"),
    (re.compile(r"等待到 ([^\s（]+ [^\s（]+)（(.+)）"), None),
    (re.compile(r"自動接力已停止|立刻停止|已到預定結束時間"), "已停止"),
    (re.compile(r"自動接力啟動"), "剛啟動"),
]


def _detect_phase(log_lines: list[str]) -> tuple[str, str, dt.datetime | None, str]:
    """從 autopilot.log 倒序找出（階段文字, HH:MM, 完整開始時間, 使用模型）。"""
    phase, since, since_dt, model = "執行中", "", None, ""
    found_phase = False
    for line in reversed(log_lines):
        if not model:
            mm = re.search(r"agy（(?:dev|review|plan)，([^）]+)）開始", line)
            if mm:
                model = mm.group(1).strip()
        if not found_phase:
            m_time = re.match(r"\[(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\]", line)
            for rx, label in PHASES:
                m = rx.search(line)
                if not m:
                    continue
                phase = label if label else f"等待到 {m.group(1)}（{m.group(2)}）"
                if m_time:
                    since = m_time.group(1)[11:16]
                    since_dt = parse_iso_local(m_time.group(1).replace(" ", "T"))
                found_phase = True
                break
        if found_phase and model:
            break
    return phase, since, since_dt, model


def autopilot_state(log_lines: list[str]) -> dict:
    pid_file = LOG_DIR / "autopilot.pid"
    pid = None
    txt = read_text(pid_file).strip()
    if txt.isdigit() and process_alive(int(txt)):
        pid = int(txt)
    phase, since, since_dt, model = "沒有在執行", "", None, ""
    if pid:
        phase, since, since_dt, model = _detect_phase(log_lines)
    return {
        "running": bool(pid),
        "pid": pid,
        "phase": phase,
        "since": since,
        "since_iso": since_dt.strftime("%Y-%m-%dT%H:%M:%S") if since_dt else "",
        "model": model,
        "stop_pending": (ROOT / "scripts" / "STOP").exists(),
    }


def _format_elapsed(since_dt: dt.datetime | None, live_events: list[dict], now_dt: dt.datetime) -> str:
    start = since_dt
    if start is None and live_events:
        t0 = live_events[0].get("time", "")
        if re.match(r"^\d\d:\d\d:\d\d$", t0):
            h, m, sec = (int(x) for x in t0.split(":"))
            cand = now_dt.replace(hour=h, minute=m, second=sec, microsecond=0)
            if cand > now_dt + dt.timedelta(minutes=2):
                cand -= dt.timedelta(days=1)
            start = cand
    if start is None:
        return ""
    mins = max(0, int((now_dt - start).total_seconds() // 60))
    if mins == 0:
        return "剛開始"
    if mins >= 60:
        hrs, rem = divmod(mins, 60)
        return f"已 {hrs} 小時 {rem} 分鐘" if rem else f"已 {hrs} 小時"
    return f"已 {mins} 分鐘"


def _describe_recent_action(live_events: list[dict]) -> str:
    """從這輪最近的 live 事件歸納一句簡短動作（例如「剛跑完測試」「正在修改 server.py」）。"""
    if not live_events:
        return ""
    non_say = [e for e in live_events if e.get("kind") in ("tool", "error", "end", "claude")]
    if not non_say:
        return ""
    last = non_say[-1]
    txt = last.get("text", "")
    raw = last.get("raw", "")

    if last.get("kind") == "error":
        return "被權限擋下" if txt.startswith("被權限擋下") else "遇到步驟錯誤"
    if last.get("kind") == "end":
        return "本輪剛結束"
    if txt.startswith("提交了 commit"):
        return "剛提交 commit"
    if txt.startswith("正在跑測試") or "實機／模擬器驗證" in txt or "整合測試" in txt:
        return "正在跑測試"
    if txt.startswith("正在檢查程式"):
        return "正在檢查程式"
    if txt.startswith("正在建置"):
        return txt

    # 若前幾步剛跑過測試／建置，現在在改文件或 git add/status 收尾，顯示「剛跑完測試」
    recent_texts = [e.get("text", "") for e in non_say[-6:-1]]
    finishing = (
        any(k in raw for k in ("TASKS.md", "DEVLOG.md", "QUEUE.md", "CONTEXT.md"))
        or txt.startswith(("準備提交", "檢查檔案修改狀態", "查看修改內容"))
    )
    if finishing and any(t.startswith("正在跑測試") for t in recent_texts):
        return "剛跑完測試"
    if finishing and any(t.startswith("正在建置") for t in recent_texts):
        return "剛完成建置"

    if txt.startswith(("正在修改：", "正在寫入：")):
        fname = txt.split("›")[-1].strip() if "›" in txt else txt.split("：", 1)[-1].strip()
        return f"正在改 {fname}"
    if txt.startswith("正在看："):
        fname = txt.split("›")[-1].strip() if "›" in txt else txt.split("：", 1)[-1].strip()
        return f"正在看 {fname}"
    if txt == "更新工作步驟清單" and len(non_say) >= 2:
        prev_txt = non_say[-2].get("text", "")
        if prev_txt and prev_txt != txt:
            return prev_txt.split("（", 1)[0]
    return txt.split("（", 1)[0]


def _lane_tasks_from_text(tasks_md: str, lane_name: str) -> tuple[list[str], list[str], int]:
    """回傳某條線在 TASKS.md 中的（進行中 [~], 未開始 [ ], 已完成數 [x]）。"""
    doing: list[str] = []
    todo: list[str] = []
    done_count = 0
    for line in (tasks_md or "").splitlines():
        m = TASK_RX.match(line)
        if not m:
            continue
        mark, body = m.group(1), m.group(2).strip()
        if lane_name == "main":
            if "〔支線:" in body:
                continue
        else:
            if f"〔支線:{lane_name}〕" not in body:
                continue
        clean = re.sub(r"〔[^〕]*〕|\[important\]", "", body).strip()
        short = re.sub(r"（.*$", "", clean).strip()
        # 標題太長時只取冒號前（含任務代號）
        if "：" in short and len(short) > 22:
            short = short.split("：", 1)[0].strip()
        short = short[:42]
        if mark == "~":
            doing.append(short)
        elif mark == " ":
            todo.append(short)
        elif mark == "x":
            done_count += 1
    return doing, todo, done_count


def _is_canary_lane(name: str, log_lines: list[str]) -> bool:
    if name == "canary":
        return True
    return any("canary：不做事" in l or "canary 心跳間隔" in l for l in log_lines)


def summarize_line(
    name: str,
    running: bool,
    phase: str,
    tasks_md: str,
    log_lines: list[str],
    live_events: list[dict],
    now_dt: dt.datetime | None = None,
    since_dt: dt.datetime | None = None,
    open_reviews: list[dict] | None = None,
    stop_pending: bool = False,
    model: str = "",
) -> dict:
    """從 TASKS.md、autopilot.log 與 live.log 推出單條線的一句白話總結。"""
    now = now_dt or dt.datetime.now()
    is_canary = _is_canary_lane(name, log_lines)
    label = "主線" if name == "main" else f"支線 {name}"
    tag = "測試用，不做事" if is_canary else ""
    prefix = f"{label}（{tag}）：" if tag else f"{label}："

    if is_canary:
        beats = [int(m.group(1)) for l in log_lines for m in [re.search(r"心跳 #(\d+)", l)] if m]
        beat_note = f"（已記錄第 {beats[-1]} 次）" if beats else ""
        if running:
            return {
                "name": name, "label": label, "is_canary": True, "tag": tag,
                "state": "on", "model": "",
                "text": f"{prefix}正常運作中，每 10 分鐘記一次心跳{beat_note}",
            }
        last_line = log_lines[-1] if log_lines else ""
        why_stop = "已停止" if any(k in last_line for k in ("已停止", "立刻停止", "預定結束時間")) else "沒有在執行"
        return {
            "name": name, "label": label, "is_canary": True, "tag": tag,
            "state": "off", "model": "",
            "text": f"{prefix}{why_stop}",
        }

    doing, todo, done_count = _lane_tasks_from_text(tasks_md, name)

    if not running:
        last_line = log_lines[-1] if log_lines else ""
        if not doing and not todo and done_count > 0 and name != "main":
            body_txt = "任務皆已完成，目前已停止"
            st = "off"
        elif "預定結束時間" in last_line:
            body_txt = "已到預定結束時間而停止"
            st = "off"
        elif "立刻停止" in last_line or "自動接力已停止" in last_line:
            body_txt = "目前沒有在執行（已停止）"
            st = "off"
        elif log_lines:
            body_txt = "目前沒有在執行（等待看門狗或手動啟動）"
            st = "bad"
        else:
            body_txt = "目前沒有在執行"
            st = "off"
        return {
            "name": name, "label": label, "is_canary": False, "tag": "",
            "state": st, "model": model,
            "text": f"{prefix}{body_txt}",
        }

    # 執行中但處於等待階段
    m_wait = re.match(r"^等待到\s+([^\s（]+\s+[^\s（]+)（(.+)）$", phase)
    if m_wait:
        when_full, why = m_wait.group(1), m_wait.group(2)
        when_short = when_full[6:] if len(when_full) > 6 else when_full
        if any(k in why for k in ("額度用完", "已達用量上限", "上限")):
            body_txt = f"額度暫時用完，等 {when_short} 重置後自動繼續"
            st = "wait"
        elif "失敗後重試" in why:
            body_txt = f"上一輪未完成，等 {when_short} 自動重試"
            st = "bad"
        elif "沒有可做的任務" in why:
            body_txt = f"目前沒有可做的任務（{when_short} 再檢查）"
            st = "wait"
        else:
            body_txt = f"等待到 {when_short}（{why}）"
            st = "wait"
        if stop_pending:
            body_txt += "；已排定停止"
        return {
            "name": name, "label": label, "is_canary": False, "tag": "",
            "state": st, "model": model,
            "text": f"{prefix}{body_txt}",
        }

    elapsed = _format_elapsed(since_dt, live_events, now)
    recent = _describe_recent_action(live_events)
    paren_parts = [x for x in (elapsed, recent) if x]
    suffix = f"（{'，'.join(paren_parts)}）" if paren_parts else ""

    if "審查中" in phase:
        who = "Claude" if "Claude" in phase else "agy"
        body_txt = f"{who} 正在審查最近完成的程式{suffix}"
    elif "除錯中" in phase:
        body_txt = f"Claude 正在自動除錯{suffix}"
    elif "跑 analyze / test" in phase:
        body_txt = "剛完成一輪開發，正在跑整體程式檢查與測試"
    else:
        who = "Claude" if "Claude" in phase else "agy"
        # 判斷目前正在做的項目：[ ~ ] 任務 > 正在處理的審查檔 > 下一個 [ ] 任務
        rev_hit = ""
        if name == "main" and not doing:
            for ev in reversed(live_events):
                m_rev = re.search(r"(\d{4}-\d\d-\d\d-[0-9a-f]{7,12})\.md", ev.get("raw", ""))
                if m_rev:
                    rev_hit = m_rev.group(1)
                    break
            if not rev_hit and open_reviews:
                rev_hit = Path(open_reviews[0].get("file", "")).stem
        if doing:
            body_txt = f"{who} 正在做 {doing[0]}{suffix}"
        elif rev_hit:
            body_txt = f"{who} 正在修審查意見 {rev_hit}{suffix}"
        elif todo:
            verb = "正在做" if any(e.get("text", "").startswith(("正在修改", "正在寫入", "正在跑測試")) for e in live_events) else "正在準備"
            body_txt = f"{who} {verb} {todo[0]}{suffix}"
        else:
            body_txt = f"{who} 開發中{suffix}"

    if stop_pending:
        body_txt += "；本輪結束後停止"
    st = "bad" if recent == "被權限擋下" else "on"
    return {
        "name": name, "label": label, "is_canary": False, "tag": "",
        "state": st, "model": model,
        "text": f"{prefix}{body_txt}",
    }


# ---------- 看門狗自主運行檢查（logs/autopilot/watchdog.jsonl） ----------
def _plain_watchdog_note(note: str) -> str:
    """把看門狗原始 note（含最後一行 log）濃縮成好讀的白話原因。"""
    s = (note or "").strip()
    if not s:
        return ""
    m = re.search(r"意外結束（紀錄最後一行：(?:\[\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\]\s*)?(.*)）$", s)
    if not m:
        return clean_text_paths(s, ROOT)
    last = m.group(1).strip()
    mw = re.search(r"等待到\s+([^\s（]+\s+[^\s（]+)（(.+?)）?$", last)
    if mw:
        when_s = mw.group(1)[6:] if len(mw.group(1)) > 6 else mw.group(1)
        why = mw.group(2)
        if "canary 心跳間隔" in why:
            return "在測試線待機等下一次心跳時意外中斷，已自動重啟"
        if any(k in why for k in ("額度用完", "已達用量上限", "上限")):
            return f"在等待額度重置（{when_s}）期間意外中斷，已自動重啟"
        return f"在等待（{why}）期間意外中斷，已自動重啟"
    if "開始" in last:
        return f"在執行途中意外中斷（{clean_text_paths(last, ROOT)[:40]}），已自動重啟"
    return f"意外結束（{clean_text_paths(last, ROOT)[:50]}），已自動重啟"


def watchdog_state(
    jsonl_text: str | None = None,
    now: dt.datetime | None = None,
    live_running: dict[str, bool] | None = None,
) -> dict:
    """解析 watchdog.jsonl，回傳最後檢查時間、各線狀態、24h 重啟次數與原因，以及逾時警告。"""
    now_dt = now or dt.datetime.now()
    raw = read_text(LOG_DIR / "watchdog.jsonl") if jsonl_text is None else jsonl_text
    records: list[dict] = []
    for line in (raw or "").splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
            if isinstance(obj, dict):
                records.append(obj)
        except ValueError:
            continue

    if not records:
        return {
            "present": False,
            "overdue": False,
            "overdue_minutes": 0,
            "status_label": "尚無檢查紀錄",
            "alert": "",
            "last_check": "",
            "last_check_iso": "",
            "next_check": "",
            "next_check_iso": "",
            "next_kind_label": "",
            "lines": [],
            "restart_count_24h": 0,
            "restarts_24h": [],
        }

    latest = records[-1]
    last_dt = parse_iso_local(str(latest.get("time", "")))
    next_dt = parse_iso_local(str(latest.get("next_check", "")))
    next_kind = str(latest.get("next_kind", ""))
    next_kind_label = {"reset": "下次額度重置後", "mid": "兩次重置中間點", "late": "5 小時重置前，判斷額度用不用得完"}.get(next_kind, "")
    quota = latest.get("quota") if isinstance(latest.get("quota"), dict) else {}

    overdue = False
    overdue_min = 0
    alert = ""
    if next_dt is not None:
        diff_min = int((now_dt - next_dt).total_seconds() // 60)
        if diff_min > WATCHDOG_OVERDUE_MIN:
            overdue = True
            overdue_min = diff_min
            alert = f"看門狗沒有在跑：原定 {next_dt.strftime('%m-%d %H:%M')} 檢查，已逾時 {diff_min} 分鐘沒有新紀錄。"

    # 每條線狀態（保留主線在前，canary 標明測試用）
    seen: set[str] = set()
    lines_out: list[dict] = []
    for item in latest.get("lines") or []:
        if not isinstance(item, dict):
            continue
        lname = str(item.get("name", ""))
        if not lname:
            continue
        seen.add(lname)
        is_canary = lname == "canary"
        checked_run = bool(item.get("running"))
        restarted = item.get("action") == "restart"
        cur_run = live_running[lname] if (live_running is not None and lname in live_running) else (checked_run or restarted)
        lines_out.append({
            "name": lname,
            "label": "主線" if lname == "main" else f"支線 {lname}",
            "is_canary": is_canary,
            "tag": "測試用，不做事" if is_canary else "",
            "running": cur_run,
            "checked_running": checked_run,
            "idle_min": int(item.get("idle_min") or 0),
            "action": str(item.get("action") or ""),
            "note": _plain_watchdog_note(str(item.get("note") or "")),
        })

    if live_running:
        for lname, r_now in live_running.items():
            if lname in seen:
                continue
            is_canary = lname == "canary"
            lines_out.append({
                "name": lname,
                "label": "主線" if lname == "main" else f"支線 {lname}",
                "is_canary": is_canary,
                "tag": "測試用，不做事" if is_canary else "",
                "running": r_now,
                "checked_running": r_now,
                "idle_min": 0,
                "action": "",
                "note": "看門狗上次檢查後新啟動" if r_now else "",
            })

    # 最近 24 小時自動重啟次數與原因
    cutoff = now_dt - dt.timedelta(hours=24)
    restarts: list[dict] = []
    for rec in records:
        rec_dt = parse_iso_local(str(rec.get("time", "")))
        if rec_dt is not None and rec_dt < cutoff:
            continue
        t_short = rec_dt.strftime("%m-%d %H:%M") if rec_dt else str(rec.get("time", ""))[:16].replace("T", " ")
        for item in rec.get("lines") or []:
            if not isinstance(item, dict) or item.get("action") != "restart":
                continue
            lname = str(item.get("name", ""))
            is_canary = lname == "canary"
            lbl = "主線" if lname == "main" else (f"支線 {lname}（測試用，不做事）" if is_canary else f"支線 {lname}")
            restarts.append({
                "time": t_short,
                "name": lname,
                "label": lbl,
                "is_canary": is_canary,
                "reason": _plain_watchdog_note(str(item.get("note") or "")) or "意外結束，已自動重啟",
            })
        if rec.get("web_action") == "restart":
            restarts.append({
                "time": t_short,
                "name": "web",
                "label": "狀態網頁",
                "is_canary": False,
                "reason": "狀態網頁沒有回應，已自動重新啟動",
            })

    restarts.reverse()  # 最新在前
    return {
        "present": True,
        "overdue": overdue,
        "overdue_minutes": overdue_min,
        "status_label": "看門狗沒有在跑" if overdue else "正常運作",
        "alert": alert,
        "last_check": last_dt.strftime("%m-%d %H:%M") if last_dt else str(latest.get("time", "")),
        "last_check_iso": str(latest.get("time", "")),
        "next_check": next_dt.strftime("%m-%d %H:%M") if next_dt else str(latest.get("next_check", "")),
        "next_check_iso": str(latest.get("next_check", "")),
        "next_kind_label": next_kind_label,
        "quota": {
            "remaining": quota.get("remaining"),
            "behind": bool(quota.get("behind")),
            "started": list(quota.get("started") or []),
            "note": str(quota.get("note") or ""),
        },
        "lines": lines_out,
        "restart_count_24h": len(restarts),
        "restarts_24h": restarts,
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
        if not m:
            # 任務底下縮排的說明行（例如 TD.1 的規格），附在上一個任務
            d = re.match(r"^\s{2,}-\s(?!\[)(.*)$", line)
            if d and current is not None and current["items"]:
                current["items"][-1]["details"].append(d.group(1).strip())
            continue
        if current is None:
            continue
        mark, text = m.group(1), m.group(2).strip()
        code = re.match(r"(T[\w.]+|TC\.\d+)", text)
        title = re.sub(r"（.*$", "", text.replace("〔簡單〕", ""))  # 去掉括號裡的長說明與模型標記
        current["total"] += 1
        if mark == "x":
            current["done"] += 1
        current["items"].append({"mark": mark, "code": code.group(1) if code else "", "title": title[:90],
                                 "full": text, "details": []})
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
    latest_by_line: dict[str, str] = {}
    for line_name, path in all_runs_files():
        for line in read_text(path).splitlines():
            try:
                r = json.loads(line)
            except ValueError:
                continue
            r["line"] = line_name
            runs.append(r)
    runs.sort(key=lambda r: str(r.get("time", "")))
    for r in runs:
        if r.get("model") and r.get("line"):
            latest_by_line[str(r["line"])] = str(r["model"])
    todays = [r for r in runs if str(r.get("time", "")).startswith(today)]
    totals: dict[str, dict] = {}
    for r in todays:
        t = totals.setdefault(r.get("agent", "?"), {"runs": 0, "ok": 0, "tokens": 0, "seconds": 0, "commits": 0})
        t["runs"] += 1
        t["ok"] += 1 if r.get("ok") else 0
        t["tokens"] += int(r.get("tokens") or 0)
        t["seconds"] += int(r.get("seconds") or 0)
        t["commits"] += 1 if r.get("committed") else 0
    return {"recent": runs[-15:][::-1], "today": totals, "latest_models": latest_by_line}


def live_state(modules: dict[str, str] | None = None) -> list[dict]:
    return parse_live_lines(tail(LOG_DIR / "live.log", 150), modules, ROOT)


# ---------- 支線（.lanes/<名稱>，各自的 worktree 與 logs） ----------
def lanes_state(
    now_dt: dt.datetime | None = None,
    main_tasks_md: str = "",
    latest_models: dict[str, str] | None = None,
    modules: dict[str, str] | None = None,
) -> list[dict]:
    now = now_dt or dt.datetime.now()
    mods = load_modules() if modules is None else modules
    lanes_dir = ROOT / ".lanes"
    out = []
    if not lanes_dir.is_dir():
        return out
    for d in sorted(p for p in lanes_dir.iterdir() if p.is_dir()):
        log_dir = d / "logs" / "autopilot"
        log_lines = tail(log_dir / "autopilot.log", 60)
        pid_txt = read_text(log_dir / f"autopilot-{d.name}.pid").strip()
        running = pid_txt.isdigit() and process_alive(int(pid_txt))
        phase, since, since_dt, log_model = ("沒有在執行", "", None, "")
        if running:
            phase, since, since_dt, log_model = _detect_phase(log_lines)
        model = log_model or ((latest_models or {}).get(d.name, ""))
        ahead = run(["git", "rev-list", "--count", f"main..lane/{d.name}"]).strip()
        live = parse_live_lines(tail(log_dir / "live.log", 60), mods, ROOT)
        lane_tasks_md = read_text(d / "docs" / "TASKS.md") or main_tasks_md
        stop_pending = (d / "scripts" / "STOP").exists()
        summary = summarize_line(
            name=d.name,
            running=running,
            phase=phase,
            tasks_md=lane_tasks_md,
            log_lines=log_lines,
            live_events=live,
            now_dt=now,
            since_dt=since_dt,
            stop_pending=stop_pending,
            model=model,
        )
        out.append({
            "name": d.name,
            "is_canary": summary["is_canary"],
            "tag": summary["tag"],
            "running": running,
            "phase": phase,
            "since": since,
            "model": model,
            "summary": summary["text"],
            "state": summary["state"],
            "unmerged": int(ahead) if ahead.isdigit() else 0,
            "log": log_lines[-25:],
            "log_entries": annotate_autopilot_log(log_lines[-25:]),
            "live": live,
        })
    return out


def all_runs_files() -> list[tuple[str, Path]]:
    files = [("main", LOG_DIR / "runs.jsonl")]
    lanes_dir = ROOT / ".lanes"
    if lanes_dir.is_dir():
        for d in sorted(p for p in lanes_dir.iterdir() if p.is_dir()):
            files.append((d.name, d / "logs" / "autopilot" / "runs.jsonl"))
    return files


# ---------- 開發進度（progress.py；TASKS.md + DEVLOG.md + git，檔案沒變就用快取） ----------
_progress = {"key": None, "data": None}


def progress_state() -> dict:
    files = [ROOT / "docs" / "TASKS.md", ROOT / "docs" / "DEVLOG.md", ROOT / ".git" / "HEAD"]
    key = tuple(f.stat().st_mtime if f.exists() else 0 for f in files) + (run(["git", "rev-parse", "HEAD"]).strip(),)
    if _progress["key"] != key:
        _progress.update(key=key, data=progress(ROOT, read_text))
    return _progress["data"]


def status() -> dict:
    now_dt = dt.datetime.now()
    mods = load_modules()
    tasks_md = read_text(ROOT / "docs" / "TASKS.md")
    log_lines = tail(LOG_DIR / "autopilot.log", 150)
    ap = autopilot_state(log_lines)
    live = live_state(mods)
    reviews = reviews_state()
    runs = runs_state()
    latest_models = runs.get("latest_models", {})
    default_agy_model = agy_model()
    main_model = ap.get("model") or latest_models.get("main") or default_agy_model
    ap["model"] = main_model

    since_dt = parse_iso_local(ap.get("since_iso", ""))
    main_summary = summarize_line(
        name="main",
        running=ap["running"],
        phase=ap["phase"],
        tasks_md=tasks_md,
        log_lines=log_lines,
        live_events=live,
        now_dt=now_dt,
        since_dt=since_dt,
        open_reviews=reviews["open"],
        stop_pending=ap["stop_pending"],
        model=main_model,
    )
    ap["summary"] = main_summary["text"]
    ap["state"] = main_summary["state"]

    lanes = lanes_state(now_dt=now_dt, main_tasks_md=tasks_md, latest_models=latest_models, modules=mods)
    summaries = [main_summary] + [
        {
            "name": ln["name"],
            "label": f"支線 {ln['name']}",
            "is_canary": ln["is_canary"],
            "tag": ln["tag"],
            "state": ln["state"],
            "model": ln["model"],
            "text": ln["summary"],
        }
        for ln in lanes
    ]

    live_running = {"main": ap["running"], **{ln["name"]: ln["running"] for ln in lanes}}
    watchdog = watchdog_state(now=now_dt, live_running=live_running)

    return {
        "lanes": lanes,
        "summaries": summaries,
        "now": now_dt.strftime("%Y-%m-%d %H:%M:%S"),
        "autopilot": ap,
        "watchdog": watchdog,
        "log": log_lines[-80:],
        "log_entries": annotate_autopilot_log(log_lines[-80:]),
        "live": live,
        "git": git_state(),
        "tasks": tasks_state(),
        "reviews": reviews,
        "blockers": blockers_state(),
        "quota": agy_quota(),
        "models": {
            "agy": main_model or default_agy_model,
            "agy_default": default_agy_model,
            "claude": "Claude Code 預設模型（Opus 5.5）",
            "by_line": {"main": main_model, **{ln["name"]: ln["model"] for ln in lanes if ln["model"]}},
        },
        "runs": runs,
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
        elif path == "/api/progress":
            try:
                body = json.dumps(progress_state(), ensure_ascii=False).encode("utf-8")
                self._send(200, body, "application/json; charset=utf-8")
            except Exception as e:
                self._send(500, json.dumps({"error": str(e)}).encode("utf-8"), "application/json")
        elif path in ("/machine", "/machine.html"):  # 電腦狀態頁（machine.py）
            self._send(200, (HERE / "machine.html").read_bytes(), "text/html; charset=utf-8")
        elif path == "/api/machine":
            body = json.dumps(MACHINE.snapshot(), ensure_ascii=False).encode("utf-8")
            self._send(200, body, "application/json; charset=utf-8")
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
    MACHINE.start()
    ThreadingHTTPServer((host, args.port), Handler).serve_forever()


if __name__ == "__main__":
    main()
