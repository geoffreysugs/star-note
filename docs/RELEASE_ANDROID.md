# Star NoteAndroid 發布、簽章與 APK 建置指南

本文件說明如何在純英文路徑（`C:\star`）建置 Star Note 的 Android Release APK / App Bundle（AAB）、如何由使用者自行產生並備份正式簽章金鑰、設定 `android/key.properties`，以及在未設定金鑰時退回 debug 簽章的行為與驗證方式。

---

## 1. 建置環境與 `C:\star` 純英文路徑說明

### 環境需求
- **Flutter SDK**：已安裝且在 `PATH` 中
- **Android SDK & NDK**：已設定 `ANDROID_HOME`（本機已裝 API 36 / build-tools 36.0.0 / NDK 28.2）
- **JDK**：已設定 `JAVA_HOME`（Android Studio 內建 JBR 或 JDK 17/21；`keytool` 位於 `$env:JAVA_HOME\bin\keytool.exe`）

### 為什麼必須在 `C:\star` 建置 Android？
本專案主工作目錄位於含中文字符的路徑（`C:\Users\蘇靖飛\Desktop\STAR NOTE`），Android Gradle 外掛與 NDK/CMake 工具鏈在非 ASCII 路徑下會失敗（見 `docs/BLOCKERS.md` B13）。因此本機已建立純英文路徑的 git worktree `C:\star` 專供 Android 建置使用。

每次準備在 `C:\star` 建置前，請先停止自動接力並把 `C:\star` 切到要發布的 `main` commit：

```powershell
# 1. 先停止 autopilot（關掉執行 scripts/autopilot.ps1 的視窗），避免健康檢查在建置途中切換 C:\star
# 2. 把 C:\star 切到要發布的 main commit 並確認
git -C C:\star checkout --detach main
git -C C:\star log -1 --oneline
git log -1 --oneline main
```

確認最後兩行輸出的 commit hash 相同，再開始建置。

> **注意**：`C:\star\android\key.properties` 若內容錯誤或金鑰檔被移動，autopilot 的 debug APK 健康檢查也會失敗；暫時不用時可以把它改名為 `key.properties.off`。

---

## 2. 產生正式簽章金鑰與安全備份（對應 B6）

> **重要**：正式簽章金鑰必須由**專案擁有者本人**於本機產生並妥善備份，AI 與自動化腳本不得代為產生或存取密碼。遺失金鑰或密碼將無法對已安裝的使用者發布更新版本。

在專案資料夾**以外**的安全位置建立金鑰庫（建議使用 PKCS12 格式的 `.jks`）：

```powershell
keytool -genkeypair -v `
  -keystore C:\Users\<your-user>\Documents\StarNoteKeys\star-note-release.jks `
  -storetype PKCS12 `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000 `
  -alias starnote-upload
```

產生完成後，請立即完成以下備份（對應 `docs/BLOCKERS.md` B6）：
1. 將 `.jks` 檔案備份到至少兩個離線／安全的儲存位置（例如加密隨身碟與受信任的密碼管理員／雲端保險庫）。
2. 將 `storePassword`、`keyPassword`、`keyAlias` 記在密碼管理員中，**不要存放在專案資料夾或聊天紀錄中**。

---

## 3. 設定 `android/key.properties`

`android/app/build.gradle.kts` 會自動讀取 `android/key.properties`：

1. 複製範本檔 `android/key.properties.example` 為 `android/key.properties`（若在 `C:\star` 建置，則放在 `C:\star\android\key.properties`）。
2. 填入你的金鑰庫路徑、別名與密碼：

```properties
storePassword=<你的 keystore 密碼>
keyPassword=<你的 key 密碼>
keyAlias=starnote-upload
storeFile=C:/Users/<your-user>/Documents/StarNoteKeys/star-note-release.jks
```

### 路徑與安全規則
- `storeFile` 可填絕對路徑（Windows 建議用斜線 `/` 或雙反斜線 `\\`），若填相對路徑則相對於 `android/` 資料夾解析。
- `.gitignore` 與 `android/.gitignore` 皆已明確排除 `android/key.properties`、`*.jks`、`*.keystore` 與 `*.key`；**嚴禁將金鑰或密碼提交進 git**。
- **缺少 `android/key.properties` 時的行為**：
  - `flutter build apk --release` 與 `flutter build appbundle --release` 會**自動退回 debug 簽章**，並在 Gradle 輸出印出明確警告：
    `WARNING: android/key.properties not found; Android release build is falling back to debug signing. Do NOT distribute a debug-signed APK or AAB.`
  - 此退回機制僅供本機測試 Release AOT 建置與效能驗證，**絕對不可將 debug 簽章的 APK/AAB 公開散布或上架**。
- **`android/key.properties` 存在但內容不完整或找不到 `storeFile` 時的行為**：
  - Gradle 會直接中止建置並回報缺少哪個欄位或找不到的檔案路徑（不會印出任何密碼），避免誤將未正確簽章的產物當成正式版出貨。

---

## 4. 版本號同步

Android 的 `versionName` 與 `versionCode` 由 `android/app/build.gradle.kts` 自動從 `pubspec.yaml` 的 `version:` 讀取（例如 `1.0.0+1` → `versionName = "1.0.0"`、`versionCode = 1`）。

