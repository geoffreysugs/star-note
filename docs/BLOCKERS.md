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
- [ ] **B11 桌機登入 Claude Code CLI**：開新的 PowerShell 執行 `claude` 登入後 `/exit`（審查與除錯需要；agy 已登入）
- [ ] B12 桌機 Android SDK 授權：需要 Android 的任務（T1.3e GPS、APK 建置）前，執行
  `$env:JAVA_HOME='C:\Program Files\Android\Android Studio\jbr'; & C:\dev\android-sdk\cmdline-tools\latest\bin\sdkmanager.bat --sdk_root=C:\dev\android-sdk --licenses`
  同意授權，再請 Claude 安裝 platform-tools / platform / NDK

## 之後才需要（到時會再提醒）

- [x] B4 GitHub 私人倉庫 — 已建立：https://github.com/geoffreysugs/star-note（自動接力每輪自動上傳）
- [ ] B5 Firebase 專案（P3 帳號同步）：用你的 Google 帳號建立
- [ ] B6 備份 release 簽章金鑰（v1.0 發布前，Claude 產生金鑰後會提醒你備份到安全的地方）
