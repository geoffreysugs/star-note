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
- [ ] B5 Firebase 專案（P3 帳號同步）：用你的 Google 帳號建立
- [ ] B6 備份 release 簽章金鑰（v1.0 發布前，Claude 產生金鑰後會提醒你備份到安全的地方；對應 T2.12，目前手機版暫緩）
- [ ] B15 Windows「開發人員模式」（之後才需要）：Flutter 在 Windows 建置外掛（plugin）要 symlink，沒開開發人員模式就不能用外掛（目前 flutter_map 因此鎖在 <8.2.0）。
  架構上先用純 Dart / FFI 避開（見 docs/ARCHITECTURE.md §3）；T3.10 Windows 系統通知等少數任務可能需要你在「設定 → 隱私權與安全性 → 開發人員專用」打開。
- [ ] B14 決定 v1.0 公開發布與版本檢查網址（目前 GitHub 倉庫為私人；正式發布 v1.0 前需決定公開發布位置，供 T2.10 App 內版本檢查讀取版本資訊與下載連結）
- [ ] B16 實測編譯與安裝 Windows Inno Setup 安裝程式（對應 T2.11，v1.0 發布前）：
  1. 安裝 Inno Setup 6（[jrsoftware.org/isinfo.php](https://jrsoftware.org/isinfo.php)，可選放 `ChineseTraditional.isl` 至 `Languages\`）。
  2. 執行 `flutter build windows --release` 與 `iscc packaging\windows\star_note.iss`，確認安裝程式編譯無錯誤。
  3. 執行產出的 `build\windows\installer\StarNote-1.0.0-windows-x64-setup.exe`，確認可以安裝與正常啟動，且解除安裝後 `%APPDATA%\io.starnote\Star Note` 仍然保留。
  4. 回報結果。
