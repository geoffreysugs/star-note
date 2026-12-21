# Star NoteWindows 發布與打包指南

本文件說明如何建置 Star Note 的 Windows x64 Release 產物、驗證必備檔案（含 `sn_astro.dll`、`sqlite3.dll` 與全部 `assets/`）、使用 Inno Setup 產生安裝程式，以及未購買程式碼簽章憑證時的 Windows SmartScreen 說明。

---

## 1. 建置環境需求

- **作業系統**：Windows 10（1809 / Build 17763 以上）或 Windows 11（64 位元 x64）
- **Flutter SDK**：已安裝且在 `PATH` 中（見專案 `pubspec.yaml` 的 Dart SDK 需求）
- **Visual Studio 2022**（含「使用 C++ 的桌面開發」工作負載與 Windows SDK）
- **Inno Setup 6**：產生安裝程式用（[jrsoftware.org/isinfo.php](https://jrsoftware.org/isinfo.php)，安裝後確保 `iscc.exe` 在 `PATH` 中或使用完整路徑呼叫）
  - 可選：若希望安裝精靈同時提供繁體中文介面，可將 Inno Setup 官方社群維護的 `ChineseTraditional.isl` 放入 Inno Setup 的 `Languages\` 資料夾；`star_note.iss` 會自動偵測，缺少時會退回英文介面而不中斷編譯。
- **Python 虛擬環境**：`tool\.venv\Scripts\python`（供 Release 產物檢查腳本使用，僅依賴標準函式庫）

---

## 2. 版本號同步方式

每次準備新版本時，以下三個位置的版本號必須保持一致：

| 檔案 | 欄位 | 範例（v1.0.0 build 1） | 說明 |
|---|---|---|---|
| `pubspec.yaml` | `version:` | `1.0.0+1` | Flutter 建置時會自動帶入 `windows/runner/Runner.rc` 的 `FILEVERSION`／`PRODUCTVERSION` |
| `lib/core/update/app_version.dart` | `AppVersion.currentRaw` | `'1.0.0+1'` | App 內版本檢查與「關於」頁顯示用 |
| `packaging/windows/star_note.iss` | `AppVersion` / `AppVersionBuild` | `"1.0.0"` / `"1.0.0.1"` | 安裝程式檔名、控制台程式版本與 EXE 版本資訊 |

改完版本號後，執行自動化同步測試確認三處一致：

```powershell
flutter test test/core/update/app_version_test.dart test/packaging/windows_packaging_test.dart
```

---

## 3. 建置 Windows Release 產物

在專案根目錄執行：

```powershell
flutter build windows --release
```

若已決定公開的版本檢查清單網址（見 `docs/BLOCKERS.md` B14 與 T2.10），請於建置時一併注入：

```powershell
flutter build windows --release --dart-define=STAR_NOTE_UPDATE_URL=https://<your-release-host>/latest.json
```

若要啟用 Firebase 帳號登入與雲端同步（見 `docs/FIREBASE_SETUP.md`），請依 `config/firebase.define.example.json` 在本機準備不進 git 的 `config/firebase.json` 並於建置時注入（沒有這個檔案或未傳入該參數時，會建出純離線版）：

```powershell
flutter build windows --release --dart-define-from-file=config/firebase.json
```

建置完成後，所有執行檔與資源會輸出到 `build\windows\x64\runner\Release\`。

### 必備產物清單

| 路徑（相對於 `Release\`） | 用途 |
|---|---|
| `star_note.exe` | Windows 執行檔（內嵌自繪圖示與版本資訊） |
| `flutter_windows.dll` | Flutter Windows 引擎 |
| `sn_astro.dll` | 由 `hook/build.dart` 編譯的 astronomy-engine C 原生函式庫 |
| `sqlite3.dll` | `sqlite3` 套件原生函式庫（讀取 `catalog.sqlite`） |
| `data\app.so` | Release AOT 編譯後的 Dart 程式碼 |
| `data\icudtl.dat` | Unicode / ICU 資料 |
| `data\flutter_assets\assets\data\catalog.sqlite` | 深空天體與亮星目錄資料庫 |
| `data\flutter_assets\assets\data\skyglow.bin` | 全球光害格網資料 |
| `data\flutter_assets\assets\data\target_notes.json` | 預產 Messier 與光譜代表星解說 |
| `data\flutter_assets\assets\geo\timezones.bin` | 離線座標轉 IANA 時區格網 |
| `data\flutter_assets\assets\content\tutorials\` | 全部 10 篇中英教學 Markdown 與 `index.json` |
| `data\flutter_assets\assets\fonts\` | 打包的 Fraunces、Noto Serif TC、IBM Plex Sans / Mono 字型 |

---

## 4. 驗證 Release 產物與啟動測試

打包前務必執行產物檢查腳本（比對 `pubspec.yaml` 中所有資產與字型、確認無 `.pdb` 或私密金鑰混入，並以隔離的暫存 `APPDATA` 啟動 `star_note.exe` 做 4 秒冒煙測試）：

```powershell
tool\.venv\Scripts\python tool\packaging\verify_windows_release.py --smoke-test
```

預期輸出範例：

```text
Windows release verification OK: 49 files, 47.51 MiB in ...\build\windows\x64\runner\Release
Smoke test OK: star_note.exe stayed healthy for 4.0s with isolated APPDATA.
```

建議另手動開啟 `build\windows\x64\runner\Release\star_note.exe` 快速確認：
1. 首頁正常載入今晚清單、切換外觀（夜／日／紅光）與標題列深淺色正常。
2. 太陽頁（含安全須知與濾鏡檢查）、光譜頁、設定／關於頁可正常進入且無缺字或破圖。

---

## 5. 使用 Inno Setup 產生安裝程式

使用 `packaging\windows\star_note.iss` 編譯 Windows x64 安裝程式：

```powershell
iscc packaging\windows\star_note.iss
```

也可以在命令列覆寫版本號：

```powershell
iscc /DAppVersion=1.0.0 /DAppVersionBuild=1.0.0.1 packaging\windows\star_note.iss
```

輸出位置（位於 `.gitignore` 的 `build\` 下，不會被提交進 git）：

```text
build\windows\installer\StarNote-1.0.0-windows-x64-setup.exe
```

### Visual C++ 執行階段相依性（乾淨 Windows 環境）

Flutter Windows Release 執行檔動態連結 Microsoft Visual C++ 2015–2022 Redistributable (x64)（`msvcp140.dll`、`vcruntime140.dll`、`vcruntime140_1.dll`）。多數 Windows 電腦已預先安裝；若目標電腦為全新安裝系統，可採以下任一方式：

1. **在下載頁提供官方連結**：提醒缺少執行階段的使用者安裝 Microsoft 官方 [Visual C++ Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe)。
2. **選擇性附帶 app-local DLL**：編譯安裝程式時傳入本機 Visual Studio Redist 目錄（例如 VS 2022 的 `VC\Redist\MSVC\<version>\x64\Microsoft.VC143.CRT`）：

```powershell
iscc /DVcRedistDir="C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Redist\MSVC\<version>\x64\Microsoft.VC143.CRT" packaging\windows\star_note.iss
```

### 產生 SHA-256 校驗碼（建議附於發布頁）

```powershell
Get-FileHash build\windows\installer\StarNote-1.0.0-windows-x64-setup.exe -Algorithm SHA256
```

### 可選：免安裝版（Portable ZIP）

若要同時提供免安裝版，將 `build\windows\x64\runner\Release\` 資料夾內的全部檔案壓縮為 `StarNote-1.0.0-windows-x64-portable.zip` 即可（解壓後直接執行 `star_note.exe`）。

---

## 6. Windows SmartScreen 提示與程式碼簽章政策

Star Note 為完全免費開源專案，v1.0 **不購買商業程式碼簽章憑證**。因此首次在 Windows 上執行安裝程式或執行檔時，Windows Defender SmartScreen 會顯示「Windows 已保護您的電腦 / 不明的發行者」警告。

### 給使用者的操作指引（可直接附於發布頁）

- **繁體中文**：
  > Star Note 為免費軟體且未購買商業程式碼簽章憑證，首次執行安裝程式時 Windows 可能會顯示「Windows 已保護您的電腦」提示。確認檔案是從官方發布頁下載（並可核對 SHA-256 校驗碼）後，請點選「**其他資訊**」→「**仍要執行**」即可完成安裝。
- **English**:
  > Star Note is free software distributed without a paid commercial code-signing certificate. On first launch, Windows Defender SmartScreen may show "Windows protected your PC". After confirming you downloaded the file from the official release page (and optionally verifying the SHA-256 checksum), click **More info** → **Run anyway** to proceed.

### 憑證與機密安全規則

- **嚴禁將任何 `.pfx`、`.p12`、`.cer`、`.key`、`.snk` 或簽章密碼放入 git 倉庫**（`.gitignore` 已明確排除這些副檔名，自動化測試也會檢查 `star_note.iss` 不含簽章密碼或私鑰路徑）。
- 若未來決定購買程式碼簽章憑證，請只在本機安全環境或 CI 密鑰環境中，以外部 `signtool` 分別簽署 `star_note.exe` 與 `StarNote-*-windows-x64-setup.exe`。

---

## 7. 安裝行為與使用者資料位置

- **安裝權限**：`star_note.iss` 預設採目前使用者安裝（`PrivilegesRequired=lowest`），不需系統管理員權限即可安裝到 `%LOCALAPPDATA%\Programs\Star Note`；若使用者有系統管理員權限，也可在安裝精靈中改選「為所有使用者安裝」。
- **使用者資料**：地點（`sites.json`）、設備（`equipment.json`）、顯示偏好（`display.json`）、太陽安全確認（`solar_safety.json`）與更新偏好（`update.json`）皆存放於：
  ```text
  %APPDATA%\io.starnote\Star Note
  ```
- **升級與解除安裝**：覆蓋升級與解除安裝皆**刻意保留**上述使用者資料夾，避免升級時遺失觀測地點與器材設定。

---

## 8. 發布前檢查清單

- [ ] `pubspec.yaml`、`lib/core/update/app_version.dart`、`packaging/windows/star_note.iss` 三處版本號一致
- [ ] `flutter analyze` 無警告、`flutter test` 全數通過
- [ ] `flutter build windows --release` 成功
- [ ] `tool\.venv\Scripts\python tool\packaging\verify_windows_release.py --smoke-test` 通過
- [ ] `iscc packaging\windows\star_note.iss` 產出安裝程式並於本機實測安裝與啟動
- [ ] 發布頁附上 SHA-256 校驗碼與 SmartScreen 操作說明
- [ ] 確認 `git status` 無任何憑證、金鑰或建置產物被追蹤
