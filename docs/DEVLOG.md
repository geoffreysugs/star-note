# 開發日誌

（新紀錄加在最上面）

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
