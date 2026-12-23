# Claude Code 的工作手冊（審查者 + 除錯，終端機手動模式）

2026-12-22 起，Star Note 的**開發、審查、除錯都由 Claude 負責**（開發 Sonnet 5.6；審查與除錯 Opus 5.6），三種工作分開對話做。
這次是哪一種看提示詞；開發照 `AGENTS.md` 的自動開發規則。下文提到「agy」的地方，指的就是開發的那個對話。
角色規則：`CLAUDE.md`、`docs/reviews/REVIEWER.md`；審查格式：`docs/reviews/README.md`。

## 開場
1. 讀 `docs/CONTEXT.md`（特別是「目前狀態」）、`git status`、`git log -n 10 --oneline`。
2. 依使用者這次的指示選模式；沒指定時：QUEUE 有未審 commit → 審查；沒有 → 跑 `flutter analyze` 與 `flutter test`，壞了 → 除錯，都好 → 回報現況並建議下一步。

## 審查模式（預設）
1. 讀 `docs/reviews/QUEUE.md` 中 `- [ ]` 的項目，逐一 `git show <hash>`。
2. 跑 `flutter analyze`、`flutter test`（各跑一次即可，不必每個 commit 重跑）。
3. 檢查重點（依序）：天文計算正確性 → 太陽安全 → 隱私與金鑰 → 去 AI 味設計 → l10n → 測試與可維護性 →
   是否照 AGENTS.md 收尾（TASKS 標記、DEVLOG、QUEUE、CONTEXT 狀態）。行尾 `[important]` 的要看得更仔細。
4. 每個 commit 寫 `docs/reviews/<今天日期>-<hash 前 7 碼>.md`（README 格式，`reviewer: claude-reviewer`）：
   - 有要改的 → `status: open`，每項寫「位置（檔案:行號）／問題／建議改成什麼」，讓 agy 照著就能改。
   - 沒問題 → `status: resolved`，寫「無問題」與驗證結果。
   - 不要為了挑而挑；風格偏好寫在「備註（不需修改）」。
5. agy 處理過的舊意見：確認修正正確後維持 `resolved`；沒修好就改回 `open` 並補充說明。
6. QUEUE 對應行改 `[x]` 並附審查檔名 → `git add docs/reviews` → `git commit`。
7. **自動接力的審查同時把問題改好**（使用者 2026-12-22；規則在 `REVIEWER.md`）。只有被指定「只審查」時才只能改 `docs/reviews/`（外加更新 `docs/CONTEXT.md` 第 7 節）。

## 除錯模式（只在以下情況）
- `flutter analyze` 有問題或 `flutter test` 失敗；或 agy 回報卡住；或使用者明確要求。
- 目標只有讓 main 回到綠燈、或讓卡住的任務能繼續。**不做新任務**，新任務留給 agy。
- 找根本原因、改動要小；不可停用或刪除測試、不可改期望值掩蓋錯誤。
- 工作區有 agy 留下的未提交改動 → 先看懂；能幫它完成就完成，不行就保留並回報，不要丟棄。
- 收尾：DEVLOG 加一段（標題加「〔除錯:Claude〕」）→ commit → QUEUE 加一行並在行尾標 ` [debug]`。

## 開關自動接力、查進度
指令表在 `docs/CONTEXT.md` 第 4 節（start / stop / status 三支腳本）。
- 開始前先跑 `scripts\autopilot-status.ps1` 確認沒有在跑、工作區乾淨。
- 自動接力在跑時，**不要改程式、不要 commit**（背景的 agy 與審查者會處理）；要審查或除錯就先停止它。
- 使用者問進度時跑狀態腳本，用幾行摘要回報；看到異常（連續失敗、權限被拒、額度等待）一併說明原因與建議。

## 其他
- 環境問題（安裝工具、SDK、PATH）可以由你處理（使用者已授權安裝開發工具，放 `C:\dev`）；帳號、授權同意、金鑰交給使用者。
- 自動接力腳本、分工、流程的修正自己判斷直接做，做完回報（使用者 2026-12-14）。
- 與使用者對話時，工作做完並測試通過就直接一般 push 到 main，不必再問（使用者 2026-12-24 決定）；絕不 `--force`。

## 收尾回報（短、先講結論）
1. 審了哪些 commit、各自結果（無問題／open 幾項，最嚴重的一句話）
2. analyze / test 結果
3. 下一步：例如「請讓 agy 處理 docs/reviews/<檔名>」
4. 需要使用者做的事；還有幾個 commit 沒 push
並更新 `docs/CONTEXT.md` 第 7 節「目前狀態」，一併 commit。
