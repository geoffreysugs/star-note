# Firebase 帳號與同步設定指南（對應 BLOCKERS B5）

Star Note 採離線優先設計：即使不設定 Firebase，夜空、太陽、光譜、日誌、成就與匯出功能皆可完全離線使用。
若要啟用多裝置帳號登入（T3.7）與雲端同步（T3.8），請依本指南建立免費的 Firebase 專案並將設定檔放在本機（**絕不進 git**）。

---

## 1. 建立 Firebase 專案（Spark 免費方案）

1. 以你的 Google 帳號前往 [Firebase Console](https://console.firebase.google.com/)。
2. 點選「新增專案（Add project）」，輸入專案名稱（例如 `star-note`）。
3. Google Analytics 可直接關閉（Star Note 不追蹤使用者行為）。
4. 確認方案維持 **Spark（免費，不需信用卡）**，建立專案。

---

## 2. 啟用 Authentication（登入方式）

1. 在左欄選 **Build → Authentication → Get started**。
2. 切到 **Sign-in method** 分頁：
   - 啟用 **Email/Password**（電子郵件與密碼，Email link 不需勾選）。
   - （選用）啟用 **Google** 登入，設定專案支援電子郵件後儲存。

---

## 3. 取得 `projectId` 與 `webApiKey`

Star Note 直接透過 HTTPS 呼叫 Firebase Identity Toolkit REST API 與 Secure Token REST API，不依賴 FlutterFire 原生外掛，因此只需要以下兩個識別值：

1. 在 Firebase Console 左上點齒輪圖示 → **專案設定（Project settings）**。
2. 在 **一般（General）** 分頁找到：
   - **專案 ID（Project ID）** → 填入 `projectId`（小寫英數與連字號，例如 `star-note-12345`）。
   - **網路 API 金鑰（Web API Key）** → 填入 `webApiKey`。
   - 若頁面上「網路 API 金鑰」為空，先點下方「新增應用程式」建立一個任意名稱的 Web App（不需啟用 Hosting），金鑰即會自動產生。

---

## 4. （選用）設定 Google 系統瀏覽器登入（OAuth 2.0 + PKCE `S256`）

若只需 Email/Password 登入，可略過本節並將 `googleOAuthClientId` 與 `googleOAuthClientSecret` 留空。

Star Note 遵循 RFC 8252，以系統瀏覽器搭配本機 `127.0.0.1` 隨機埠 loopback 與 PKCE `S256` 完成 Google 登入，不內嵌 WebView：

1. 前往 [Google Cloud Console → API 和服務 → 憑證](https://console.cloud.google.com/apis/credentials)，切換到同一個 Firebase 專案。
2. 若尚未設定 OAuth 同意畫面，先依提示完成（選「外部」或「測試」，加上自己的測試帳號）。
3. 點 **建立憑證 → OAuth 用戶端 ID**，應用程式類型選 **電腦版應用程式（Desktop app）**（自動允許 `http://127.0.0.1:<隨機埠>/callback` loopback）。
4. 複製產生的：
   - **用戶端 ID** → 填入 `googleOAuthClientId`
   - **用戶端密鑰** → 填入 `googleOAuthClientSecret`（Google 桌面版 OAuth 用戶端在交換授權碼時需要此欄位）

---

## 5. 注入設定值（不進 git）

Star Note 啟動時依序載入設定：
1. **App 內填寫的設定**（一般使用者的做法）：「顯示 → 帳號 → Firebase 設定」填入專案 ID 與網路 API 金鑰（Google 登入的兩欄選填），存在作業系統的安全儲存區，重新開啟 App 後生效。每台裝置各填一次；填過之後會蓋過下面兩種來源，刪除後恢復。
2. **本機覆寫檔**（選用）：Windows `%APPDATA%\io.starnote\Star Note\firebase.json`（任何建置），以及專案根目錄 `config/firebase.json`（僅 debug 建置）。
3. **建置時注入值**（只適合自己用的版本；目前公開版不內建任何專案或金鑰）：透過 Flutter `--dart-define-from-file` 注入。
4. **都沒有**：以純離線模式正常運作，不影響任何觀測功能。

### 5.1 發布建置注入（Windows 與 Android 通用）

1. 複製範本檔 [`config/firebase.define.example.json`](../config/firebase.define.example.json) 為 `config/firebase.json`（或 `config/firebase.define.json`，兩者皆已被 `.gitignore` 排除，**絕不進 git**），填入真實數值：

```json
{
  "STAR_NOTE_FIREBASE_PROJECT_ID": "your-real-project-id",
  "STAR_NOTE_FIREBASE_WEB_API_KEY": "your-real-web-api-key",
  "STAR_NOTE_FIREBASE_GOOGLE_CLIENT_ID": "your-client-id.apps.googleusercontent.com",
  "STAR_NOTE_FIREBASE_GOOGLE_CLIENT_SECRET": ""
}
```

2. 建置時加上 `--dart-define-from-file=config/firebase.json`（若未傳入該參數，會直接建出純離線版）：

```powershell
# Windows 正式版
flutter build windows --release --dart-define-from-file=config/firebase.json

# Android 正式版（在 C:\star 執行，檔案置於 C:\star\config\firebase.json）
flutter build apk --release --dart-define-from-file=config/firebase.json
```

### 5.2 本機開發或單機覆寫檔（選用）

若要在不重新編譯的情況下覆寫 Windows 上的設定，或於本機 `flutter run` 開發測試，可複製 [`config/firebase.example.json`](../config/firebase.example.json)（或直接使用上述 `STAR_NOTE_FIREBASE_*` 鍵名）放到：
- Windows 使用者資料夾：`%APPDATA%\io.starnote\Star Note\firebase.json`
- 本機開發測試：專案根目錄 `config/firebase.json`（僅 debug 建置會讀取；release／profile 版只讀 App 資料夾與建置時注入值）

### 5.3 Git 忽略與驗證規則

- `.gitignore` 已排除 `config/firebase.json`、`config/firebase.*.json`（僅保留 `config/firebase.example.json` 與 `config/firebase.define.example.json` 範本）與 `android/app/google-services.json`。執行 `git status` 時不應看到真實設定檔。
- 若保留範本裡的 `your-...` 佔位文字，載入器會判定為無效設定而不會送出網路請求。

---

## 6. 安全與隱私說明

- **權杖存放**：登入後的 ID Token 與 Refresh Token 只透過 `SecureStorage` 寫入作業系統安全存放區（Windows Credential Manager / Android Keystore），不進明文 JSON、不進 SQLite、不進日誌。
- **HTTPS 與防重導向**：所有認證請求強制走 `https://` 並關閉 HTTP 重新導向，避免金鑰或權杖被導向第三方主機。
- **錯誤訊息不含敏感資料**：程式中的 `AccountError` 與例外只記錄標準化錯誤代碼（例如 `EMAIL_EXISTS`、`INVALID_LOGIN_CREDENTIALS`），絕不包含密碼、權杖或 API 金鑰。
- **登出清除**：登出時同步刪除安全存放區內的兩份權杖與本機工作階段中繼資料，同時保留本機觀測地點、設備與日誌。

---

## 7. Cloud Firestore 啟用、安全規則與索引部署

Star Note 的雲端同步透過 Cloud Firestore REST API v1 讀寫每位使用者的專屬子集合，所有資料皆受「僅限本人（`request.auth.uid == uid`）」規則保護：
- `users/{uid}/sync_records/{docId}`：版本化同步紀錄（地點、設備、顯示設定、非本機偏好、日誌；以軟刪除墓碑取代硬刪除，並由伺服器 `REQUEST_TIME` 指派 `serverTime` 供增量拉取）
- `users/{uid}/sync_thumbnails/{docId}`：選用之日誌照片縮圖（預設關閉；單張嚴格上限 64 KiB，僅接受 `image/jpeg`、`image/png`、`image/webp`）

### 7.1 啟用 Cloud Firestore

1. 在 Firebase Console 左欄選 **Build → Firestore Database → Create database**。
2. 選擇離主要使用地區較近的區域（例如台灣可選 `asia-east1`）。
3. 起始規則先選 **Start in production mode**（預設全部拒絕），建立資料庫。

### 7.2 部署安全規則與索引設定

專案已提供最小權限規則檔與索引豁免設定：
- 安全規則：[`firebase/firestore.rules`](../firebase/firestore.rules)
- 索引設定：[`firebase/firestore.indexes.json`](../firebase/firestore.indexes.json)（免除大型 `payloadJson` 與縮圖 `data` 的單欄索引，節省免費額度並避免索引長度限制；增量查詢使用的 `serverTime ASC, __name__ ASC` 由 Firestore 內建單欄索引自動涵蓋）

可擇一方式部署：

- **方式 A：Firebase Console 手動貼上（免裝 CLI）**
  1. 開啟 **Firestore Database → Rules** 分頁，將 `firebase/firestore.rules` 全文貼上並點 **Publish**。
  2. 開啟 **Firestore Database → Indexes → Single-field** 分頁，新增兩筆免除索引（Exemptions）：
     - Collection group `sync_records`、欄位 `payloadJson`（關閉所有單欄索引）
     - Collection group `sync_thumbnails`、欄位 `data`（關閉所有單欄索引）

- **方式 B：Firebase CLI 部署**
  1. 在本機安裝並登入 Firebase CLI（`firebase login`），指向你的專案（`firebase use <your-project-id>`）。
  2. 確認 `firebase.json` 的 `firestore.rules` 與 `firestore.indexes` 分別指到 `firebase/firestore.rules` 與 `firebase/firestore.indexes.json`，接著執行：

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```

### 7.3 安全規則保護項目摘要

- **嚴格本人隔離**：只有已登入且 `request.auth.uid == uid` 的使用者可存取自己的 `sync_records` 與 `sync_thumbnails`；其他路徑預設全部拒絕。
- **本機偏好不上雲**：規則層再次拒絕 `collection == 'preferences'` 且 `recordId` 以 `local.` 開頭的文件，與用戶端雙重把關。
- **防偽造時間戳**：強制 `serverTime == request.time`，避免裝置時鐘偏差破壞增量游標。
- **容量上限**：單筆 `payloadJson` 上限 256 KiB、單張縮圖上限 64 KiB 且 `byteLength` 須與原始位元組長度一致。
- **防墓碑遺失**：`sync_records` 禁止硬刪除（`allow delete: if false`），確保多裝置皆能收到軟刪除墓碑。

---

## 8. Spark 免費方案額度估算與警示

Cloud Firestore **Spark 免費方案**每日／每月配額（以 Firebase 官方現行公告為準）：

| 資源 | Spark 免費額度 |
|---|---|
| 儲存空間 | 1 GiB |
| 讀取次數 | 50,000 次／天 |
| 寫入次數 | 20,000 次／天 |
| 刪除次數 | 20,000 次／天 |
| 網路流出（Egress） | 10 GiB／月 |

### 單一使用者典型用量估算

假設一位活躍觀測者有 10 個地點、5 套設備、300 筆觀測日誌（共約 320 筆紀錄）：
- **初次完整同步**：約 320 次寫入（或從新裝置拉取約 320 次讀取），僅佔每日免費額度的 **1.6% 寫入 / 0.6% 讀取**。
- **日常增量同步**：Star Note 採增量游標（`serverTime > cursor`）且內容未變時略過寫入；若每天新增 5 筆日誌並在雙裝置同步 10 次，每日約 **20–40 次讀取**與 **5–10 次寫入**（< 0.1% 免費額度）。
- **儲存空間**：320 筆純文字紀錄（平均 ~1.5 KiB）僅約 **0.5 MiB**；若開啟選用縮圖同步且每筆日誌附 1 張 50 KiB 縮圖，300 張約 **15 MiB**（仍僅佔 1 GiB 的 1.5%）。

### 建議警示門檻與節省原則

- **建議警示**：於 Firebase Console → **Usage and billing** 定期檢視配額；若單日讀取超過 **35,000 次（70%）** 或寫入超過 **14,000 次（70%）**，應檢查是否有異常重試或過於頻繁的手動同步。
- **預設不傳原圖**：日誌照片預設只存本機；只有在確實需要跨裝置看縮圖時才開啟 64 KiB 縮圖同步，可大幅節省儲存與每月 10 GiB 流出配額。
- **離線與退避**：同步引擎在收到 HTTP `429`（`RESOURCE_EXHAUSTED`）時會自動依 `Retry-After` 或指數退避暫停重試，不會在無網路或超額時連續刷請求。
