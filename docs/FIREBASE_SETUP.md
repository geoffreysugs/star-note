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

## 5. 建立本機設定檔（不進 git）

1. 複製範本檔 [`config/firebase.example.json`](../config/firebase.example.json)，將真實數值填入以下任一位置：
   - **Windows 正式安裝 / 執行環境**：`%APPDATA%\io.starnote\Star Note\firebase.json`
   - **Android 執行環境**：App 私有資料目錄下的 `firebase.json`
   - **本機開發測試**：專案根目錄下的 `config/firebase.json`
2. 檔案格式如下：

```json
{
  "projectId": "your-real-project-id",
  "webApiKey": "your-real-web-api-key",
  "googleOAuthClientId": "your-client-id.apps.googleusercontent.com",
  "googleOAuthClientSecret": ""
}
```

3. `.gitignore` 已排除 `config/firebase.json`、`config/firebase.*.json`（僅保留 `config/firebase.example.json`）與 `android/app/google-services.json`。執行 `git status` 時不應看到真實設定檔。
4. 若設定檔不存在，Star Note 會視為「未設定 Firebase」，以純離線模式正常運作；若保留範本裡的 `your-...` 佔位文字，載入器會判定為無效設定而不會送出網路請求。

---

## 6. 安全與隱私說明

- **權杖存放**：登入後的 ID Token 與 Refresh Token 只透過 `SecureStorage` 寫入作業系統安全存放區（Windows Credential Manager / Android Keystore），不進明文 JSON、不進 SQLite、不進日誌。
- **HTTPS 與防重導向**：所有認證請求強制走 `https://` 並關閉 HTTP 重新導向，避免金鑰或權杖被導向第三方主機。
- **錯誤訊息不含敏感資料**：程式中的 `AccountError` 與例外只記錄標準化錯誤代碼（例如 `EMAIL_EXISTS`、`INVALID_LOGIN_CREDENTIALS`），絕不包含密碼、權杖或 API 金鑰。
- **登出清除**：登出時同步刪除安全存放區內的兩份權杖與本機工作階段中繼資料，同時保留本機觀測地點、設備與日誌。

---

## 7. Firestore 安全規則與索引部署（待 T3.8a 補充）

Cloud Firestore 的最小權限規則檔（`firebase/firestore.rules`）、索引設定（`firebase/firestore.indexes.json`）、免費額度估算與部署步驟將於 `T3.8a` 補齊。
