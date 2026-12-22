# 協作與 24 小時自動接力說明

> **2026-12-22 起開發改在筆電進行（使用者決定）**，桌機的自動接力已停止。**一次只能有一台電腦開發**；要換回桌機，先停筆電、上傳，再到桌機 pull。

> **2026-12-22 起（使用者決定）：Claude Code 的 Sonnet 5.6 寫程式，Opus 5.6 審查並同時修改、除錯**，審查另開全新對話；不開支線，也不再為了用完 Gemini 額度加開工作。
> 下面關於 agy 的說明只在用 `start-autopilot.ps1 -Dev agy` 改回時適用。
>
> 2026-12-13 起：開發改由 **Antigravity CLI（agy）** 負責，**Claude Code** 負責審查與除錯，全部在桌機
> `C:\Users\蘇靖飛\Desktop\STAR NOTE` 執行（已由上面的 2026-12-22 決定取代）。

## 角色分工

| 角色 | 誰 | 做什麼 | 規則檔 |
|---|---|---|---|
| 開發者 | **agy**（`scripts/autopilot.ps1` 以無頭模式呼叫） | 依 `docs/TASKS.md` 一次完成一個任務：寫程式、測試、commit | `AGENTS.md`（agy 自動讀取） |
| 審查者 | **Claude Code**（同一支腳本另開全新對話） | 審查 QUEUE.md 中的 commit，只能寫 `docs/reviews/` | `docs/reviews/REVIEWER.md` |
| 除錯 | **Claude Code**（只在必要時） | main 的 analyze/test 失敗、或 agy 連續失敗時接手修好 | `CLAUDE.md`「除錯」 |
| 手動深度審查 | **Antigravity 編輯器**（你有空時開啟） | 審查架構、UI 實際畫面、整體品質 | `docs/reviews/REVIEWER.md` |
| 決策與帳號 | **你** | 處理 `docs/BLOCKERS.md`：安裝、帳號、授權、上架 | — |

三方不直接對話，**全部透過專案裡的檔案溝通**：

```
agy 完成任務 → commit → 寫入 docs/reviews/QUEUE.md
      ↓
腳本跑 flutter analyze / test ──失敗──→ Claude 除錯 → commit（QUEUE 標 [debug]）
      ↓
Claude 審查者 → 寫 docs/reviews/<日期>-<commit>.md（有問題 status: open）
      ↓
agy 下次開工先修正 open 的審查 → 標 resolved
      ↓
卡住的事 → docs/BLOCKERS.md → 你處理後打勾 → 自動繼續
```

## 為什麼根目錄沒有 GEMINI.md
agy 會自動讀取專案根目錄的 `AGENTS.md` 與 `GEMINI.md`。審查者規則原本放在 `GEMINI.md`，會讓 agy 以為自己是審查者而拒絕寫程式，
所以已移到 `docs/reviews/REVIEWER.md`。**不要再在根目錄建立 GEMINI.md。**

## 一次性設定（照順序）

### 1. 開發工具
已由 Claude 安裝：Flutter 3.50.2（`C:\dev\flutter`）、Visual Studio 2022 C++、Android Studio（JBR 當 JAVA_HOME）、
Android 命令列工具（`C:\dev\android-sdk`）、Python 3.13 + `tool\.venv`、Git、GitHub CLI、Claude Code CLI。
Android SDK 本體尚未安裝（需要你同意授權，見 BLOCKERS）。

### 2. 登入（只有你能做）
- **agy**：開 PowerShell 執行 `agy`，用 Google 帳號登入後 `/exit`。之後無頭模式沿用登入狀態。（已完成）
- **Claude Code CLI**：開一個**新的** PowerShell 視窗執行 `claude`，依畫面登入 Claude 帳號，輸入 `/exit` 離開。
- **GitHub**：`gh auth login`（已完成；腳本用它 pull / push）。

### 3. 先試跑一輪
```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Desktop\STAR NOTE\scripts\autopilot.ps1" -Once
```
看 `logs\autopilot\autopilot.log` 確認正常。每次 agy 的步驟紀錄（執行過的指令、錯誤、最後結果）在 `logs\autopilot\dev-*.json`（stream-json，一行一個事件）。

## 最簡單：叫 agy 或 Claude 幫你開關（2026-12-13 起）
在終端機的 agy / claude 對話中直接說「開始自動開發」「停止」「進度如何」，它們會執行：
- `scripts\start-autopilot.ps1`（`-Once` 只跑一輪）：用工作排程 `StarNote-Autopilot-Run` 在桌機另開一個看得到的視窗，即時顯示 agy 每一步。
  對話結束或 SSH 斷線都不影響；已在跑就不會重複啟動。桌機必須有人登入 Windows。
