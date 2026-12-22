# 開發架構

> 2026-12-14 由 Claude 依使用者要求訂定：整個 App 到 P5 的架構與模組藍圖。
> **agy 可以視情況調整**（規則見文末「怎麼調整這份架構」）。調整後更新本檔並在 DEVLOG 說明原因。
> 產品範圍與決策以 `docs/PROJECT_PLAN.md` 為準；任務順序以 `docs/TASKS.md` 為準；視覺以 `docs/design/DESIGN.md` 為準。

## 1. 分層

```
lib/
  main.dart / app.dart     進入點、根元件（主題、語系、頂層導覽）
  core/                    與畫面無關的邏輯（純 Dart + FFI，可單元測試、可在 isolate 跑）
  features/<功能>/         各功能的畫面與 Controller（ChangeNotifier）
  ui/                      跨功能共用的主題、格式化與元件
  l10n/                    ARB 與產生的程式
```

依賴方向只能往下：`features → ui → core`，`features` 之間不互相 import（要共用就往 `ui/` 或 `core/` 搬）。
`core/` 不得 import `package:flutter/material`、`widgets` 等 UI 套件（`foundation` 的 `ChangeNotifier` 例外不放 core，Controller 放 features）。

## 2. 模組藍圖（現況 + 規劃）

| 模組 | 位置 | 內容 | 狀態 |
|---|---|---|---|
| 天文計算 | `core/astro/` | FFI（astronomy-engine）、太陽月亮行星、晨昏、升落中天、大氣質量 | P0 完成 |
| 目錄資料 | `core/data/` | catalog.sqlite（drift 唯讀，記憶體 VFS）、光害圖 skyglow.bin | P1 完成 |
| 地點 | `core/geo/` | 時區四元樹與規則、ObservingSite/SiteBook、地名搜尋、地圖圖磚與快取 | P1 完成 |
| 設備 | `core/equipment/` | EquipmentProfile/Book/Presets、太陽濾鏡與光譜設備欄位 | P1 完成 |
| 天空與評分 | `core/sky/` | 天空亮度模型、能見度評分 | P1 完成 |
| 規劃 | `core/plan/` | TonightPlan、NightScheduler 整晚行程 | P1 完成 |
| 顯示設定 | `core/settings/` | 外觀、紅光亮度、字級 | P1 完成 |
| 教學內容 | `core/content/` | 教學目錄解析與驗證；P2 加預產目標解說 `target_notes` | P1 完成 / P2 擴充 |
| 太陽 | `core/solar/` | 白天太陽高度與時段、濾鏡安全閘門、NOAA SWPC、SDO/GONG、日食凌日 | P2 |
| 光譜 | `core/spectrum/` | OBAFGKM 巡禮、特殊光譜目標、A0V 標準星配對、光譜極限星等、譜線資料 | P2 |
| 天氣 | `core/weather/` | Open-Meteo、透明度/視寧度估算、出門指標 | P2 |
| 匯出 | `core/export/` | CSV（UTF-8 BOM）、PDF；P5 加 Stellarium / SkySafari / N.I.N.A. | P2 / P5 |
| 版本檢查 | `core/update/` | 讀遠端版本資訊、節流、離線靜默 | P2 |
| 使用者資料庫 | `core/store/` | drift `user.sqlite`：地點、設備、日誌、成就、偏好；含遷移 | P3 |
| 日誌與成就 | `core/journal/` | 觀測紀錄、照片路徑（只存本機）、成就規則 | P3 |
| 同步 | `core/sync/` | 變更追蹤、衝突處理、遠端介面（Firebase 實作） | P3 |
| 帳號 | `core/account/` | 登入狀態、權杖保存 | P3 |
| 通知 | `core/notify/` | 提醒規則（明晚晴朗＋新月、天象開始前…）；平台通知轉接 | P3 |
| 安全儲存 | `core/secure/` | API 金鑰、權杖：Windows Credential Manager（FFI） | P4 |
| AI | `core/ai/` | Claude API 客戶端（使用者自帶金鑰）、以引擎數據為依據的提示組裝 | P4 |
| 自然語言輸入 | `core/nlp/` | 規則解析「今晚 / 明天 / 週末 / 地名」，複雜句交給 AI | P4 |
| 天象 | `core/events/` | 流星雨、合相、掩星、衝日、最大距角、彗星、衛星過境 | P5 |
| 攝影計算 | `core/imaging/` | NPF、曝光建議、視野構圖、視野模擬 | P5 |

畫面：`features/tonight`（首頁清單）、`location`、`equipment`、`settings`、`solar`、`spectrum`、`tutorials`、`journal`、`account`、`ai`、`events`、`imaging`、`debug`。
頂層導覽在 P2 收斂為四個主模組：夜空、太陽、光譜、教學（T2.13），P3 加日誌與帳號入口。

## 3. 共通做法（新模組照這個寫）

**時間與角度**
- `core/` 內一律 UTC `DateTime`；當地時間只在顯示層、依地點的 IANA 時區（`TimeZoneRules`）換算，不用裝置時區。
- 角度一律「度」，命名標單位（`altitudeDeg`）。

