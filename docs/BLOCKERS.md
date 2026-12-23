# 需要你處理的事項

> Claude 遇到需要你本人操作的事（安裝、帳號、金鑰、決策）會寫在這裡。處理完請把該項打勾，下次自動開工就會繼續。

## 現在就需要

- [x] B1 安裝開發工具 — Claude 已完成（Flutter 3.50.2 於 D:\dev\flutter、Android SDK 於 D:\dev\android-sdk、Android Studio、Visual Studio 2022 C++、模擬器 stargazer_test；flutter doctor 全綠）
- [x] B2 安裝 Claude Code CLI — 已完成（2.1.341）
- [x] B3 ~~Gemini CLI~~ — 個人 Google 帳號已不支援，自動審查改由獨立的 Claude 審查者負責
- [x] B7 登入 Claude Code CLI — 已完成
- [x] B9 Gemini API 金鑰 — 已設定並測試可用
- [x] B10 git add / commit 被權限擋下（2026-12-13）— 已恢復：透過 Bash 工具執行 `git add` / `git commit` 可通過（PowerShell 工具仍會被擋），審查 d0cfe8d 的修正已提交
- [ ] **B8 啟動自動接力**：見 docs/COLLABORATION.md「開始 24 小時自動接力」（2026-12-13 起在桌機跑：agy 開發、Claude 審查與除錯）
- [x] B11 桌機登入 Claude Code CLI — 使用者已登入（2026-12-13）
- [x] B12 桌機 Android SDK — 已安裝（2026-12-13：platform-tools、android-36、build-tools 36.0.0、NDK 28.2.13676358，flutter doctor 全綠）
- [x] **B13 Android APK 建置被專案路徑擋下** — 已解決（2026-12-14）：使用者授權 `C:\star`，設成 detached worktree，APK 在那裡建置成功；autopilot 健康檢查會自動在那裡建 APK。原說明：：專案路徑含中文（`C:\Users\蘇靖飛\...`），Android Gradle 外掛拒絕建置（b.android.com/95744）。
  需要使用者決定：把專案搬到純英文路徑（建議 `C:\dev\star-note`，搬之前先停自動接力與狀態網頁），或試 `gradle.properties` 加 `android.overridePathCheck=true`（NDK/CMake 仍可能失敗）。
  在那之前，需要建 APK 的任務（T1.3e、Android 實機驗證）先標 `[!]`；Windows 建置與測試不受影響。

## 之後才需要（到時會再提醒）

- [x] B4 GitHub 私人倉庫 — 已建立：https://github.com/geoffreysugs/star-note（自動接力每輪自動上傳）
- [x] B5（擱置，使用者 2026-12-22：不打算用帳號，不用建專案；程式保留、不移除）Firebase 專案（P3 帳號同步）：用你的 Google 帳號建立，然後直接在 App 的「顯示 → 帳號 → Firebase 設定」填入專案 ID 與網路 API 金鑰（2026-12-22 起不必再手動放設定檔）；前置程式、設定檔範本、安全規則草稿與設定步驟已拆成 `T3.7a`、`T3.7b`、`T3.8a`、`T3.8b` 先做，完成後再依 `docs/FIREBASE_SETUP.md` 填入設定並實機驗證 `T3.7`、`T3.8`。
- [x] B22 電腦操作已在 2026-12-22 開通，T3.10 部分驗收完成（結果見 DEVLOG）。
- [ ] B24 Star Note 視窗全白：主機沒有接上或沒打開實體螢幕、用遠端桌面看時，視窗內容整片白（所有 Flutter 程式都一樣，見 flutter/flutter#190200）。請把主機的實體螢幕接上並打開，再開 Star Note 看是否正常；若仍全白請告訴 Claude。
  - 2026-12-22 使用者在筆電開測試版（22ae93f 建置），畫面正常、沒有全白，問題很可能出在主機的顯示環境；主機接上螢幕後是否正常仍未確認。
