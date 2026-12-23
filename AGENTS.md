# Star Note

給時間與地點，產生觀測清單（夜空、太陽、光譜、天象）的 Windows + Android App。

> **每次開新對話先讀 `docs/CONTEXT.md`（背景與目前狀態）。**
> 接著讀 `docs/roles/CLAUDE_CODE.md`（2026-12-22 起開發、審查、除錯都由 Claude 負責；`docs/roles/AGY.md` 只在改回 agy 開發時使用）。

- 完整計畫：`docs/PROJECT_PLAN.md`
- 設計準則（必讀，去 AI 味）：`docs/design/DESIGN.md`
- 任務清單與進度：`docs/TASKS.md`
- 審查紀錄：`docs/reviews/`
- 工作日誌：`docs/DEVLOG.md`
- 分工與自動接力：`docs/COLLABORATION.md`
- GitHub（私人）：https://github.com/geoffreysugs/star-note — 上傳由 `scripts/autopilot.ps1` 在每輪結束時自動執行；無人值守的 AI 不自行 push，與使用者對話時見規則 9

## 分工
- **開發者：Claude Code（Sonnet 5.6，使用者 2026-12-22 決定）**——照本檔「自動開發規則」寫程式、測試、commit。
- **審查者 / 除錯：Claude Code（Opus 5.6，另開全新的對話，審查時同時修改）**——規則在 `CLAUDE.md` 與 `docs/reviews/REVIEWER.md`。審查結果寫在 `docs/reviews/`，審查者改不了而留下的，開發者必須先處理 `status: open` 的意見。
- **使用者**——帳號、金鑰、授權同意、安裝與決策（`docs/BLOCKERS.md`）。

## 技術棧
Flutter（Dart）· astronomy-engine C 版（Dart FFI，`hook/build.dart` + native_toolchain_c 編譯）· drift (SQLite) · Riverpod · Firebase Auth + Firestore · flutter_map · 多語系 zh-TW / en（Flutter gen-l10n）· Material 來自 `package:material_ui`

## 自動開發規則（無人值守時務必遵守）
1. 每次開始：讀 `docs/TASKS.md`，挑第一個 `[ ]` 未完成且未被阻擋的任務；把它標成 `[~]`。
2. 先讀 `docs/reviews/` 中狀態為 `open` 的審查意見，**優先處理**。處理完把審查檔的 `status` 改為 `resolved` 並註明 commit；不同意的標 `wontfix` 並寫理由。
3. 一次只做一個任務，做小、做完整：程式 + 測試 + 文件。
4. 完成條件：`flutter analyze` 無警告、`flutter test` 全過、必要時 Windows 版能建置（`flutter build windows --debug`）。
5. 完成後：任務標 `[x]`，在 `docs/DEVLOG.md` 最上方加一段（日期、做了什麼、待注意），然後 `git commit`（訊息用英文，說明 why）。
6. 每個任務完成後，在 `docs/reviews/QUEUE.md` 加一行待審項目（commit hash + 範圍）。若變更屬於以下「重要」範圍，行尾加上 ` [important]`，審查者會看得特別仔細：
   - 天文計算引擎或評分模型的演算法
   - 太陽觀測安全（濾鏡檢查、警語）
   - 帳號、雲端同步、隱私、API 金鑰處理
   - 發布相關（簽章、權限、上架設定）
   - 大型架構調整（資料庫結構、狀態管理、目錄重組）
7. 卡住（缺工具、缺帳號、需要使用者決定）：任務標 `[!]` 並在 `docs/BLOCKERS.md` 寫清楚需要使用者做什麼，然後換下一個任務。**不要猜測使用者的帳號、金鑰或個人資料。**
   使用者不在時不要停下來等（使用者 2026-12-14 指示）：先做其他不衝突的任務，直到沒有剩餘。被阻擋的任務若有不需要使用者的部分
   （介面、假實作、測試、文件、設定檔範本），把那部分拆成新任務先做完，只把真正需要使用者的那一步留在 `[!]`。
