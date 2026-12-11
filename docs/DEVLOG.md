# 開發日誌

（新紀錄加在最上面）

## 2026-12-11 — T0.6 主題與字體
- 字體由 tool/fonts/build_fonts.py 從 Google Fonts 官方來源產生（可重現）：Fraunces（opsz 72、WONK 0、SOFT 50 的 400/600 靜態版）、IBM Plex Sans 400/500/600、IBM Plex Mono 400/500、Noto Serif TC 500/600（縮減為 Big5 常用字 + 介面與目錄用字，各約 2.6 MB）；授權檔 OFL-*.txt 一併打包
- 中文黑體不打包，使用系統字體（Windows 微軟正黑體、Android Noto Sans CJK）以控制安裝檔大小
- 色彩 token（Palette）× 三種外觀（夜間 / 白天 / 紅光），StarNoteTheme 擴充提供等寬表格數字樣式；Material 只借用元件，去掉陰影、小圓角、細線
- 測試強制：紅光模式所有顏色綠藍通道為 0；夜間/白天主文字對比 ≥ 7:1、次要文字與強調色 ≥ 4.5:1（白天黃銅色因此由 #9A7433 加深為 #7D5C24）
- Windows 視窗改為置中並限制在工作區內（不被工作列蓋住）
- tool/screenshot_windows.ps1：啟動 App 擷取視窗畫面；截圖 docs/screenshots/p0/home-night.png 已目視確認中文明體與配色正確
- 待辦：標題列仍是系統淺色、圖示仍是 Flutter 預設 → 已列為 T1.13
- 驗證：analyze 無問題、17 項測試通過

## 2026-12-11 — T0.4 目錄結構、T0.5 多語系
- T0.4：建立 core / features / ui / l10n 結構並寫入 docs/ARCHITECTURE.md；合併重複的殼層測試
- T0.5：gen-l10n（輸出至 lib/l10n/generated，提交進 git 讓審查者不必先產生）；en、zh、zh_TW 三份 ARB；所有中文變體一律解析為繁中，其餘為英文；LocaleController 可即時切換（尚未持久化，待設定儲存）
- Flutter 3.50 注意：Material / Cupertino 的在地化 delegate 改由 material_ui、cupertino_ui 提供，flutter_localizations 只取 GlobalWidgetsLocalizations
- 原生名稱：Android 桌面名稱用 @string/app_name（中文系統顯示「觀星手帖」，已用 aapt2 驗證）；Windows 視窗標題依系統顯示語言切換；預設視窗 1440×900
- 處理完審查 3a7ee6f 全部 3 項，標為 resolved
- 新增 .gitattributes 統一換行字元
- 驗證：analyze 無問題、6 項測試通過、Windows 與 Android debug 建置成功

## 2026-12-11 — 改名為 Star Note
- 英文名稱由 Stargazer's Notebook 改為 **Star Note**，中文名維持「觀星手帖」（以下較早的紀錄保留舊名）
- Dart 套件 `star_note`、根元件 `StarNoteApp`、Windows 執行檔 `star_note.exe`
- Android applicationId 定案為 `io.starnote.app`（一併處理審查 3a7ee6f 問題 1：在接 Firebase 前定案）
- GitHub 倉庫改名為 geoffreysugs/star-note（舊網址 GitHub 會自動轉址）
- 補裝 Android NDK 28.2.13676358（Flutter 3.50 Android 建置需要）
- 驗證：analyze 無問題、test 2 項通過、Windows debug 與 Android debug APK 皆建置成功（APK 套件名 io.starnote.app、標籤 Star Note）

## 2026-12-11 — 自動接力首次測試（-Once）
- 開發者 Claude 完成 T0.3（3a7ee6f），約 3 分 20 秒；審查者 Claude 審查並 commit 審查檔（8dc96d0），約 50 秒
- 主對話獨立重跑：flutter analyze 無問題、flutter test 2 項通過
- 發現並修正：審查者跑 flutter 時加了管線被權限擋下；開發者的環境沒繼承 ANDROID_HOME。腳本改為啟動時重新載入使用者環境變數，並在提示中要求單獨執行 flutter 指令；已驗證審查者可正常執行 flutter analyze
- 審查意見（open）：applicationId 需在接 Firebase 前定案、App 名稱需中英在地化、release 簽章需改用 key.properties → 下一輪由開發者處理

## 2026-12-11 — T0.3 Flutter 專案骨架
- `flutter create`（package `stargazers_notebook`、org `io.stargazersnotebook`、平台 windows / android）直接建在倉庫根目錄
- `analysis_options.yaml`：flutter_lints + strict-casts / strict-inference / strict-raw-types + 額外規則（avoid_dynamic_calls、discarded_futures、prefer_single_quotes、require_trailing_commas 等）；unawaited_futures 升為 error
- 移除範本計數器；`lib/app.dart` 為空殼 `StargazerApp`（不顯示任何文字，l10n 與主題留給 T0.5 / T0.6）；移除 cupertino_icons（不做 iOS）
- Windows 視窗標題、Runner.rc、Android label 改為 "Stargazer's Notebook"
- .gitignore 補上 Flutter / IDE / Android / Windows 項目
- 驗證：analyze 無問題、test 2 項通過、`flutter build windows --debug` 成功
- 待注意：
  - 本次執行環境未繼承 ANDROID_HOME，Android APK 未建置驗證（manifest label 含撇號，下次有 Android 建置時確認）
  - Flutter 3.50 範本改用 `package:material_ui`（非 `package:flutter/material.dart`），後續程式一律沿用
  - 自動模式無法刪檔，`test/widget_test.dart` 以新內容覆寫保留（測試 debug banner 關閉）

## 2026-12-11 — 開發環境安裝完成
- Flutter 3.50.2（官方 zip，SHA-256 已驗證）→ D:\dev\flutter；Dart 3.14.2
- Android SDK → D:\dev\android-sdk（platform 36、build-tools 37.0.0、platform-tools、emulator、system image android-36 x86_64）；AVD：stargazer_test
- 使用者環境變數：ANDROID_HOME、JAVA_HOME（Android Studio 內建 JBR）、PATH 加入 flutter\bin 與 ~\.local\bin
- Visual Studio 2022 Community 17.14（C++ 桌面開發）、Android Studio
- Claude Code CLI 2.1.341、Gemini CLI 0.73.0
- 注意：sdkmanager 已改用 `platforms/android-36` 斜線格式；分號格式會失敗
- flutter doctor：No issues found
- 下一步：使用者登入 CLI 後啟動自動接力，從 T0.3 開始

## 2026-12-11 — 專案啟動
- 產品名稱定案：Stargazer's Notebook（觀星手帖）
- 建立 git 倉庫、計畫書、設計準則、任務清單、審查流程、自動接力腳本
- 環境檢查：已有 git、Node、Python、VS Code、winget；**缺 Flutter、Android SDK、Visual Studio C++、Claude Code CLI、Gemini CLI** → 已列入 BLOCKERS.md
- 下一步：等 B1 完成後從 T0.2 開始