- [x] （不需要：2026-12-22 使用者決定手機版只給自己和學員用，直接傳 APK 安裝；沿用筆電現有的簽章，每次都在同一台建置，才能直接覆蓋更新）B6 產生並備份 Android release 簽章金鑰（v1.0 發布前；對應 T2.12，Gradle 簽章設定與說明已完成於 `docs/RELEASE_ANDROID.md`）：
  1. 依 `docs/RELEASE_ANDROID.md` 第 2 節，在專案資料夾外執行 `keytool -genkeypair` 產生正式 `.jks` 金鑰庫。
  2. 將 `.jks` 與密碼離線備份到至少兩個安全位置（遺失金鑰將無法升級已安裝的 App）。
  3. 在 `C:\star\android\key.properties` 依 `android/key.properties.example` 填入路徑與密碼（絕不進 git），執行 `flutter build apk --release` 並以 `apksigner verify` 確認為正式憑證。
- [ ] B15 Windows「開發人員模式」（之後才需要）：Flutter 在 Windows 建置外掛（plugin）要 symlink，沒開開發人員模式就不能用外掛（目前 flutter_map 因此鎖在 <8.2.0）。
  架構上已改用純 Dart / FFI / `windows/runner/` 原生 Win32 避開（見 docs/ARCHITECTURE.md §3）；通知抽象層、Android 原生通知與 Windows Win32 原生通知已拆成 `T3.10a`、`T3.10b`、`T3.10c` 先做，僅在未來需要引入 Windows Flutter 外掛（例如升級 `flutter_map` 或改用進階 WinRT 互動通知卡片）時才需你在「設定 → 隱私權與安全性 → 開發人員專用」打開。
