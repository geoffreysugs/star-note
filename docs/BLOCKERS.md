# 需要你處理的事項

> Claude 遇到需要你本人操作的事（安裝、帳號、金鑰、決策）會寫在這裡。處理完請把該項打勾，下次自動開工就會繼續。

## 現在就需要

- [ ] **B1 安裝開發工具**（T0.1）
  1. Flutter SDK：<https://docs.flutter.dev/get-started/install/windows>（或 `winget install --id=Google.Flutter -e`，若該套件不可用就用官方 zip，解壓到 `D:\dev\flutter` 並加入 PATH）
  2. Android Studio：<https://developer.android.com/studio>，安裝後開一次，裝好 Android SDK、Command-line Tools、一個模擬器
  3. Visual Studio 2022 Community，勾選「使用 C++ 的桌面開發」（Flutter Windows 版需要）
  4. 執行 `flutter doctor --android-licenses` 同意授權（授權需要你本人同意）
  5. 執行 `flutter doctor`，全部打勾即可

- [ ] **B2 安裝 Claude Code CLI**（24 小時自動接力需要）— 見 `docs/COLLABORATION.md`
- [ ] **B3（選擇性）安裝 Gemini CLI** — 自動審查需要，見 `docs/COLLABORATION.md`

## 之後才需要（到時會再提醒）

- [ ] B4 GitHub 倉庫（CI 與備份）：建一個私人倉庫並告訴我網址
- [ ] B5 Firebase 專案（P3 帳號同步）：用你的 Google 帳號建立
- [ ] B6 Google Play 開發者帳號、Microsoft Store 帳號（上架時）
