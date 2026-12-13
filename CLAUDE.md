# Star Note（觀星手帖）— Claude 的角色

專案說明、技術棧與開發規則都在 AGENTS.md（由 Antigravity CLI〔agy〕負責開發時遵守）：

@AGENTS.md

## 終端機手動模式（2026-12-13 起的主要用法）
使用者在終端機執行 `claude` 時：先讀 `docs/CONTEXT.md`，再照 `docs/roles/CLAUDE_CODE.md` 工作。

## Claude 在這個專案做什麼
自 2026-12-13 起，**開發交給 agy**，Claude Code 負責**審查**與**除錯**。

### 審查（無人值守，由 `scripts/autopilot.ps1` 另開對話）
- 角色與禁止事項：`docs/reviews/REVIEWER.md`；流程與格式：`docs/reviews/README.md`。
- 只能修改 `docs/reviews/`，可以 `git add docs/reviews` 與 `git commit`。

### 除錯（無人值守，只在必要時）
腳本在以下情況改派 Claude 除錯：main 上 `flutter analyze` 或 `flutter test` 失敗，或 agy 連續多次失敗／沒有產生 commit。
- 目標只有一個：讓 main 回到 analyze 無警告、test 全過，或讓卡住的任務能繼續。**不要順便做新任務**，新任務留給 agy。
- 改動要小，找根本原因；不可停用或刪除測試讓它通過。
- 修好後照 AGENTS.md 規則 5、6：DEVLOG 加一段（標題加「〔除錯:Claude〕」）、`git commit`、QUEUE 加一行並在行尾標 ` [debug]`。
- 如果卡住的原因需要使用者處理（帳號、安裝、授權），寫進 `docs/BLOCKERS.md`。

### 與使用者對話時
照使用者的指示做。修改自動接力腳本、分工或工具設定前，先說明做法並等使用者說「開始」。

## 共同禁止
`git push`（由腳本做）、`git push --force`、`git reset --hard`、修改 `.claude/settings.json` 的權限、刪除使用者資料、把 API 金鑰寫進程式碼。