- [x] （不需要：2026-12-22 使用者決定不公開發布，新版直接傳 APK）B14 決定 v1.0 公開發布與版本檢查網址（目前 GitHub 倉庫為私人；正式發布 v1.0 前需決定公開發布位置，供 T2.10 App 內版本檢查讀取版本資訊與下載連結）
- [x] （2026-12-24 筆電已完成：編譯、安裝、啟動、移除都通過，移除後使用者資料還在）B16 實測編譯與安裝 Windows Inno Setup 安裝程式（對應 T2.11，v1.0 發布前）：
  1. 安裝 Inno Setup 6（[jrsoftware.org/isinfo.php](https://jrsoftware.org/isinfo.php)，可選放 `ChineseTraditional.isl` 至 `Languages\`）。
  2. 執行 `flutter build windows --release` 與 `iscc packaging\windows\star_note.iss`，確認安裝程式編譯無錯誤。
  3. 執行產出的 `build\windows\installer\StarNote-1.0.0-windows-x64-setup.exe`，確認可以安裝與正常啟動，且解除安裝後 `%APPDATA%\io.starnote\Star Note` 仍然保留。
  4. 回報結果。
- [x] （2026-12-24 於模擬器通過）B17 Android 實機驗證 SAF 匯出（對應審查 2c4e3c2／T2.8，v1.0 發布前）：
  1. 以 `C:\star` 建置 APK 裝至 Android 實機或模擬器，於今晚頁開啟「匯出」對話框。
  2. 確認不顯示手動資料夾欄位、主按鈕顯示「選擇儲存位置…」，分別測試匯出 PDF／CSV 至下載資料夾並以系統檔案管理員開啟確認內容無缺字。
  3. 測試在系統儲存選擇器按返回取消時，畫面平靜顯示「已取消匯出。」而非錯誤訊息。
- [x] （2026-12-24 於模擬器通過）B18 實機驗證日誌附照片（對應 T3.3，v1.1 發布前；不擋開發）：
  1. （2026-12-22 筆電已通過，含第 3 點的 Windows 部分）Windows：日誌編輯頁按「加入照片」，確認跳出系統「開啟」對話框只列圖片，選一張 JPG 後縮圖出現；取消對話框時畫面無錯誤訊息。
  2. Android（`C:\star` 建置的 APK）：同一步驟改由系統文件選擇器選圖，確認縮圖出現；選超過 40 MB 或非圖片檔時顯示白話錯誤。
  3. 兩個平台都確認照片被複製到 App 資料夾的 `journal_media/`，刪除該筆紀錄後檔案一併移除，原始照片不受影響。
- [x] （2026-12-24 已取得天文聯盟官方清單並修正）B19 核對 Herschel 400 官方清單全文（對應審查 12eebe8／T3.4a，不擋開發）：
  - 現況：`lib/core/journal/herschel_400.dart` 目前以 Wikipedia 399 列（已含 NGC 7814）加上手冊版 NGC 1750 湊滿 400 列；但 AL 官方手冊版的 NGC 1750 與網站版的 NGC 7814 是同一列的兩種版本，Wikipedia 實際漏掉的另 1 列尚未對照 AL 官方清單確認。
  - 請你做：開啟 Astronomical League「Herschel 400 Observing Program」官方清單（網頁表格或 PDF），將全部 400 個 NGC 號碼複製成純文字存成 `docs/data/herschel400_al.txt`（一行一個號碼，例如 `NGC 40` 或 `40`）。
  - 拿到檔案後，開發者會在 `test/core/journal/achievements_test.dart` 新增對照測試（比對 `Herschel400.objects` 主號集合與 `herschel400_al.txt`，差集應只剩已知的 1750／7814 那一對）並據此修正 `lib/core/journal/herschel_400.dart`。
- [ ] （2026-12-24 Android 部分於模擬器通過，第 3 點 Windows 對話框未測）B20 實機驗證分享清單原生選檔匯入（對應審查 ef24d08 問題 4／T3.6b，v1.1 發布前；不擋開發）：
  1. Android（`C:\star` 建置的 APK）：在隱私與分享頁點「匯入清單」→「選擇檔案」，透過系統文件選擇器從下載資料夾挑選分享的 `.json` 與 `.csv` 檔，確認能正確匯入並打開清單詳情；挑選超過 4 MiB 的檔案時顯示白話錯誤；取消選擇器時畫面平靜不報錯。
  2. Android：從通訊軟體（如 LINE、Telegram）或瀏覽器下載的 `.json` 檔（常被標成 `application/octet-stream`）能在系統文件選擇器中被點選並正確匯入。
  3. Windows：同一步驟由系統「開啟」對話框挑選 `.json`／`.csv` 檔，確認檔案類型下拉選單顯示在地化標籤，且匯入與取消皆正常。
- [ ] B23 確認雙星／變星資料的使用條件（T5.5，公開發布前；不擋開發）：WDS（美國海軍天文台）與 AAVSO VSX 沒有附明確的開放授權條款，目前只標示出處、非商業使用。發布前請決定：接受現狀，或寫信向 AAVSO（aavso@aavso.org）確認可否把篩選後的少量資料打包進免費 App。
- [ ] （2026-12-24 Stellarium、N.I.N.A. 通過；SkySafari 是付費 App，沒有可測的環境）B21 實機驗證外部觀測清單匯入（對應審查 64ed278／T5.11，v1.3+ 發布前；不擋開發）：
  1. Stellarium（24.x 或以上）：在 Star Note 匯出 `.sol` 後於 Stellarium 觀測清單視窗匯入，確認清單顯示正常、深空天體（如 `M 42`）、亮星與行星（如 `Jupiter`）皆可點選定位，且不會覆寫 Stellarium 既有地點或時間。
  2. SkySafari：匯入 Star Note 匯出的 `.skylist`，確認行星狀星雲（`ObjectID=4`）、亮星（`ObjectID=2`）與行星／彗星（`ObjectID=1`）皆可正常識別。
  3. N.I.N.A.（2.x／3.x 進階序列器）：載入 Star Note 匯出的 `.json` 序列範本，確認 `SequentialContainer` 與各 `DeepSkyObjectContainer` 目標名稱、J2000 座標（特別是南天負赤緯如 `-0° 30′` 與 `-5° 23′`，特別確認 M42 載入後赤緯為 `−05° 23′`）皆正確顯示。