- `scripts\stop-autopilot.ps1`：目前步驟做完後停；`-Now` 立刻結束整棵程序樹（可能留下未提交改動）。
- `scripts\autopilot-status.ps1`：是否在跑、最近紀錄、未上傳 commit、下一個任務、open 審查、agy 額度（只讀）。
- `scripts\start-dashboard.ps1`：狀態網頁 http://127.0.0.1:8765/ （只讀、每 5 秒更新、登入時自動啟動；`-Lan` 讓區網其他裝置也能看，沒有登入保護；`-Remove` 移除）。
  資料來源：`logs/autopilot/live.log`（這一輪 agy 的每一步，每輪開始清空）、`runs.jsonl`（每輪的模型、token、秒數、是否 commit）、`autopilot.log`、git、TASKS、reviews、BLOCKERS、`agy usage`。
- `scripts\start-lanes.ps1 -Names a,b`：額度多時多開支線並行（worktree `.lanes\<名稱>`，只做 TASKS 標〔支線:<名稱>〕的任務，`-Until` 預設當天 23:59 結束）；主線每輪把 `lane/*` 合併回 main，審查只在主線。停止：`stop-autopilot.ps1 -LanesOnly`。
- 審查優先用 agy 的 Claude Opus 5.5（獨立額度、不佔 Claude Pro），用完才改 Claude Code。
- 額度策略：agy 的 Gemini 額度每 5 小時／每週重置，沒用完就浪費，所以提示詞要求 agy 不要省額度、做仔細；用完時腳本等重置再繼續。
完整對照表見 `docs/CONTEXT.md` 第 4 節。下面是直接執行腳本的方式。

## 開始 24 小時自動接力

**方式 A：手動開一個視窗跑（最簡單）**
```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Desktop\STAR NOTE\scripts\autopilot.ps1"
```
視窗開著就會一直做下去；關掉視窗就停。

**方式 B：註冊成工作排程（登入自動啟動、當掉自動重啟）**
```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Desktop\STAR NOTE\scripts\install-autostart.ps1"
```

### 常用參數
| 參數 | 作用 |
|---|---|
| （不加） | Sonnet 5.6 開發 + Opus 5.6 審查並修改 + Opus 5.6 除錯 |
| `-ClaudeDevModel <名稱>` | 開發用的模型（預設 `claude-sonnet-5-6`） |
| `-ClaudeModel <名稱>` | 審查與除錯用的模型（預設 `claude-opus-5-6`） |
| `-Dev agy` | 改回 agy 開發（要用 agy 的 Claude 審查再加 `-AgyReviewModel claude-opus-5-5-high`） |
| `-Once` | 只跑一輪就結束（測試用） |
| `-GeminiReview` | Claude 開發時，重要變更另加 Gemini 跨模型審查（預設關） |
| `-ReviewOnly` | 只審查與除錯、不開發（若之後把審查放到另一台電腦） |
| `-NoReview` / `-NoDebug` | 關掉審查 / 關掉 Claude 除錯 |
| `-DebugAfter 2` | agy 連續失敗幾次後改派 Claude 除錯 |
| `-ReviewEvery 2` | 每完成幾個任務審查一次 |
| `-AgyTimeout 3h` | agy 每個任務的時間上限 |

### 開發模型依任務難度分配（使用者 2026-12-19 決定）
- `docs/TASKS.md` 中編號後標〔簡單〕的任務用 **Gemini Helium**（`-AgySimpleModel`，預設 `gemini-helium-medium`）；其餘都用 **Gemini Neon**（`-AgyDevModel`）。
- 下列情況一律用 Neon：有 `status: open` 的審查意見要處理、任務標 [important]、支線有未完成的合併、沒標〔簡單〕。
- 用 Helium 時腳本會在提示詞指定這一輪只做那個任務；agy 覺得做不了或比預期複雜時回報 `SKIP`，下一輪自動改用 Neon。
- 審查照舊（agy 的 Claude Opus 5.5，額度用完改 Claude Code）。`-AgySimpleModel ''` 可關閉這個分配。
- 〔簡單〕的標準（2026-12-20 使用者要求能省就省，放寬）：除了演算法核心（天文計算、軌道、評分模型）、資料結構、跨多個模組的大改與 [important] 任務，其餘都標。

### 它怎麼做到「不中斷、額度用完自動繼續」
- 每個任務開一個**新的** agy 對話；進度、決策、待辦都寫在檔案裡（TASKS / DEVLOG / reviews），所以中斷再接續不會失憶。
- **agy 額度**：每次開工前先執行 `agy usage --json`，Gemini 的每週或 5 小時額度剩不到 3% 就等到重置時間。
- **Claude 額度**：遇到用量上限時讀出「resets 3:45pm」這類重置時間並等到那時；讀不到就每 30 分鐘重試一次。
- **agy 被拒絕的工具不會讓它失敗退出**，所以腳本用「這輪有沒有產生新的 commit」判斷成功與否；
  沒有 commit 就算失敗，漸進等待（5、10、15… 分鐘，最多 1 小時）後重試，連續 2 次就改派 Claude 除錯。