每次發布前請確認以下位置同步：
- `pubspec.yaml` 的 `version:`
- `lib/core/update/app_version.dart` 的 `AppVersion.currentRaw`

驗證指令：

```powershell
flutter test test/core/update/app_version_test.dart test/packaging/android_packaging_test.dart
```

---

## 5. 建置 Release APK 與 App Bundle（AAB）

切換到純英文路徑 `C:\star` 執行：

### 通用 APK（含全部 ABI，適合直接側載安裝）

```powershell
Set-Location C:\star
flutter build apk --release
```

輸出：`C:\star\build\app\outputs\flutter-apk\app-release.apk`

### 依架構分割 APK（檔案較小，常見手機為 `arm64-v8a`）

```powershell
Set-Location C:\star
flutter build apk --release --split-per-abi
```

輸出：`C:\star\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` 等。

### Google Play App Bundle（AAB）

```powershell
Set-Location C:\star
flutter build appbundle --release
```

輸出：`C:\star\build\app\outputs\bundle\release\app-release.aab`

### 注入版本檢查網址（待 B14 決定後）

```powershell
flutter build apk --release --dart-define=STAR_NOTE_UPDATE_URL=https://<your-release-host>/latest.json
```

### 注入 Firebase 帳號與同步設定（選用，見 `docs/FIREBASE_SETUP.md`）

依 `config/firebase.define.example.json` 在 `C:\star\config\firebase.json` 準備本機設定檔（不進 git），建置時加上 `--dart-define-from-file=config/firebase.json`；沒有這個檔案時會建出純離線版：

```powershell
Set-Location C:\star
flutter build apk --release --dart-define-from-file=config/firebase.json
```

---

## 6. 驗證簽章與產物完整性

### 驗證 APK 簽章（確認為正式憑證而非 Android Debug）

```powershell
& "$env:ANDROID_HOME\build-tools\36.0.0\apksigner.bat" verify --verbose --print-certs C:\star\build\app\outputs\flutter-apk\app-release.apk
```

確認輸出中：
- `Verifies` 成功（v2 / v3 簽章有效）。
- `Signer #1 certificate DN` 為你自己的正式金鑰資訊，**不可為 `CN=Android Debug, O=Android, C=US`**。

### 產生 SHA-256 校驗碼（建議附於發布頁）

```powershell
Get-FileHash C:\star\build\app\outputs\flutter-apk\app-release.apk -Algorithm SHA256
```

### 確認原生函式庫與資產皆已打包
APK 本質為 ZIP 檔，建置後確認內含：
- `lib/arm64-v8a/libsn_astro.so`（與其他目標 ABI 的 `libsn_astro.so`、`libsqlite3.so`）
- `assets/flutter_assets/assets/data/catalog.sqlite`、`skyglow.bin`、`target_notes.json`
- `assets/flutter_assets/assets/geo/timezones.bin`
- `assets/flutter_assets/assets/content/tutorials/` 與 `assets/fonts/`

### 實機安裝與冒煙檢查
1. 以 `adb install C:\star\build\app\outputs\flutter-apk\app-release.apk` 安裝至 Android 實機。
2. 確認今晚清單、太陽頁（安全須知與濾鏡檢查）、光譜頁、設定／關於頁與外觀切換（夜／日／紅光）皆正常運作。
3. 測試地點編輯頁「使用目前位置」：確認先顯示白話隱私說明對話框，同意後可取得座標，拒絕時可正常退回手動輸入。

---

## 7. 權限與隱私摘要

`android/app/src/main/AndroidManifest.xml` 僅宣告以下權限：
- `android.permission.INTERNET`：用於地名搜尋（Nominatim，會送出搜尋文字）、地圖圖磚（OpenStreetMap，伺服器會看到正在瀏覽的地圖範圍）、NOAA／SDO／GONG 太陽活動與影像，以及檢查新版本。
- `android.permission.ACCESS_COARSE_LOCATION`、`android.permission.ACCESS_FINE_LOCATION`（`gps required=false`）：只有在使用者點「使用目前位置」時才請求；App 不會把 GPS 座標送到任何伺服器，只存在本機的 App 私有資料夾。開啟地圖時，圖磚請求會透露大略區域（見上一行）。**不宣告背景定位權限。**

---

## 8. 發布前檢查清單

- [ ] `pubspec.yaml` 與 `lib/core/update/app_version.dart` 版本號一致
- [ ] `flutter analyze` 無警告、`flutter test` 全數通過
- [ ] 已由使用者本人產生正式金鑰並完成離線安全備份（B6）
- [ ] 已在 `C:\star\android\key.properties` 設定正式簽章資訊（且未進入 git）
- [ ] 在 `C:\star` 執行 `flutter build apk --release` 成功且無 debug 簽章退回警告
- [ ] `apksigner verify --verbose --print-certs` 驗證通過且憑證非 `Android Debug`
- [ ] 實機安裝測試通過，並於發布頁附上 SHA-256 校驗碼
- [ ] 確認主倉庫與 `C:\star` 的 `git status` 無任何 `.jks`、`.keystore` 或 `key.properties` 被追蹤