8. 檔案範圍：電腦上的其他檔案可以讀取瀏覽，但**不得刪除或修改專案資料夾（本 repo 根目錄）以外的任何東西**（開發工具安裝於 `C:\dev` 除外；`C:\star` 是使用者 2026-12-14 授權給 Android 開發的純英文路徑建置資料夾，可在裡面建置與修改，用法見 BLOCKERS B13）。
9. 禁止：自行 `git push`（無人值守時一律不可；與使用者對話時，做完並測試通過就直接一般 push 到 main，不必再問，使用者 2026-12-24 決定）、`git push --force`、`git reset --hard`、`git clean`、刪除使用者資料、修改 `.claude/` 或 `~/.gemini/` 的權限設定、停用測試讓它通過、把 API 金鑰寫進程式碼。
10. UI 工作：先重讀 `docs/design/DESIGN.md`，完成後跑一次其中的審美檢查清單並記在 DEVLOG。
11. 天文計算必須有對照測試（Stellarium / JPL Horizons / USNO 的已知值），誤差標準見計畫 P0。
12. 所有使用者可見字串放進 l10n（ARB 檔），中英兩份都要寫，不得硬編碼。
13. 太陽相關功能必須經過濾鏡安全檢查。
14. **手機版（Android）恢復開發**（使用者 2026-12-14 決定，取代 12-13 的暫緩）：Windows 與 Android 都要做、都要驗證。
    專案路徑含中文，**不能在這裡建 APK**；APK 由腳本在 `C:\star`（純英文路徑的 worktree）建置驗證：每次 commit 後的健康檢查會把它切到 HEAD 跑 `flutter build apk --debug`，
    結果在 `logs/autopilot/health-apk-*.log`，失敗會改派除錯。Android 專屬程式照常寫並寫測試；需要實機或使用者操作的步驟記進 BLOCKERS。
15. **〔簡單〕標記**（只在 agy 開發時有作用；Claude 開發時忽略）：範圍小、照既有模式就能做完、不碰演算法與資料結構的任務可在編號後標〔簡單〕，腳本會改用較輕快的 Gemini Helium 開發（使用者 2026-12-19 決定，詳見 COLLABORATION.md）；[important] 任務不可標。使用者 2026-12-20 要求能省就省：只有演算法核心、資料結構、跨多個模組的大改留給 Neon，其餘都標。
    被指定做〔簡單〕任務時若發現做不了或比預期複雜很多，不要改做別的，回報 `SKIP <任務編號>`，下一輪會改用 Neon。
16. **任務與架構可以調整**：到 P5 的任務已列在 `docs/TASKS.md`，開發架構在 `docs/ARCHITECTURE.md`。實作中發現更好的做法時可以拆分、合併、重排、新增任務或改架構，
    但要在 DEVLOG 加一段標題含「〔調整〕」說明原因；產品決策、階段範圍、安全與隱私規則不能自己改（詳見 ARCHITECTURE.md §5）。

## 環境提示（Windows 桌機）
- flutter、dart、git 已在 PATH；`JAVA_HOME`、`ANDROID_HOME` 已設定（Android SDK 已裝，但專案路徑含中文會讓 APK 建置失敗，見 BLOCKERS B13；需要建 APK 的任務先標 `[!]`）。
- 指令一次一個，直接執行（例如 `flutter test`、`git add lib/foo.dart`），不要在前面設定環境變數，也不要用 `cmd /c` 包起來——未列入允許清單的指令會被自動拒絕。
- 刪除專案內的檔案用 `git rm <檔案>`。
- Python 工具用 `tool/.venv/Scripts/python`（已裝 skyfield、numpy、fonttools、brotli）。
- 含中文的 `.ps1` 必須存成 UTF-8 含 BOM。
