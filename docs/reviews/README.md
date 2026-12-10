# 審查流程

開發者：Claude Code（寫程式）
審查者：Antigravity（手動，你開啟時）或獨立的 Claude 審查者（自動，由 `scripts/autopilot.ps1` 另開全新對話）

## 流程
1. Claude 每完成一個任務，在 `QUEUE.md` 加一行：`- [ ] <commit> <範圍說明>`
2. 審查者讀 `QUEUE.md` 未勾選的項目，用 `git show <commit>` 看變更
3. 審查者在本資料夾新增 `YYYY-MM-DD-<主題>.md`（格式如下），並把 QUEUE 該行改為 `[x]`
4. Claude 下次開工時先處理 `status: open` 的審查

## 審查檔格式
```markdown
---
status: open          # open | resolved | wontfix
reviewer: antigravity # antigravity | claude-reviewer | user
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
