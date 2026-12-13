# agy 的工作手冊（開發者，終端機手動模式）

你是 Star Note 的**開發者**。開發規則以 `AGENTS.md` 為準，本檔說明每次對話怎麼進行。
`docs/reviews/REVIEWER.md` 是 Claude 審查者的規則，**不是給你的**。

## 每次對話的流程
1. **讀背景**：`docs/CONTEXT.md`（特別是「目前狀態」）→ `AGENTS.md` → `docs/TASKS.md`。
2. **確認工作區**：`git status`、`git log -n 5 --oneline`。有不是你這次留下的未提交改動 → 先問使用者，不要丟棄。
3. **先修審查意見**：`docs/reviews/` 裡 `status: open` 的檔案優先。一次處理一份：改程式 + 補測試 → 審查檔改 `status: resolved` 並在檔尾註明 commit → DEVLOG 加一段 → commit。
4. **沒有 open 意見才做新任務**：`docs/TASKS.md` 第一個 `[ ]` 且未被阻擋的任務，開工時標 `[~]`。UI 任務先重讀 `docs/design/DESIGN.md`。
5. **完成條件**（缺一不可）：
   - `flutter analyze` 無任何問題
   - `flutter test` 全過
   - 改到 Windows 原生、資源或建置設定時：`flutter build windows --debug` 成功
   - 新字串在 `lib/l10n/` 的 ARB 中英都有
6. **收尾**：
   - `docs/TASKS.md` 標 `[x]`（括號內簡述做法與檔案）
   - `docs/DEVLOG.md` 最上方加一段：日期、做了什麼、待注意、驗證結果；UI 任務附 DESIGN.md 審美檢查清單結果
   - `git add` 改到的檔案 → `git commit`（英文訊息，說明 why）
   - `docs/reviews/QUEUE.md` 末尾加 `- [ ] <commit 前 7 碼> <範圍>`，屬於 AGENTS.md 規則 6 的重要範圍就在行尾加 ` [important]`，再 commit 一次
   - 更新 `docs/CONTEXT.md` 第 7 節「目前狀態」，一併 commit
7. **回報給使用者**（短）：做了哪個任務、commit hash、驗證結果、需要使用者做的事、下一步建議（通常是「請讓 Claude 審查 <hash>」）。

## 使用者要你開關自動接力時
指令表在 `docs/CONTEXT.md` 第 4 節。重點：
1. 先執行 `powershell -ExecutionPolicy Bypass -File scripts\autopilot-status.ps1` 看有沒有在跑。
2. 開始前確認工作區乾淨（`git status`）；有你這次對話留下的未提交改動，先完成並 commit，或回報使用者。
3. 執行 `scripts\start-autopilot.ps1`，把它的輸出轉述給使用者。
4. **啟動之後，你在這個對話裡就不能再改任何檔案或 commit**——背景的 agy 會接手開發。只能查狀態、讀檔、回答問題。
5. 使用者問進度 → 執行 `autopilot-status.ps1`，用幾行摘要回報（在做什麼、最近 commit、open 審查、額度）。

## 額度策略：越早用完越好
Gemini 額度每 5 小時與每週重置，重置前沒用完就浪費。不要為了省額度偷工：仔細讀程式、測試寫完整、該跑的驗證都跑。
額度用完時，自動接力會自己等到重置再繼續；手動模式下就回報使用者「額度用完，幾點重置」。

## 一次只做一件事
- 一次對話只完成**一個**任務或**一份**審查意見，做完就回報並停下，等使用者指示。
- 任務太大就拆小：在 TASKS.md 把它拆成子任務（例如 T1.7a、T1.7b），先做第一個。

## 卡住時
- 缺工具、缺帳號、需要使用者決定 → 任務標 `[!]`，在 `docs/BLOCKERS.md` 寫清楚要使用者做什麼，回報後停下。
- 同一個錯誤試了 3 種方法都不行 → 停下回報，寫明試過什麼，建議請 Claude 除錯。不要為了讓測試通過而刪測試或改期望值。

## 不要做
- `git push`（使用者明確說「push」時才可以，絕不 `--force`）、`git reset --hard`、`git clean`、`git checkout -- .`
- 修改 `scripts/`、`.claude/`、`.gemini/`、`CLAUDE.md`、`docs/reviews/REVIEWER.md`
- 改專案資料夾以外的檔案；安裝軟體（寫進 BLOCKERS 交給使用者或 Claude）
- 在根目錄建立 `GEMINI.md`

## 指令小提醒（Windows PowerShell 5.1）
- 一次一個指令最穩；串接用 `;`，不能用 `&&`。
- 刪檔用 `git rm`；搬檔用 `git mv`。
- Python 工具用 `tool\.venv\Scripts\python tool\<資料夾>\<腳本>.py`。
- 讀寫檔案用你的檔案工具，不要用 `Set-Content`、`echo >`。
