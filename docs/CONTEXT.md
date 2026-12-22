# 背景資料（給 agy 與 Claude Code 的共同起點）

> 每次在終端機開新對話，先讀這份，再讀自己的角色檔：
> agy → `docs/roles/AGY.md`；Claude Code → `docs/roles/CLAUDE_CODE.md`。
> 每次對話結束前，更新本檔最下方的「目前狀態」。

## 1. 專案一句話
Star Note：輸入時間與地點，產生排好順序的觀測清單（夜空、太陽、光譜、天象），附天文攝影軟體教學。
Windows + Android，Flutter 單一程式碼，完全免費，繁中 + 英文。詳細計畫：`docs/PROJECT_PLAN.md`。

## 2. 該讀哪些檔
| 檔案 | 內容 |
|---|---|
| `AGENTS.md` | 專案說明、技術棧、**開發規則 13 條**（兩邊都要遵守） |
| `CLAUDE.md` | Claude 的審查／除錯角色 |
| `docs/TASKS.md` | 任務清單：`[ ]` 未開始、`[~]` 進行中、`[x]` 完成、`[!]` 被阻擋 |
| `docs/DEVLOG.md` | 工作日誌（最新在最上面） |
| `docs/design/DESIGN.md` | 設計準則（去 AI 味）；UI 工作前必讀 |
| `docs/reviews/` | 審查意見；`QUEUE.md` 是待審清單；`REVIEWER.md` 是審查者規則 |
| `docs/BLOCKERS.md` | 需要使用者本人處理的事 |
| `docs/COLLABORATION.md` | 自動接力腳本（autopilot）的說明 |

## 3. 分工
| 角色 | 誰 | 做什麼 |
|---|---|---|
| 開發者 | **Claude Code（Sonnet 5.6）**，2026-12-22 起 | 寫程式、測試、commit；先處理 `status: open` 的審查意見 |
| 審查者 + 除錯 | **Claude Code（Opus 5.6）**，每次另開全新對話 | 審查 QUEUE 裡的 commit、當場改好、寫審查檔；analyze/test/CI 壞掉或開發卡住時修好 |
| 決策、帳號、上傳 | **使用者** | BLOCKERS、登入、授權、決定方向 |

兩邊不直接對話，**一律透過檔案交接**：
```
開發完成任務 → commit → QUEUE.md 加一行「- [ ] <hash> <範圍>」
Claude 審查 → docs/reviews/<日期>-<hash>.md（有問題 status: open）→ QUEUE 打勾 → commit
開發下次開工 → 先修 open 的意見 → 審查檔改 status: resolved（註明 commit）
```