- 每輪開始先從 GitHub `git pull`（只做一般合併），結束時一般 `git push`，絕不強制覆蓋。
- 執行期間會阻止電腦進入睡眠（腳本結束就恢復）。**電腦仍需開機、不能關機。**
- 沒有可做的任務時（全部完成或都卡在你這邊），每小時檢查一次。

### 停止
在專案資料夾建立 STOP 檔案，目前的步驟做完就會停：
```powershell
New-Item "$env:USERPROFILE\Desktop\STAR NOTE\scripts\STOP"
```
若用了方式 B，還要移除排程：
```powershell
Unregister-ScheduledTask -TaskName 'StarNote-Autopilot' -Confirm:$false
```

## 安全設計
- **agy 的權限**由腳本經 `--settings` 傳入，只在腳本執行期間有效，不改你 `~\.gemini\antigravity-cli\settings.json` 的全域設定：
  - 允許：flutter、dart、一般 git 操作（status/diff/log/show/add/commit/mv/rm/restore/stash/branch/switch…）、Python、唯讀的檔案查看指令、讀取網頁；專案內的檔案新增與修改由 `--mode accept-edits` 自動允許。
  - 禁止：`git push / reset / clean / rebase / checkout / remote / config`、刪除指令（刪檔只能用 `git rm`）、另開 shell（powershell/cmd/bash）、下載指令、改系統設定或安裝軟體、修改 `scripts/`、`.git/`、`.claude/`、`.gemini/`。
  - Windows 上 agy 對整行指令做比對，`;` 串接**不會**拆開檢查（實測 `git status( .*)?` 這種寫法會放行 `git status; Remove-Item x`）。
    所以允許規則逐一比對每個參數：整行只能由允許的指令以 `; && || |` 串接而成，引號外的 `( ) { } $ @ > `` ` 一律拒絕。規則測試案例在 DEVLOG 2026-12-13。
  - 未列入的指令一律被自動拒絕而不是卡住等人，但 **agy 一被拒絕這輪就會中止**。被拒絕的指令原文會記在 autopilot.log（`agy 被拒絕：…`），
    如果是正常需要，再調整 `autopilot.ps1` 的 `$AgyNames`。因權限中止的失敗不會改派 Claude 除錯。
- **Claude 的權限**同樣由腳本的白名單限制；審查者只能寫 `docs/reviews/`。
- 帳號、金鑰、授權同意、安裝軟體一律寫進 BLOCKERS.md 交給你。
- 所有執行紀錄存在 `logs/autopilot/`（不進 git）。

## 用 Antigravity 編輯器手動審查（選用）
1. 開啟 Antigravity → `File` → `Open Folder` → 選本專案資料夾。開啟的資料夾就是它的工作範圍。
2. 建議設定：不允許存取工作區以外的檔案；終端機指令「每次詢問」；審查政策「需要確認」。
3. 每次要它審查時貼上：
   > 請先閱讀 docs/reviews/REVIEWER.md 和 docs/reviews/README.md，你這次的角色是審查者（不是開發者，忽略 AGENTS.md 的開發規則）。
   > 審查 docs/reviews/QUEUE.md 中尚未勾選的 commit（用 git show 查看變更），並執行 flutter analyze 與 flutter test。
   > 依 README 的格式把意見寫成 docs/reviews/<今天日期>-<主題>.md，然後勾選 QUEUE 中對應的行，最後 git commit 這些審查檔。
   > 只能修改 docs/reviews/ 底下的檔案，不要改程式碼，不要 push。
4. 建議在自動接力**暫停時**做（先建立 `scripts\STOP`），避免兩邊同時 commit；審查完重新啟動自動接力。

## 你平常要做的事
- 偶爾看 `docs/BLOCKERS.md` 有沒有新項目
- 看 `docs/DEVLOG.md` 了解進度、`logs\autopilot\autopilot.log` 看腳本狀態
- 想討論或調整時，直接在 Claude 桌面 App 開啟這個資料夾跟 Claude 討論

## 舊流程備註
- 2026-12-11～12-13 在筆電上用 Claude 開發，曾開過支線（`-Lane data/content`，各自的 worktree 與分支 `lane/*`）。支線任務已全部完成並合併；
  `-Lane` 參數仍保留但只支援 `-Dev claude`，桌機不需要。
