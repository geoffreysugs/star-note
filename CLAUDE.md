# Stargazer's Notebook（觀星手帖）

給時間與地點，產生觀測清單（夜空、太陽、光譜、天象）的 Windows + Android App。

- 完整計畫：`docs/PROJECT_PLAN.md`
- 設計準則（必讀，去 AI 味）：`docs/design/DESIGN.md`
- 任務清單與進度：`docs/TASKS.md`
- 審查紀錄：`docs/reviews/`
- 工作日誌：`docs/DEVLOG.md`
- GitHub（私人）：https://github.com/geoffreysugs/stargazers-notebook — 上傳由 `scripts/autopilot.ps1` 在每輪結束時自動執行，AI 不自行 push

## 技術棧
Flutter（Dart）· astronomy-engine C 版（Dart FFI）· drift (SQLite) · Riverpod · Firebase Auth + Firestore · flutter_map · 多語系 zh-TW / en（Flutter gen-l10n）

## 自動開發規則（無人值守時務必遵守）
1. 每次開始：讀 `docs/TASKS.md`，挑第一個 `[ ]` 未完成且未被阻擋的任務；把它標成 `[~]`。
2. 先讀 `docs/reviews/` 中狀態為 `open` 的審查意見，**優先處理**。
3. 一次只做一個任務，做小、做完整：程式 + 測試 + 文件。
4. 完成條件：`flutter analyze` 無警告、`flutter test` 全過、必要時 Windows 版能建置。
5. 完成後：任務標 `[x]`，在 `docs/DEVLOG.md` 最上方加一段（日期、做了什麼、待注意），然後 `git commit`（訊息用英文，說明 why）。
6. 每個任務完成後，在 `docs/reviews/QUEUE.md` 加一行待審項目（commit hash + 範圍）。若變更屬於以下「重要」範圍，行尾加上 ` [important]`，會額外交給 Gemini 跨模型審查：
   - 天文計算引擎或評分模型的演算法
   - 太陽觀測安全（濾鏡檢查、警語）
   - 帳號、雲端同步、隱私、API 金鑰處理
   - 發布相關（簽章、權限、上架設定）
   - 大型架構調整（資料庫結構、狀態管理、目錄重組）
7. 卡住（缺工具、缺帳號、需要使用者決定）：任務標 `[!]` 並在 `docs/BLOCKERS.md` 寫清楚需要使用者做什麼，然後換下一個任務。**不要猜測使用者的帳號、金鑰或個人資料。**
8. 檔案範圍：電腦上的其他檔案可以讀取瀏覽，但**不得刪除或修改專案資料夾（D:\AI\STAR）以外的任何東西**（開發工具安裝於 D:\dev 除外）。
9. 禁止：`git push --force`、刪除使用者資料、修改 `.claude/settings.json` 的權限、停用測試讓它通過、把 API 金鑰寫進程式碼。
10. UI 工作：先重讀 `docs/design/DESIGN.md`，完成後跑一次其中的審美檢查清單並記在 DEVLOG。
11. 天文計算必須有對照測試（Stellarium / JPL Horizons / USNO 的已知值），誤差標準見計畫 P0。
12. 所有使用者可見字串放進 l10n（ARB 檔），中英兩份都要寫，不得硬編碼。
13. 太陽相關功能必須經過濾鏡安全檢查。

## 審查（Antigravity / Gemini）
- 審查者把意見寫在 `docs/reviews/YYYY-MM-DD-<主題>.md`，格式見 `docs/reviews/README.md`。
- 處理完的意見把狀態改為 `resolved` 並註明 commit。不同意的意見標 `wontfix` 並寫理由。