## 4. 使用方式（2026-12-13 起：使用者在終端機手動操作，常常是遠端）
- 使用者開 Windows Terminal，`cd` 到專案資料夾，執行 `agy` 或 `claude`，貼上開場提示詞。
- **同一時間只讓一方改程式**。Claude 審查時只寫 `docs/reviews/`，可以和 agy 錯開進行。
- **自動接力**（無人值守、一直做下去、額度用完會等重置後自動繼續）：由 agy 或 Claude 在對話中幫使用者開關。
  2026-12-22 起開發用 `claude-sonnet-5-6`（`-ClaudeDevModel`），審查（同時修改）與除錯用 `claude-opus-5-6`（`-ClaudeModel`），耗使用者的 Claude 額度；用完就等重置。改回 agy 開發：`start-autopilot.ps1 -Dev agy`。
  | 使用者說 | 執行（一次一行） |
  |---|---|
  | 「開始自動開發」「開自動接力」 | `powershell -ExecutionPolicy Bypass -File scripts\start-autopilot.ps1` |
  | 「先試跑一輪」 | `powershell -ExecutionPolicy Bypass -File scripts\start-autopilot.ps1 -Once` |
  | 「停止」（做完目前步驟再停） | `powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1` |
  | 「立刻停止」 | `powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1 -Now` |
  | 「進度如何」「狀態」 | `powershell -ExecutionPolicy Bypass -File scripts\autopilot-status.ps1` |
  | 「開狀態網頁」 | `powershell -ExecutionPolicy Bypass -File scripts\start-dashboard.ps1` |
  | 「多開支線」 | `powershell -ExecutionPolicy Bypass -File scripts\start-lanes.ps1 -Names <名稱>`（TASKS 要有〔支線:<名稱>〕） |
  | 「只停支線」 | `powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1 -LanesOnly` |
  - **看門狗**（工作排程 StarNote-Watchdog，每次 agy 額度重置後、兩次重置的中間點＋登入時；使用者要求不要每 10 分鐘跑）：`scripts\watchdog.ps1`，不耗 AI 額度；某條線意外結束（不是使用者停止、也沒過預定時間）就自動重啟，結果寫 `logs/autopilot/watchdog.jsonl`。
  - **額度要用完**（使用者 2026-12-14 要求）：看門狗另在 Gemini 5 小時重置前 80 分鐘檢查；剩餘比例 > 剩餘時間比例 + 15% 就用 `start-lanes.ps1` 加開 TASKS.md 裡還有〔支線:…〕任務的支線（到該次重置為止）。所以要隨時留一兩個可並行的任務標上〔支線:名稱〕。DEVLOG 與 QUEUE 在 `.gitattributes` 設成 `merge=union`，主線合併支線時不再因這兩個檔衝突。
  - **canary 線**（`.lanes\canary`）：不做事的測試線，只每 10 分鐘寫心跳，用來證明無人時迴圈能一直跑（`start-lanes.ps1 -Canary`，預設跑到隔天中午）。
  - 會讓自動接力中斷的：登出 Windows、關機、手動重開機（重開後要有人登入，看門狗與網頁會在登入時自動恢復）。
    已處理：睡眠設為永不；2026-12-13 經使用者同意，Windows 更新設為「有人登入時不自動重開機」（原則 NoAutoRebootWithLoggedOnUsers=1），使用時段 06:00–24:00。更新要裝完需使用者自己找時間重開。
  - **狀態網頁** http://127.0.0.1:8765/ （只讀，每 5 秒更新）：這一輪 agy 正在讀／跑什麼、agy 額度、模型與今日用量、任務進度、git、待處理審查、autopilot.log。
    登入 Windows 時自動啟動（工作排程 StarNote-Dashboard），程式在 `tool/dashboard/`。
    電腦健康狀態（CPU、記憶體、硬碟、顯示卡溫度、SSD 健康、最吃記憶體的程式、24 小時圖）：/machine（主頁右上「電腦狀態 ↗」另開視窗）。
    手機／筆電經 Tailscale 看：**http://desktop-d2ln49c.taila42532.ts.net:8765/**（`tailscale serve --bg --http=8765 http://127.0.0.1:8765`，只有自己的 tailnet 連得到，不開防火牆；要用名稱連，用 IP 會 404；關閉：`tailscale serve --http=8765 off`）。
  - 啟動後桌機會開一個「Star Note 自動接力」視窗，即時顯示 agy 每一步；對話結束或 SSH 斷線都不影響它。桌機必須有人登入 Windows。
  - **自動接力在跑時，對話中的 agy / Claude 不可以改程式或 commit**（會和背景的 agy 互撞），只能查狀態、讀檔、回答問題。要手動開發就先「停止」。
  - 開始前先用狀態指令確認沒有在跑；`start-autopilot.ps1` 也會擋掉重複啟動。
- **git push**：AI 不自己 push。對話結束時提醒使用者還有幾個 commit 沒上傳；只有使用者在對話中明確說「push」時才執行 `git push origin main`（一般 push，絕不 `--force`）。
- 使用者常不在電腦前：回報要**短、先講結論**，需要使用者做的事單獨列出。

## 5. 環境（桌機；2026-12-22 起開發改在筆電，路徑與工具位置以筆電實際為準）
- 專案：`C:\Users\蘇靖飛\Desktop\STAR NOTE`（git main，遠端 `geoffreysugs/star-note`，私人）
- Windows 10 Home、Pentium G5400（2 核，建置偏慢：Windows 建置約 80 秒、全部測試約 35 秒）、24 GB RAM
- Flutter 3.50.2 / Dart 3.14.2（`C:\dev\flutter`）；VS 2022 C++；Python 3.13 + `tool\.venv`（skyfield、numpy、fonttools、brotli）
- Android SDK 已裝（`C:\dev\android-sdk`，API 36、NDK 28.2），但**專案路徑含中文，APK 建置會失敗**（BLOCKERS B13）→ 需要建 APK 的任務先標 `[!]`
- JAVA_HOME = Android Studio 內建 JBR（Java 25，建 APK 時可能要換 17/21，到時再確認）
- Shell 是 Windows PowerShell 5.1：沒有 `&&`（用 `;`）、含中文的 `.ps1` 要存 UTF-8 **含 BOM**、原生指令寫 stderr 在 `$ErrorActionPreference='Stop'` 下會變成錯誤