**狀態管理**：沿用目前的 `ChangeNotifier` Controller + `InheritedWidget` / `InheritedNotifier` Scope（`EquipmentScope`、`LocationScope`、`DisplayScope`）。
不引入 Riverpod（PROJECT_PLAN 原本寫 Riverpod，實作後確定這套已夠用且少一個相依；要改需先在 DEVLOG 說明理由）。

**本機儲存**
- P1–P2：每類設定一個 JSON 檔，放在 App 資料夾（Windows `%APPDATA%\io.starnote\Star Note`），原子寫入，讀壞的檔改名保留，不覆蓋使用者資料。
- P3 起：使用者資料搬到 drift `user.sqlite`（`core/store/`），以 `schemaVersion` + migration 管理；第一次啟動把舊 JSON 匯入並保留原檔。
- 目錄資料（catalog.sqlite）是唯讀資產，與使用者資料分開。

**網路服務**（Nominatim、OSM 圖磚、NOAA、SDO/GONG、Open-Meteo、版本檢查、Firebase、Claude API）
- 用 `dart:io` `HttpClient`，不加 http 套件；每個服務一個類別，對外是介面，測試注入假實作，**測試不連網**。
- 必備：逾時、識別用 User-Agent、遵守對方使用政策（頻率限制）、本機快取與「資料時間」、離線時降級顯示快取或明確提示，不丟例外到畫面。
- 錯誤一律轉成型別化的結果（成功 / 離線 / 服務錯誤），由畫面決定怎麼說。

**Flutter 外掛（plugin）**：Windows 建置外掛需要「開發人員模式」（symlink），目前沒開（見 BLOCKERS B15）。
所以**優先用純 Dart 或 FFI**（例如 Credential Manager 用 `advapi32` FFI、帳號與 Firestore 用 REST），真的需要外掛時任務標 `[!]` 等 B15。

**帳號與同步（P3）**：Firebase 照計畫，但走 REST API（Identity Toolkit + Firestore REST），不依賴 FlutterFire 外掛；
本機資料庫是唯一真實來源（離線優先），同步層把變更（`updatedAt`、刪除墓碑）推拉到遠端，衝突以「每筆最後寫入者勝」，日誌照片只同步縮圖（可選）。
Firebase 專案由使用者自備：在 App 內填入（`UserFirebaseConfigStore`，存安全儲存區，優先於設定檔與建置注入值），重新開啟後生效；設定檔與金鑰不進 git（B5）。

**AI（P4）**：數字只來自計算引擎，AI 只負責解讀與文字；提示裡放引擎算好的數據，要求不得自行產生位置與時間。
金鑰只存本機安全儲存，不上傳；太陽相關回答一律附安全提醒；無金鑰時用規則式推薦。

**安全**：所有太陽功能經過濾鏡安全閘門（`core/solar/`），沒有合格濾鏡就不給望遠鏡建議；AI、教學、匯出也一樣。

**多語系與文案**：所有使用者可見字串進 ARB（zh_TW、zh、en 三份）；口吻照 DESIGN.md（平實、不驚嘆、不用 emoji）。

**測試**
- `core/` 每個公開功能有單元測試；天文數值對照 Skyfield / JPL / USNO 參考值。
- 畫面有元件測試，含 360dp 手機與 1440px 桌機兩種寬度、紅光模式零綠藍逐像素檢查。
- 大量計算放 isolate，並有效能測試。

## 4. 目錄

```
native/astronomy/        astronomy-engine C 原始碼（MIT）與 sn_astro.c 介面；hook/build.dart 編譯
assets/
  fonts/                 字體（OFL）
  content/tutorials/     教學文章（index.json + <id>/{zh_TW,en}.md）
  data/                  catalog.sqlite、skyglow.bin、target_notes.json 等預處理資料
  geo/                   座標 → 時區四元樹（ODbL）
tool/                    Python 預處理、參考值產生、圖示、狀態網頁（tool/dashboard）
packaging/windows/       Inno Setup 安裝程式腳本（P2）
test/                    對應 lib/ 的目錄結構；integration_test/ 放實機截圖與跨平台比對
```

## 5. 怎麼調整這份架構（agy 可以做，但要留紀錄）

可以自己決定：
- 拆分、合併、重新排序、新增任務（含加〔支線:名稱〕讓支線並行），改寫任務的範圍與完成條件。
- 調整模組位置、類別設計、選用的純 Dart 做法；發現更好的做法時改本檔。
- 把太大的任務拆小（一次做不完的就拆）。

做法：改 `docs/TASKS.md` / 本檔，DEVLOG 最上方加一段，標題加「〔調整〕」，寫清楚改了什麼、為什麼；已完成 `[x]` 的任務不刪。

不能自己決定（寫進 `docs/BLOCKERS.md` 等使用者）：
- PROJECT_PLAN §0 的產品決策、各階段範圍（v1.0 前不做 P3 之後的功能）、平台、收費。
- 太陽安全規則、隱私原則、金鑰處理方式、AGENTS.md 的規則。
- 需要使用者帳號、金鑰、付費、或在電腦上改設定（例如開發人員模式）的事。
