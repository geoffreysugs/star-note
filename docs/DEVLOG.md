# 開發日誌

（新紀錄加在最上面）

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