## 6. 檔案範圍與禁止事項（摘要，完整見 AGENTS.md）
- 只改專案資料夾內的檔案；開發工具可裝在 `C:\dev`。電腦上其他檔案可讀不可改。
- 禁止：`git push --force`、`git reset --hard`、`git clean`、停用或刪測試讓它通過、把金鑰寫進程式、猜使用者的帳號或個資。
- 帳號、金鑰、授權同意、上架 → 寫進 BLOCKERS，交給使用者。
- 使用者可見字串一律進 l10n（中英兩份）；太陽相關功能必須經過濾鏡安全檢查；UI 遵守 DESIGN.md。

## 7. 目前狀態（每次對話結束時更新這一節）
更新時間：2026-12-21（agy 完成 T3.10c：Windows 原生系統通知通道 `Shell_NotifyIconW`）

- **進度**：P0、P1、P2 v1.0（T2.1～T2.13）、P3 可獨立開發之任務（`T3.1`～`T3.6b`、`T3.7a`（`16fe1aa`、審查修正 `7c11007`、`939164c`、`8107a46`、`8f040dc`）、`T3.7b`（`f2a3ece`、審查修正 `939164c`、`8107a46`、`8f040dc`）、`T3.8a`（`c343626`、審查修正 `0aee735`）、`T3.8b`（`574f6c6`、審查修正 `9961af6`、`3b182fc`）、`T3.8c`（`dc51ea8`、審查修正 `84fb0be`）、`T3.9`、`T3.10a`（`8273950`、審查修正 `cd141c5`）、`T3.10b`（`0ccf73d`、審查修正 `9ac05a1`）、`T3.10c`（`c0b3832`）、`T3.11`、`T3.12`）、P4 主線任務（`T4.1`～`T4.5`、`T4.8`～`T4.11`）與 P5 `T5.1`、`T5.2`、`T5.3`、`T5.4`、`T5.6`（`6c039d8`、審查修正 `0ae35de`）、`T5.7`（`c01bc1b`、審查修正 `712d4f6`）、`T5.8`（`8c0933f`、審查修正 `3333f81`）、`T5.9`（`8d2fdd1`、審查修正 `4a42266`、`f0447de`）、`T5.10`（`f926ed6`、審查修正 `fe89f0d`）、`T5.11`（`64ed278`、審查修正 `91b19a7`、`e4f75b2`）皆已完成。
- **下一個任務**：P6「補齊計畫缺口」（2026-12-22 對照計畫後新增，T6.1 起；在這之前寫的「任務已全數完成」只指當時清單上的任務，不代表計畫全部做完）。以下為先前紀錄：主線可獨立開發任務已全數完成（`T3.7`、`T3.8`、`T3.10` 為 `[!]` 待使用者實機／B5 驗收）；`T4.6` 已於 2026-12-22 完成（教學中心第二批）；`T4.7`、`T5.5a`（雙星／變星資料與評分核心，`510a56e`）已完成；`T5.5b`（清單與詳細頁）已完成、待審查；`T5.12` 已完成、待審查；主線已無可做的 `[ ]` 任務。
- **待處理審查（status: open）**：無。
- **待審 commit**：無（`c0b3832` 的意見已於 2026-12-22 修正，實機驗收併入 `T3.10`）。
- **未上傳**：由自動接力腳本或使用者決定 push。
- **最近一次驗證**：`dart format`、`flutter analyze` 無問題、`flutter test` 全套件（1451/1451 全過）、`flutter build windows --debug` 成功（APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證）。
- **已知問題**：無（夜空頁 `_TopPickChip` 360dp／145% 溢位已於 `T3.11` 修正）。
- **手機版恢復開發**（2026-12-14 使用者決定）：Windows 與 Android 都做；APK 在 `C:\star`（純英文路徑 worktree）由 autopilot 健康檢查自動建置，B13 已解決（AGENTS.md 規則 14）。
- **使用者待辦**：B6 正式簽章金鑰備份（發布前）、B5 Firebase（P3）、B14 發布網址、B15 開發人員模式（需要外掛時）、B16 Windows Inno Setup 安裝程式實測（發布前，對應 T2.11）、B17 Android SAF 匯出實機驗證（發布前，對應審查 2c4e3c2）、B18 日誌附照片實機驗證（對應 T3.3）、B19 核對 Herschel 400 官方清單全文（不擋開發，對應審查 12eebe8）、B20 分享清單原生選檔匯入實機驗證（對應 T3.6b）、B21 外部軟體（Stellarium／SkySafari／N.I.N.A.）清單匯入實機驗證（對應審查 64ed278／T5.11）。
- **git stash**：`stash@{0}` 是 2026-12-13 15:41 測試啟動腳本時被中斷的 agy 半成品（處理 7609962）；審查 7609962 已於 `ad8c11c` 完整實作並驗證，使用者確認後可決定是否刪除該 stash。
- **自動接力**：由外部腳本管理。
