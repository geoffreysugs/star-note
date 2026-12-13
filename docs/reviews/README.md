# 審查流程

開發者：Antigravity CLI（agy，寫程式；規則見根目錄 `AGENTS.md`）
審查者：Claude Code 審查者（自動，由 `scripts/autopilot.ps1` 另開全新對話；角色見 `REVIEWER.md`）或 Antigravity（手動，你開啟時）

## 流程
1. 開發者每完成一個任務，在 `QUEUE.md` 加一行：`- [ ] <commit> <範圍說明>`
2. 審查者讀 `QUEUE.md` 未勾選的項目，用 `git show <commit>` 看變更
3. 審查者在本資料夾新增 `YYYY-MM-DD-<主題>.md`（格式如下），並把 QUEUE 該行改為 `[x]`
4. 開發者下次開工時先處理 `status: open` 的審查

## 除錯（Claude，只在必要時）
`flutter analyze` / `flutter test` 在 main 上失敗，或開發者連續失敗時，腳本會改派 Claude 除錯（規則見 `CLAUDE.md`）。
Claude 修好後照樣 commit 並在 QUEUE 加一行，行尾標 ` [debug]`，交給下一輪審查。

## Gemini 跨模型審查（只在重要時；開發改由 agy 後通常不需要）
開發者（agy，Gemini 系列）與審查者（Claude）已經是不同模型，這一步預設停用（`-Dev agy` 時腳本不呼叫）。
`-Dev claude` 時才由 `scripts/autopilot.ps1` 自動觸發，需要 Gemini CLI 與環境變數 `GEMINI_API_KEY`：
1. **重要變更**：QUEUE 行尾標有 `[important]` 的 commit（範圍見 AGENTS.md 規則 6）
2. **階段完成**：TASKS.md 中某個階段（P0、P1…）的任務全部完成時，做一次整體審查
Gemini 的審查檔命名為 `<日期>-<commit>-gemini.md` 或 `<日期>-<階段>-milestone-gemini.md`，完成後在 QUEUE 行尾加上 ` gemini: <檔名>`。
腳本會檢查 Gemini 只改了 `docs/reviews/`，其餘變更會被自動還原。

## 審查檔格式
```markdown
---
status: open          # open | resolved | wontfix
reviewer: claude-reviewer # claude-reviewer | antigravity | gemini | user
commit: abc1234
---
## 問題 1（嚴重度：高 / 中 / 低）
- 位置：lib/xxx.dart:42
- 問題：...
- 建議：...
```

## 審查重點
1. 正確性：天文計算、時區、邊界情況（極區、南半球、跨日）
2. 安全：太陽濾鏡檢查、金鑰不外洩、隱私
3. 設計：是否違反 `docs/design/DESIGN.md` 的去 AI 味清單
4. 可維護性：測試覆蓋、命名、結構
5. 多語系：是否有硬編碼字串
