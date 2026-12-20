# 任務清單

狀態：`[ ]` 未開始 · `[~]` 進行中 · `[x]` 完成 · `[!]` 被阻擋（見 BLOCKERS.md）
規則：由上而下做；每完成一項就 commit。到 P5 的任務已全部列出（2026-12-14），開發架構見 `docs/ARCHITECTURE.md`；agy 可依實際情況拆分、合併、調整順序或新增任務，規則見 ARCHITECTURE.md §5。

## P0 技術驗證

### 環境
- [x] T0.1 安裝 Flutter SDK、Android Studio（含 SDK / 模擬器）、Visual Studio 2022 C++
- [x] T0.2 `flutter doctor` 全綠（Flutter 3.50.2 / Dart 3.14.2 / Android SDK 37 / VS 2022 17.14）

### 專案骨架
- [x] T0.3 `flutter create` 專案（org: `io.starnote`，平台 windows, android），設定 analysis_options（嚴格 lint）
- [x] T0.4 目錄結構：`lib/core`（計算、資料）、`lib/features/<功能>`、`lib/ui`（主題與元件）、`test/`、`tool/`（Python 預處理）
- [x] T0.5 多語系：gen-l10n、`app_zh_TW.arb` / `app_en.arb`、語言切換
- [x] T0.6 主題：依 DESIGN.md 建夜間 / 白天 / 紅光三套 ThemeData 與色彩 token；字體打包（Fraunces、IBM Plex Sans/Mono、Noto Serif/Sans TC）並確認授權（OFL）
- [x] T0.7 CI：GitHub Actions（ubuntu）跑格式、l10n 產生檔一致性、analyze、test；Windows / Android 建置由本機 autopilot 驗證

### 天文計算引擎
- [x] T0.8 引入 astronomy-engine C 原始碼（標記版本與 MIT 授權），以 CMake 編譯給 Windows 與 Android，Dart FFI 綁定（ffigen）（v2.1.19 + 自寫 C 介面 sn_astro.c；改用 Dart build hook + native_toolchain_c 自動編譯，取代 CMake/ffigen，Windows dll 與 Android 三種 ABI .so 已驗證）
- [x] T0.9 Dart 封裝層 `AstroEngine`：太陽/月亮/行星 赤經赤緯、地平座標（含大氣折射）、升起/中天/落下（lib/core/astro/astro_engine.dart）
- [x] T0.10 晨昏蒙影計算（民用/航海/天文），含極晝極夜的處理（night.dart NightWindow：含極晝、極夜、白夜分級 Darkness）
- [x] T0.11 月相、月亮照度、目標與月亮角距（MoonState、nextMoonQuarter、angularSeparationDeg）
- [x] T0.12 恆星/深空天體（J2000）→ 觀測時刻的地平座標（歲差、章動）（fixedHorizon 批次：一次旋轉矩陣處理整批）
- [x] T0.13 大氣質量（Kasten–Young 公式）（types.dart airmass）
- [x] T0.14 對照測試：用 Python（Skyfield + DE440）產生 ≥50 組地點×時間的參考值存成 JSON 測試夾具；Dart 測試驗證位置 < 1′、日出日落 < 1 分鐘；涵蓋台北、雪梨、特羅姆瑟（極區）、跨日界、DST 地區（改用 DE421：DE440 檔案 114 MB、此精度差異可忽略；7 地點 × 5 日期，70 組位置 + 35 夜；實測最差：行星 12″、恆星 22″、晨昏 46 秒；換日線/DST 不需另測，內部全用 UTC）
- [x] T0.15 效能：一次計算 3000 個天體整晚（每 10 分鐘一點）在中階 Android 上 < 1 秒（用 isolate）（桌機 216,000 筆 24 ms；已驗證可在背景 isolate 執行；Android 實機待 T0.17 一併量）

### 驗證收尾
- [x] T0.16 簡單的除錯頁：輸入時間地點，列出太陽、月亮、行星資料（給審查用）（首頁「星曆核對」→ lib/features/debug/；時差手填，時區資料庫待 T1.3）
- [x] T0.17 Windows 與 Android 實機/模擬器跑出相同結果，截圖存 `docs/screenshots/p0/`（integration_test/device_test.dart + flutter drive；678 筆數值與 golden 比對，Windows 差 0、Android x86_64 模擬器最大 8.5e-14°；ARM 實機速度待有手機時補量）

## P1 核心清單 (v0.5)
- T1.3 地點（拆成以下子任務）
  - [x] T1.3a 時區解析：座標 → IANA 時區（離線四元樹，timezone-boundary-builder 2026f，ODbL）、夏令時間與當地時間 ↔ UTC（package:timezone）（lib/core/geo/；邊界附近精度約 1.6 km，公海用經度時區）
  - [x] T1.3b 地點資料模型與常用地點（儲存、新增/改名/刪除、手動輸入座標與海拔、可手動改時區）+ 地點選擇頁（ObservingSite / SiteBook 存成 JSON 檔 sites.json，原子寫入、讀不出的檔改名保留；座標可填小數或度分秒；時區依座標自動判斷或手填 IANA；資料夾 Windows %APPDATA%\io.starnote\Star Note、Android filesDir 經 MainActivity channel，不用 plugin）
  - [x] T1.3c 地名搜尋（Nominatim：遵守使用政策——每秒 ≤ 1 次、識別用 User-Agent、不自動完成、結果快取；顯示 © OpenStreetMap 標示）（lib/core/geo/place_search.dart NominatimPlaceSearch：全 App 共用一個實例排隊限速、同查詢合併、LRU 50 筆記憶體快取（依語言分）、失敗不快取；dart:io 直連不加套件；編輯頁「用地名搜尋」→ 搜尋頁按 Enter/按鈕才送出，選結果填入座標，名稱空白時帶入；海拔需自填；Android 加 INTERNET 權限）
  - [x] T1.3d 地圖點選（flutter_map + OSM 圖磚，遵守圖磚使用政策並標示來源）（lib/core/geo/map_tiles.dart 封裝 OSM 圖磚政策與座標正規化、三套外觀圖磚濾鏡；lib/features/location/map_picker_page.dart 地圖點選頁：自繪黃銅十字準星、縮放與置中控制、自動解析時區、離線/圖磚錯誤提示、© OpenStreetMap 標示與隱私說明；編輯頁加入「在地圖上點選」入口；測試以記憶體假 TileProvider 注入不連網）
  - [x] T1.3e Android GPS 定位（權限說明與拒絕時的處理）[important]（`android/app/src/main/AndroidManifest.xml` 宣告 `ACCESS_COARSE_LOCATION`/`ACCESS_FINE_LOCATION` 與 `gps required=false`、不宣告背景定位；`MainActivity.kt` 以原生 `LocationManager` 實作 `io.starnote/location` MethodChannel，免外掛支援權限查詢／申請／永久拒絕判斷、單次定位逾時與最近快取降級、系統設定跳轉與 `onDestroy` 清理；`lib/core/geo/device_location.dart` 封裝 `DeviceLocationService`/`AndroidDeviceLocationService`；`SiteEditorPage` 於 Android 顯示「使用目前位置」，申請前必先呈現白話隱私說明對話框，拒絕／永久拒絕／關閉定位服務／逾時皆提供內嵌指引與設定捷徑，約略定位與缺海拔各別提示；中英三份 ARB 16 組鍵與 17 項單元／元件／紅光逐像素測試）
- [x] T1.5 設備檔與設定精靈（常見器材預設清單）（lib/core/equipment/ EquipmentProfile/EquipmentBook/EquipmentPresets 12 種常見器材/FileEquipmentStore 存 equipment.json，轉接 ObservabilityModel 的 Instrument 與太陽濾鏡標記；lib/features/equipment/ EquipmentController/EquipmentPage/EquipmentEditorPage/三步驟 SetupWizardPage 地點→設備→經驗程度；含多語系與 23 項單元/元件測試）
- [x] T1.7 清單頁：今晚總結卡、篩選、排序、新手/進階模式（lib/core/plan/tonight_plan.dart 整合 CatalogDatabase/SkyGlowAtlas/AstroEngine/ObservabilityModel/NightScheduler 產出完整夜空計畫與查詢；lib/features/tonight/ TonightController、TonightPage、TonightSummaryCard 含 NightTimeline 與前三推薦、TonightTargetRow 含 AltitudeSparkline 與新手白話/進階星表雙模式、分類與可見性篩選、五種排序與日期切換；取代 _PlaceholderHome 成為首頁；中英 l10n 與 12 項單元/元件測試）
- [x] T1.8〔支線:timeline〕時間軸元件（晨昏色帶 + 目標可見時段）與高度 sparkline（lib/ui/timeline/：TwilightTimeline 從太陽下中天向兩側拆五階晨昏色帶、涵蓋白夜與極晝極夜、IANA 時區含半小時與 DST 整點刻度；NightTimeline 目標可見區間、黃銅排定時段、最高高度刻線、30 秒緩移「現在」指標；AltitudeSparkline 0°–90° 真實比例高度曲線、地平線交點內插與最高點標記；紅光模式零綠藍像素像素級驗證通過）
- [x] T1.9 目標卡片與詳細頁（升級 TonightTargetRow 星表卡片：加入細分類型／視大小／最高仰角與時間一行摘要及詳情導覽；新增 lib/features/tonight/target_detail_page.dart 觀測手帖詳細頁：中英文雙名與細分類型、平實觀測筆記與預期視覺／限制說明、單目標 NightTimeline＋全寬 AltitudeSparkline＋線性內插升落／中天／完整可見時段與排程、新手白話與進階星表雙模式帳本切換、逐時高度／方位／大氣質量／評分表；中英 l10n 66 項與 7 項單元／元件／紅光像素測試）
- [x] T1.11〔支線:display〕紅光模式與大字體模式（lib/core/settings/ DisplaySettings/TextSizeMode（100%/125%/145%）/FileDisplayStore 存 display.json；lib/ui/theme/ Palette.redScaled 35%–100% 純紅無綠藍調光、RedLightFilter 圖片單色紅光濾鏡、mapTileColorMatrix 連動紅光亮度與 SliderTheme；lib/features/settings/ DisplayController/DisplayScope/DisplayPage 含外觀切換、紅光亮度滑桿與暗空預設、字級與即時預覽；TonightPage AppBar 紅光一鍵切換與顯示入口；修正 360dp 特大字體三處溢位；中英 l10n 與 20 項單元／元件／逐像素紅光／360dp 特大字體測試）
- [x] T1.12 UI 審美全面檢查（DESIGN.md 清單）+ 截圖（補齊 AppTheme 浮層元件 dialog/popupMenu/snackBar/tooltip/checkbox/switch 細線小圓角零陰影與紅光安全主題；TonightTargetRow 名稱改襯線 titleMedium、修正偏離 5 階字級之 13/18px；修正 360dp 手機寬度在 TonightPage AppBar、TonightSummaryCard 評級列與 TonightTargetRow 進階 _FigurePair 的溢位；LocationsPage 補上 680px 欄寬；新增 test/ui/design_audit_test.dart 16 項自動化審美/文案/雙尺寸/紅光像素測試；以 integration_test/p1_screenshots_test.dart + test_driver/p1_screenshots.dart 擷取 10 張實機截圖存 docs/screenshots/p1/ 並逐張目視驗收）
- [x] T1.13〔支線:icon〕App 圖示（目前只做 Windows .ico；Android 自適應圖示等手機版開發時再做，依 DESIGN.md 自繪，不用 Flutter 預設）；Windows 標題列依外觀切換深/淺色（DwmSetWindowAttribute DWMWA_USE_IMMERSIVE_DARK_MODE，經 platform channel）（tool/icon/build_windows_icon.py 依 DESIGN.md 色票產生 16–256 七尺寸 PNG-backed windows/runner/resources/app_icon.ico；Windows runner 新增 io.starnote/window channel setDarkTitleBar 呼叫 DwmSetWindowAttribute 20/19，lib/features/settings/window_chrome.dart + AppearanceController 自動同步夜/紅→深色、日→淺色）

## 開發工具
- [x] TD.1〔支線:dashboard〕狀態網頁改白話（`tool/dashboard/`；使用者 2026-12-13 要求，交給 agy 寫）（`server.py` 白話翻譯 `live.log`、頁首主線與各支線一句總結、`autopilot.log` 狀態說明、`watchdog.jsonl` 自主運行檢查與逾時 15 分鐘警示；`modules.json` 模組中文名；`index.html` 沿用 TD.2 米白石板藍版面顯示；`test_server.py` 21 項單元測試）
  - 使用者常用手機遠端看這頁，看不懂 `read_file Path=C:\...` 這種原始事件。目標：不懂程式的人一眼看懂「現在在做什麼、進度如何、有沒有出問題」。
  - 「這一輪正在做什麼」：把 live.log 的事件翻成白話中文，例如「正在看：地點頁 › locations_page.dart」「正在修改：…」「正在跑測試（flutter test）」「正在檢查程式（flutter analyze）」「正在建置 Windows 版」「提交了 commit：<訊息>」「被權限擋下：<指令>」。路徑去掉專案根目錄與 `.lanes\<名稱>\`；檔案所屬模組用 `modules.json` 的中文名稱；不認得的事件照原樣顯示。agy 說的話（say）保留。
  - 頁首加一句白話總結，從 TASKS.md 的 `[~]`、autopilot.log 與 live.log 推出，例如「主線：agy 正在做 T1.3d 地圖點選（已 12 分鐘，剛跑完測試）」；支線各一句。
  - autopilot.log 常見狀態（等待到…、執行失敗、被拒絕、額度用完、看門狗重新啟動）旁加一小段白話說明它代表什麼、需不需要使用者處理。
  - 新增「自主運行檢查」區塊：讀 `logs/autopilot/watchdog.jsonl`（看門狗在每次額度重置後與登入時各寫一行，含 next_check 下次檢查時間，格式見 `scripts/watchdog.ps1`），顯示最後一次檢查時間、每條線在不在跑、最近 24 小時自動重啟的次數與原因；過了 next_check 15 分鐘還沒有新紀錄要明顯標示「看門狗沒有在跑」。canary 線（只寫心跳的測試線）標明「測試用，不做事」。
  - 翻譯邏輯寫在 `server.py`（Python 標準函式庫，不加套件），並寫 `tool/dashboard/test_server.py`（unittest，結尾 `unittest.main()`，用 `python tool/dashboard/test_server.py` 執行）測試翻譯與總結。
  - 樣式沿用現有頁面（DESIGN.md 的去 AI 味：不要 emoji、漸層、圓角卡片陰影）；手機寬度要能看。不要改 `scripts/`，不要動 App 程式（lib/、test/）。這是開發工具，不需要 l10n。
  - 驗證：`python tool/dashboard/test_server.py` 全過；`flutter analyze` 照常無警告。
  - 2026-12-13 使用者已請 Claude 改版（TD.2）：米白底、深炭灰字、唯一強調色深石板藍、極細邊框、SVG 線條圖示，「程式架構」已刪除，改成「開發進度」與「開發歷程」（`progress.py`）。TD.1 只加白話內容，**沿用這套樣式，不要改回深色、不要加回程式架構**。
- [x] TD.2〔支線:dashboard〕狀態網頁美化，手機優先（使用者 2026-12-13 要求；由 Claude 在對話中完成：米白底、單一強調色、程式架構改成開發進度與開發歷程）
  - 使用者主要用**手機**經 Tailscale 看（約 390px 寬），桌機寬螢幕是次要。先設計手機版，再放寬。
  - 版面：最上面是「一眼看懂」區——每條線一張狀態列（主線、各支線、canary）：大字的白話狀態＋已經多久＋用的模型，狀態用顏色點區分（進行中／等待額度／停止／出錯）；接著是 agy 額度（Gemini、Claude 兩組，5 小時與每週）與今日進度（commit 數、完成任務數）。
  - 次要資訊（即時步驟、紀錄、最近 commit、程式架構、套件）改成可收合的區塊，預設收起，點標題展開；手機上不要左右捲動。
  - 視覺照 `docs/design/DESIGN.md` 的夜間主題色彩與字體（IBM Plex Sans / Mono；字型檔在 assets 裡的話由 server.py 提供，不要連外部 CDN）；去 AI 味：不要 emoji、漸層、玻璃擬態、到處圓角卡片加陰影、紫藍配色。數字用等寬字、對齊。
  - 觸控友善（可點區域至少 44px）、字級手機上至少 14px、深色背景對比足夠（WCAG AA）。
  - 頁首顯示資料更新時間；連不上伺服器時有明顯但不刺眼的提示。
  - 保留既有功能：任務進度的階段可點開看每個任務、任務可再點開看完整說明（使用者要看 TD.1 這類規格）；程式架構可點模組看檔案。
  - 「模型與今日用量」要顯示每條線**實際**在用的模型（從 runs.jsonl 最近一筆），Gemini 用完改用 agy Claude 時要看得出來。
  - 完成後用 DESIGN.md 的審美檢查清單檢查一次並記在 DEVLOG；`python tool/dashboard/test_server.py` 全過。

## 支線 data：資料與演算法
（由 `autopilot.ps1 -Lane data` 在 .lanes/data、分支 lane/data 開發；主線跳過。依序做，後面的依賴前面的成果。）
- [x] T1.1 資料預處理：OpenNGC → Messier/NGC/IC/Caldwell JSON；HYG → 亮星（含光譜型）；中文名稱對照表（人工校對清單另列） 〔支線:data〕（tool/catalog/build_catalog.py → assets/data/dso.json 12,119 筆、stars.json V≤6.5 共 8,920 顆；中文名 170 筆草稿，校對清單 docs/data/NAMES_ZH_REVIEW.md；M102 採 NGC 5866）
- [x] T1.2 資料打包為 SQLite 資產（drift），版本化 〔支線:data〕（tool/catalog/build_sqlite.py → assets/data/catalog.sqlite 2.4 MB；lib/core/data/catalog_database.dart 以記憶體 VFS 唯讀開啟；PRAGMA user_version = 結構版本，meta.data_version = 內容雜湊）
- [x] T1.4 光害估算（依地點，資料來源與授權待查） 〔支線:data〕（Falchi 2016 World Atlas，CC BY-NC 4.0；tool/skyglow/build_skyglow.py → assets/data/skyglow.bin 3′ 格網 3.0 MB；lib/core/data/sky_glow_atlas.dart 查詢、lib/core/sky/sky_brightness.dart 換算 mag/arcsec²、Bortle、肉眼極限星等，可由使用者以 Bortle 或 SQM 覆寫）
- [x] T1.6 評分模型 v1（高度、天空亮度 vs 表面亮度、設備極限星等、月光）+ 單元測試 〔支線:data〕（lib/core/sky/sky_model.dart：K&S 1991 月光 + 暗空 + 曙暮光近似；lib/core/sky/observability.dart：點光源極限星等與延伸天體對比閾值的能見餘裕 → 0–100 分與主要限制因素；說明 docs/data/SCORING.md）
- [x] T1.10 整晚行程排序演算法 〔支線:data〕（lib/core/plan/night_schedule.dart：可行時段（整段分數 ≥ 門檻、轉向 + 等待）→ 貪婪法（急迫加權，先看快落下的）+ 局部搜尋；說明 docs/data/SCHEDULING.md）

## 支線 content：教學中心內容（PROJECT_PLAN §4.10）
（由 `autopilot.ps1 -Lane content` 在 .lanes/content、分支 lane/content 開發；主線跳過。原創撰寫，不複製官方文件文字，附官方連結；
截圖要自製，目前無法安裝這些軟體，先在內文標記 `<!-- screenshot: 說明 -->` 待補。軟體版本與選單名稱以官方文件為準，寫出參考的版本。）
- [x] TC.1 教學內容格式：assets/content/tutorials/<id>/{zh_TW,en}.md + index.json（id、軟體、分類、新手/進階、預估時間、相依教學、官方連結、適用版本）；Dart 載入與驗證測試（兩種語言都齊、連結格式、相依存在）；寫入 docs/CONTENT_GUIDE.md 〔支線:content〕
- [x] TC.2 太陽觀測安全指南（濾鏡種類：白光太陽膜/Hα/Ca-K、物鏡端 vs 目鏡端太陽濾鏡的危險、檢查破損、尋星鏡加蓋、兒童看管）[important] 〔支線:content〕
- [x] TC.3 SharpCap 入門：相機連線、曝光與增益、直方圖、行星/月球錄影（SER）、極軸校正 〔支線:content〕
- [x] TC.4 PHD2 入門：設備連線、校準、導星曲線判讀、常見問題（DEC 反向間隙、星點遺失） 〔支線:content〕
- [x] TC.5 N.I.N.A. 入門：設備設定、構圖與 Plate Solving、自動對焦、拍攝序列 〔支線:content〕
- [x] TC.6 ASTAP：安裝星表、與 N.I.N.A. 搭配、解析失敗排查 〔支線:content〕
- [x] TC.7 AutoStakkert! 行星/月面幸運成像疊圖 + RegiStax/ImPPG 銳化概要 〔支線:content〕
- [x] TC.8 Siril 深空處理：校準幀（Dark/Flat/Bias）、疊圖、去背景、拉伸 〔支線:content〕
- [x] TC.9 BASS Project 光譜處理入門：波長校正、儀器響應、譜線辨識 〔支線:content〕
- [x] TC.10 工作流程教學：「今晚拍 M42」（極軸 → 導星 → 構圖序列 → 疊圖）串接前面各篇；疑難排解索引（症狀 → 原因 → 解法） 〔支線:content〕

## P2 v1.0
太陽模組 · 光譜模組 · 天氣 · 匯出 CSV/PDF · 教學中心第一批（SharpCap、PHD2、N.I.N.A. 入門）· 預產 AI 解說（Messier + 光譜代表星）· 發布準備（release 簽章改讀 `android/key.properties`，金鑰與密碼不進 git；App 內版本檢查）

- [x] T2.1 太陽觀測核心與濾鏡安全閘門（`native/astronomy/sn_astro.c` + `lib/core/astro/` 補齊日食與水星／金星凌日 FFI 綁定，native version 升至 2；`lib/core/solar/solar_day.dart` 計算白天太陽高度曲線、日出日落與 > 20° 最佳時段，涵蓋極晝／極夜／低冬陽／南半球；`solar_safety.dart` 實作 `SolarSafetyGate` 強制檢查安全須知確認與合格太陽濾鏡 `solarWhiteLight`/`solarHAlpha`/`solarCaK`，明確拒絕夜間 Hα 等非太陽濾鏡並標示混淆風險，含 `FileSolarSafetyStore` 原子寫入 `solar_safety.json`；`solar_activity.dart` 實作 NOAA SWPC 活躍區／Wolf 黑子數／GOES X-ray 耀斑解析與 SDO／GONG Hα 參考影像目錄、本機快取與離線降級；`solar_events.dart` 離線查詢近期可見本地日食、全球日食與水星／金星凌日；`test/core/solar/` 33 項單元與 NASA/Espenak 對照測試）[important]
- [x] T2.2 太陽觀測頁與強制安全須知流程（`lib/features/solar/`：`SolarController`／`SolarScope` 整合 `FileSolarSafetyStore`、`SolarDayWindow`、`SolarEventsService`、`SolarActivityService` 與 `SolarImageryService`；`SolarSafetyNoticeView` 強制首次進入閱讀並勾選確認安全須知，內附 `SolarSafetyGuidePage` 離線載入 `solar-safety` 教學；`SolarAltitudeChart` 繪製 24 小時太陽仰角曲線、20° 門檻線與最佳時段；未設定合格太陽濾鏡時以訊號色橫幅阻擋並隱藏望遠鏡建議、針對夜間深空 Hα 顯示明確警語並引導至設備設定與安全指南；已設定合格濾鏡時顯示對應觀測項目並依 `imagingOnly` 將 Ca-K 標註為「僅供相機拍攝」；顯示 NOAA SWPC 黑子／活躍區／耀斑與 SDO／GONG 參考影像（包入 `RedLightFilter`、支援離線快取時間戳與降級）及近期本地／全球日食與水金凌日；於 `TonightPage` 加入太陽頁入口、`app.dart`／`main.dart` 接線；中英三份 ARB 補齊與 `test/features/solar/solar_page_test.dart` 9 項元件／360dp／1440px／紅光零綠藍逐像素測試）[important]
- [x] T2.3 光譜觀測核心：OBAFGKM 巡禮、特殊光譜天體、標準星配對與設備極限過濾（`lib/core/spectrum/`：`spectral_lines.dart` 實作 MK 光譜分類解析與 A0V 乾淨主序判斷、各光譜型與特殊目標空氣波長關鍵譜線與 380–720 nm 參考光譜輪廓；`spectral_limits.dart` 依口徑、透射光柵 R≈100／中高解析光譜儀 R≈1000+、光學損失、天空亮度與大氣消光估算連續譜／發射線光譜極限星等，未設光譜設備時以入門光柵預估並標記；`spectral_catalog.dart` 內建涵蓋南北半球四季之 Be 星（含 P Cyg）、碳星、Wolf-Rayet 星、M 型星、行星狀星雲與 H II 區清單；`standard_star.dart` 以高度差最小自動配對 A0V 校正標準星；`spectrum_plan.dart` 實作 isolate 安全之 `SpectrumPlanner` 產出 OBAFGKM 巡禮、特殊目標與發射線清單並過濾不可行目標與處理極晝；附說明文件 `docs/data/SPECTRUM.md` 與 `test/core/spectrum/` 18 項單元測試）
- [x] T2.4 光譜觀測頁與參考光譜線圖（`lib/features/spectrum/`：`SpectrumController`／`SpectrumScope`（含背景 isolate 規劃與資產快取）、`SpectrumFormat`、`ReferenceSpectrumChart`＋`SpectrumCurveSampler`（真實 380–720 nm 波長刻度、Planck 連續譜＋吸收／發射／分子帶／P Cygni 譜線與單色一維光譜條，支援 R≈100／R≈1000+ 與夜／日／純紅光模式）、`SpectrumPage`（OBAFGKM 巡禮、特殊恆星、發射線星雲分組與篩選、A0V 標準星配對與最佳時段、未設光譜儀時顯示入門光柵預估橫幅並導向設備頁、新手／進階雙模式與日期切換）與 `SpectrumTargetDetailPage`（完整參考光譜圖、NightTimeline＋AltitudeSparkline、A0V 校正標準星與關鍵譜線表）；`lib/app.dart` 與 `TonightPage` 接線；中英三份 ARB 補齊與 `test/features/spectrum/` 13 項單元／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）
- [x] T2.5 預產目標解說格式、載入器與 Messier 110 解說（`lib/core/content/target_notes.dart` 定義 `TargetNotesLibrary`、`TargetNote`、`TargetNoteKind`（`messier`/`dso`/`spectral`）、`TargetNoteDepth`（`beginner`/`advanced`）、嚴格 JSON 解析、不分大小寫／空白之 `byId`/`byMessier`/`lookup` 查詢與 `validateTargetNotes` 完整度／目錄對應／DESIGN.md 語氣驗證器；`assets/data/target_notes.json` 撰寫並校對全部 110 個梅西耶天體之中英雙語與新手／進階雙深度解說，全部 `catalogId` 與 `dso.json` 一一吻合；於 `pubspec.yaml` 宣告資產並新增 `test/core/content/target_notes_test.dart` 12 項完整度、語氣、解析嚴格度與 `rootBundle` 載入測試）
- [x] T2.6 預產光譜代表星解說與詳細頁整合（擴充 `assets/data/target_notes.json` 新增 75 筆 `spectral` 代表星中英雙深度解說，涵蓋全部 `SpectralCatalog.specialStars`（Be／碳星／Wolf-Rayet／M 型星）與 OBAFGKM 七光譜型各 ≥5 顆代表星，總計 185 筆解說並驗證目錄對應與 DESIGN.md 語氣；新增 `lib/ui/content/target_notes_scope.dart`（`TargetNotesController`／`TargetNotesScope`）並於 `lib/app.dart` 接線；整合預產解說至 `TargetDetailPage` 與 `SpectrumTargetDetailPage`，依新手／進階模式與語系自動切換並對無解說目標或載入失敗平順回退至動態筆記；`test/core/content/target_notes_test.dart`、`test/features/tonight/target_detail_test.dart` 與 `test/features/spectrum/spectrum_page_test.dart` 補齊驗證與元件測試）
- [x] T2.7〔支線:weather〕 天氣預報與觀測條件（`lib/core/weather/`：`weather_models.dart`、`weather_conditions.dart`、`open_meteo_service.dart` 串接 Open-Meteo 免費免金鑰 HTTPS API 取得逐時低／中／高雲量、濕度、露點、氣溫與 10 m／250 hPa 風速，依雲層光學厚度加權估算透明度、視寧度、露水風險與「今晚值不值得出門」綜合評估，含依座標分鍵之 `FileWeatherCacheStore` 原子寫入快取、併發去重與離線過期快取降級；`lib/core/sky/observability.dart` 新增可選 `WeatherCondition`／`WeatherSensitivity`（行星側重視寧度、深空側重透明度與雲量）與 `LimitingFactor.weather`，`TonightPlanner.build` 逐時套用並產出 `NightWeatherSummary`；`TonightController`、`TonightSummaryCard`、`TonightPage`、`app.dart`、`main.dart` 整合簡潔天氣摘要列與手動更新／離線狀態；中英三份 ARB 補齊 29 組鍵與 18 項單元／mock HTTP／評分／元件／360dp 145%／紅光零綠藍逐像素測試）
- [x] T2.8〔支線:export〕 觀測清單匯出（CSV 與可列印 PDF）（`lib/core/export/`：`ObservingSheetData`/`ExportLabels`/`ExportFileNamer`、`ObservingCsvExporter` 輸出 UTF-8 含 BOM 與 CRLF 23 欄 RFC 4180 CSV（Excel 開啟不亂碼）、`ObservingPdfExporter` 以純 Dart `pdf` 套件內嵌 Fraunces／IBM Plex／Noto Serif TC 字型產生 A4 紙本天文台帳本 PDF（含地點／日期／暗夜／月相／設備摘要、八階晨昏時刻表、整晚行程表附現場打勾欄、跨頁自動重複表頭之完整觀測清單與頁碼頁尾）、`FileExportWriter` 原子寫入 Windows `%USERPROFILE%\Documents\Star Note` 或 Android `filesDir/exports` 與使用者指定目錄；`lib/features/tonight/export_dialog.dart` 與 `TonightPage` 匯出入口；中英三份 ARB 補齊與 `test/core/export/export_test.dart`、`test/features/tonight/export_dialog_test.dart` 15 項單元／元件／360dp 145%／紅光零綠藍逐像素測試）
- [x] T2.9〔支線:tutorials〕 教學中心介面（瀏覽、離線閱讀、工作流程與疑難排解）（`lib/features/tutorials/`：`tutorial_markdown.dart` 解析 Markdown 子集合、內文互連／外部連結、圖片與 `<!-- screenshot: ... -->` 佔位、工作流程步驟與檢查清單、疑難排解症狀→原因→解法；`tutorial_matcher.dart` 對應目標類型至工作流程／教學；`tutorials_controller.dart` 載入並快取既有 `TutorialLibrary` 與 10 篇雙語內容，提供分類／軟體／程度篩選與搜尋；`tutorial_markdown_view.dart` 與 `tutorial_detail_page.dart` 實作離線閱讀頁、核對軟體版本標註、太陽安全警語與先讀清單、工作流程步驟＋可勾選檢查清單視圖、疑難排解即時症狀檢索視圖、官方連結經 `ExternalLinkOpener` 安全開啟及 `RedLightFilter` 紅光安全圖片；`tutorials_page.dart` 提供現場快速入口、搜尋篩選與星表帳本列表；`TonightPage` 加入教學中心入口，`TargetDetailPage` 嵌入 `TargetHowToImagePanel`「怎麼拍這個」串接對應流程；中英三份 ARB 補齊與 `test/features/tutorials/` 12 項單元／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）
- [x] T2.10 App 內版本檢查（`lib/core/update/`：`AppVersion` 語意版本比對與 `pubspec.yaml` 同步驗證、`UpdateManifest` 嚴格解析 Star Note 清單與 GitHub Releases API 並強制 `downloadUrl` 為 `https://`、`UpdateSettings`/`UpdateUrlValidator`/`FileUpdateStore` 原子寫入 `update.json` 與支援 `--dart-define=STAR_NOTE_UPDATE_URL`、`UpdateChecker` 強制 HTTPS（含重新導向與 256 KB 上限）、24 小時自動檢查節流、併發去重與離線靜默降級、不自動下載或執行任何二進位檔、`ExternalLinkOpener` 經原生 `io.starnote/links` 通道於 Windows `ShellExecuteW` 與 Android `ACTION_VIEW` 安全開啟外部 HTTPS 連結；`lib/features/settings/` 新增 `UpdateController`/`UpdateScope`、`UpdateBanner`（首頁非侵入式橫幅與略過此版）、`showUpdateDetailsDialog`（更新說明、外部下載與複製連結）與 `AboutUpdateSection`（整合進 `DisplayPage`）；中英三份 ARB 補齊與 26 項單元／mock HTTP／元件／360dp／1440px／紅光零綠藍逐像素測試）[important]
- [x] T2.11 Windows v1.0 發布打包與安裝程式腳本（驗證 `flutter build windows --release` 產物完整包含 `star_note.exe`、`flutter_windows.dll`、`sn_astro.dll`、`sqlite3.dll`、`data/app.so`、`data/icudtl.dat` 與全部 `pubspec.yaml` 資產與字型共 49 檔 47.51 MiB；新增 Inno Setup 6 腳本 `packaging/windows/star_note.iss`（預設目前使用者安裝、保留 `%APPDATA%\io.starnote\Star Note` 使用者資料、可選 `ChineseTraditional.isl` 與 `/DVcRedistDir`、不含任何憑證或密碼）、產物檢查與隔離 `APPDATA` 啟動冒煙測試腳本 `tool/packaging/verify_windows_release.py`（附 `test_verify_windows_release.py` 6 項單元測試）、打包與 SmartScreen 指引文件 `docs/RELEASE_WINDOWS.md`、`.gitignore` 排除 `*.pfx`/`*.p12`/`*.cer`/`*.snk` 與 `test/packaging/windows_packaging_test.dart` 6 項版本同步／必要檔案／無憑證測試）[important]
- [x] T2.12 Android release 簽章與 APK 建置說明（`android/app/build.gradle.kts` 改讀 `android/key.properties` 並驗證 `storeFile`/`storePassword`/`keyAlias`/`keyPassword` 與金鑰檔存在，缺檔或欄位不完整時中止建置避免誤出未簽章正式版；無 `key.properties` 時退回 debug 簽章並於執行 Release 任務時印出明確警告；新增範本 `android/key.properties.example`（不進實際密碼，`.gitignore` 與 `android/.gitignore` 排除 `key.properties`/`*.jks`/`*.keystore`）；新增 `docs/RELEASE_ANDROID.md` 詳述 `C:\star` 純英文路徑建置、`keytool` 產生與備份金鑰（對應 B6）、`key.properties` 設定、APK/AAB 建置與 `apksigner` 驗證；更新 `docs/BLOCKERS.md` B6 與新增 `test/packaging/android_packaging_test.dart` 6 項測試）[important]
- [x] T2.13 P2 v1.0 導覽整合、UI 審美全面檢查（DESIGN.md 清單）與截圖驗收（新增 `lib/features/shell/app_shell.dart` 與 `section_icons.dart` 統一整合夜空／太陽／光譜／教學四主模組頂層導覽，寬螢幕 `>=840px` 左側 196px 細線天文台索引欄、窄螢幕底部細線分頁列＋單一黃銅刻度線、延遲掛載 `IndexedStack`、自繪 1.5px 線寬天文儀器記號並接線 `lib/app.dart`；`TonightPage`/`SolarPage`/`SpectrumPage`/`TutorialsPage` 依 `AppShellScope` 去重並統一紅光切換與模式按鈕；擴充 `test/ui/design_audit_test.dart` 與新增 `test/features/shell/app_shell_test.dart` 驗證 360dp／1440px 中英雙語與 145% 字級無溢位及全畫面紅光零綠藍逐像素純淨；以 `integration_test/p2_screenshots_test.dart` + `test_driver/p2_screenshots.dart` 於 Windows 實機擷取 12 張截圖存 `docs/screenshots/p2/` 附 `README.md` 並逐張目視驗收）

## P3 v1.1 帳號與同步
帳號、雲端同步、觀測日誌、成就、通知。v1.0 發布前主線不做（PROJECT_PLAN §7 範圍膨脹）；做法見 `docs/ARCHITECTURE.md` §3。

- [x] T3.1 使用者資料庫（`lib/core/store/`：`UserDatabase` 以 drift 建立 `user.sqlite`（WAL + `busy_timeout` + `foreign_keys`），含 `user_sites`、`user_equipment`、`user_display_settings`、`user_preferences` 四類資料表、每筆皆具 `id`、`updated_at`（UTC ms）與 `deleted_at` 刪除墓碑欄位、`schemaVersion = 1` 與較新版本拒絕例外 `UserDatabaseVersionException`；`DatabaseSiteStore`／`DatabaseEquipmentStore`／`DatabaseDisplayStore`／`DatabasePreferenceStore` 實作既有 Store 介面與逐筆差異更新／軟刪除，首次啟動自動匯入既有 `sites.json`／`equipment.json`／`display.json` 並保留原檔、損壞檔照舊透過 `setAsideUnreadable` 改名保留；`lib/main.dart` 接線新儲存層，既有 Controller 與畫面行為不變；`test/core/store/user_database_test.dart` 16 項 schema／migration／墓碑／舊 JSON 匯入與損壞處理測試）[important]
- [x] T3.2 觀測日誌核心（`lib/core/journal/`：`journal_entry.dart` 定義 `JournalEntry`、`JournalTarget`（含梅西耶／Caldwell／光譜型與夜空／太陽／光譜分類供 T3.4 成就使用）、`JournalSiteSnapshot`、`JournalEquipmentSnapshot`、`JournalMoonSnapshot`、`JournalWeatherSnapshot`、`JournalAttachment`（本機照片與草圖路徑）與嚴格 JSON 序列化及 IANA 06:00 觀測日推算；`journal_builder.dart` 實作 `JournalEntryBuilder.fromTonightTarget` 從 `TonightPlan` 目標一鍵建立並自動帶入目標、地點、設備、月相／照度、逐時或整夜天氣快照與天光；`journal_query.dart` 與 `journal_store.dart` 提供依目標／日期／UTC 區間／地點／分類／附件／關鍵字查詢、排序、分頁、`count` 與 `observedTargetIds` 及 `MemoryJournalStore`；`lib/core/store/user_database.dart` 升級 `schemaVersion = 2` 新增 `user_journal_entries` 資料表（含 `updated_at`／`deleted_at` 墓碑與四個查詢索引）及 v1→v2 遷移、`database_journal_store.dart` 實作 `DatabaseJournalStore`；`test/core/journal/journal_test.dart` 12 項模型／一鍵建立／雙儲存契約／同步墓碑與 v1→v2 實檔遷移測試）
- [x] T3.3 日誌介面（`lib/features/journal/`：清單頁目標「打勾」記錄（`JournalLogButton`，已記錄時開啟該筆）、日誌列表（依觀測夜分組、搜尋）與月曆、編輯頁（時間、視寧度／透明度 1–5、進階天空亮度、筆記、照片、記錄當下快照、刪除確認、未存離開確認）、附照片只存本機（Windows `GetOpenFileNameW`／Android `ACTION_OPEN_DOCUMENT` 原生通道 `io.starnote/media`，複製進 App 資料夾 `journal_media/`）；新手／進階雙模式；夜空頁選單與導覽列入口；中英 l10n、32 項單元／元件／360dp 145%／紅光逐像素測試；實機驗證見 BLOCKERS B18）
- [x] T3.4a 成就與統計核心（`lib/core/journal/achievements.dart`：`AchievementReport.compute` 由日誌重算梅西耶 110、Caldwell 109、Herschel 400、光譜型 OBAFGKM 全收集（`CollectionProgress`：每項首次觀測、重複次數、缺漏清單、完成日）與太陽連續觀測（`SolarStreak`：當地日曆日、最長／目前連續、3/7/14/30 天里程碑）；`AchievementMatcher` 先用結構化編號、再讀手打的 M/C/NGC 名稱；`herschel_400.dart` 400 列（含 650/651 等雙號列與 7 個 OpenNGC Dup 對應號）；`journal_statistics.dart` 夜數、目標、地點、分類、每月、最常觀測、平均評分、最暗天空、連續觀測夜；`test/core/journal/achievements_test.dart` 27 項）
- [x] T3.4b〔簡單〕 成就與統計頁（`lib/features/journal/journal_achievements_page.dart`：梅西耶／考德威爾／赫歇爾 400／光譜型進度與細線進度條、可展開未完成清單與完成日、太陽連續觀測與 3/7/14/30 天里程碑及最長連續觀測夜、日誌統計摘要格／觀測條件／依模組／依分類／最常觀測／每月活動；`JournalPage` 新增「成就與統計」入口；中英三份 ARB 補齊與 `test/features/journal/journal_achievements_page_test.dart` 6 項測試含 360dp 145% 中英與紅光逐像素驗證）
- [x] T3.5 同步引擎（`lib/core/sync/`：`sync_models.dart`、`sync_conflict.dart`、`sync_remote.dart`、`memory_sync_remote.dart`、`local_sync_adapter.dart`、`sync_engine.dart`、`sync.dart`；提供傳輸無關 `SyncRemote` 介面、五張 `user.sqlite` 資料表變更追蹤（`updatedAt`、刪除墓碑、`canonicalFingerprint`，自動排除 `local.*` 本機偏好並將游標／已同步指紋／離線佇列／退避狀態持久化於 `local.sync.*`）、決定性每筆最後寫入者勝（LWW，同毫秒刪除優先與嚴格全序 tie-breaker）衝突處理、推拉分頁／分批、離線排隊合併與指數退避重試（支援 `Retry-After` 與併發防重入）、照片預設不同步且絕不外洩 `localPath`（並保留本機既有照片連結，支援可選上限 64 KiB 縮圖同步 `SyncThumbnailStore`）、預留 `SyncPayloadTransform` 供 T3.6 座標模糊化且防止回聲重推迴圈；`test/core/sync/sync_engine_test.dart` 18 項單元測試含雙裝置交錯離線修改順序無關一致收斂）[important]
- [x] T3.6 隱私與分享（`lib/core/privacy/`：`CoordinatePrecision`/`CoordinateFuzzer`（精確／約 1 km／約 10 km／約 50 km 決定性格網與海拔取整）、`PrivacySettings`/`PrivacySettingsStore`（觀測地點預設私密：分享預設 `ShareLocationPrivacy.omit`、同步預設模糊至約 10 km，存於 `local.privacy.settings_v1` 避免遭同步覆寫）、`PrivacySyncTransform`（實作 T3.5 `SyncPayloadTransform` 模糊化推送之 `sites` 與 `journalEntries` 座標且不改動本機精確資料庫、無回聲重推）、`SharedObservingList`/`SharedListJsonCodec`/`SharedListCsvCodec`/`SharedListCodec.decodeAuto`（支援 JSON + 可讀 UTF-8 BOM CSV 雙格式與 OWASP 公式防護、支援匯回 Star Note 分享與既有匯出中英文 CSV）與 `SharedListStore`；`lib/core/export/` 補齊 `ExportFormat.json` 供 Windows 原子寫檔與 Android SAF 儲存；`lib/features/privacy/`：`PrivacyController`/`PrivacyScope`、`PrivacyPage`（同步／分享精度設定與即時範例、五項白話隱私說明、已匯入清單管理）、`showShareObservingListDialog`/`showImportSharedListDialog`/`SharedListDetailPage`；整合進 `app.dart`/`main.dart`/`DisplayPage`/`AppShell`/`TonightPage`；中英三份 ARB 補齊與 17 項單元／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）[important]
- [x] T3.6b〔簡單〕 分享清單原生選檔匯入（比照 T3.3 `io.starnote/media`，在 Android `MainActivity.kt` 以 `ACTION_OPEN_DOCUMENT`（`application/json`／`text/csv`／`text/comma-separated-values`／`text/plain`）讀回位元組並拒絕超過 `SharedObservingList.maxImportBytes` 之檔案，Windows 以 `GetOpenFileNameW` 選檔；`lib/features/privacy/share_list_picker.dart` 封裝 `NativeSharedListFilePicker`；`showImportSharedListDialog` 於有原生選檔器時顯示「選擇檔案」按鈕取代手打路徑；中英三份 ARB 補齊與 4 項通道／元件測試；對應審查 ef24d08 問題 4，實機驗證見 BLOCKERS B20）
- [!] T3.7 Firebase 帳號（`lib/core/account/`：Email 登入與 Google 登入，走 Identity Toolkit REST 與系統瀏覽器 OAuth loopback，不用 FlutterFire 外掛；權杖存安全儲存；登出清除本機權杖；設定讀不進 git 的設定檔；完成時把 `privacyNoticeKeysBody` 改回現在式）[important]（等 B5 Firebase 專案）
- [!] T3.8 Firestore 同步實作（`lib/core/sync/` 的 Firestore REST 遠端：每使用者一個文件樹、安全規則草稿 `firebase/firestore.rules`、用量警示說明；整合 T3.5 引擎與帳號）[important]（等 B5，且需 T3.5、T3.7）
- [x] T3.9〔簡單〕 提醒規則（`lib/core/notify/`：`reminder_models.dart`、`reminder_engine.dart`、`reminder_store.dart` 實作純 Dart 明晚晴朗＋新月、天象開始前、天氣明顯轉好三規則與排程切分、`local.*` 本機偏好與已略過紀錄；`lib/features/notify/`：`ReminderController`/`ReminderScope`/`ReminderCenterPage` 顯示目前／即將到來／已略過提醒與規則開關，接線 `app.dart`/`main.dart`/`app_shell.dart`；中英三份 ARB 補齊與 15 項單元／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）
- [!] T3.10 Windows 系統通知（把 T3.9 的提醒送到 Windows 通知中心；需要外掛或 WinRT，等 B15 開發人員模式或找到純 FFI 做法）
- [x] T3.11〔簡單〕 無障礙（`lib/features/tonight/tonight_summary_card.dart` 修正 `_TopPickChip` 在 360dp／145% 字級溢位並補齊語意標籤、`lib/features/solar/solar_page.dart` 日期列改 `Wrap` 與白天狀態文字加 `Flexible`、`lib/features/equipment/equipment_editor_page.dart` 「從常用清單填入」移出 AppBar 至表單頂部且儀器類型改 `Wrap`、`lib/features/shell/app_shell.dart` 左右導覽與工具列補 `FocusTraversalGroup` 與語意標籤、`lib/ui/theme/app_theme.dart` `focusColor` 改用單色調低透明度 `p.accent` 兼顧鍵盤焦點可見與紅光純淨；新增 `test/ui/accessibility_test.dart` 7 項自動化測試驗證 17 畫面 × 360dp／1440px 中英 145% 字級零溢位、Windows 鍵盤 Tab 焦點走訪、語意標籤與非純色彩評分）
- [x] T3.12〔簡單〕 P3 UI 審美全面檢查（DESIGN.md 清單）與截圖 `docs/screenshots/p3/`（新增 `integration_test/p3_screenshots_test.dart` 與 `test_driver/p3_screenshots.dart` 於 Windows 實機以真實打包字體擷取 14 張截圖存 `docs/screenshots/p3/` 附 `README.md`，涵蓋日誌列表／月曆／編輯器、成就與統計、隱私與分享、提醒中心之 1440×900／360×800、夜間／白天／紅光及中英介面並逐張目視驗收；擴充 `test/ui/design_audit_test.dart` 將紅光零綠藍逐像素檢查自 9 頁擴增至 13 頁）

## P4 v1.2 AI 與手機強化
自帶金鑰 AI、自然語言輸入、教學中心第二批、手機指天與地平線掃描。

- [x] T4.1 安全儲存（`lib/core/secure/`：`SecureStorage` 介面與 `SecureStorageKeys`／`SecureStorageLimits`（2560 UTF-8 bytes 與 `[A-Za-z0-9._-]` 鍵名驗證、例外訊息絕不含密文）、`MemorySecureStorage` 測試假實作與 `UnsupportedSecureStorage`（不降級明文）、`WindowsCredentialStorage` 以純 Dart FFI 呼叫 `advapi32.dll`（`CredWriteW`／`CredReadW`／`CredDeleteW`／`CredFree`）＋`kernel32.dll`（`GetLastError`）儲存 `CRED_TYPE_GENERIC`／`CRED_PERSIST_LOCAL_MACHINE` 憑證並於釋放前覆零原生與暫存位元組、`AndroidKeystoreStorage` 搭配 `MainActivity.kt` `io.starnote/secure_storage` 通道以 Android Keystore AES-256-GCM＋key AAD 加密存於私有 `SharedPreferences`（API 23+）；`test/core/secure/secure_storage_test.dart` 15 項假 FFI／mock 通道單元測試與 `integration_test/windows_secure_storage_test.dart` Windows 實機 Credential Manager 整合測試全過）[important]
- [x] T4.2 Claude API 客戶端（`lib/core/ai/`：`claude_models.dart`、`claude_transport.dart`（`dart:io` `HttpClient` 強制 HTTPS、停用重新導向、連線／請求／串流逾時與 2 MiB 回應上限）、`claude_client.dart`（由 `SecureStorageKeys.claudeApiKey` 存取自帶金鑰、非串流與 SSE 串流解析、`testConnection` 與型別化錯誤分類：無金鑰／金鑰無效／額度不足／限流含 `Retry-After`／過載／離線／逾時／伺服器／協定錯誤，例外與日誌絕不外洩金鑰並脫敏）、`prompt_builder.dart`（`AiPromptBuilder` 將引擎數據封裝於 `[ENGINE_DATA]` 並禁止模型自行產生天體位置與時間、`SolarPromptGuard` 於太陽主題或太陽關鍵字自動附加安全規則、遵守 `SolarSafetyAssessment` 閘門狀態並提供決定性安全提醒補齊）；`lib/features/ai/`：`AiController`/`AiScope`/`AiSettingsPage`（於設定頁輸入／顯示切換／儲存／測試連線／確認刪除金鑰與隱私說明，接線 `DisplayPage`、`app.dart`、`main.dart`）；中英三份 ARB 補齊 36 組鍵與 `test/core/ai/`、`test/features/ai/` 23 項單元／mock HTTP／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）[important]
- [x] T4.3 AI 今晚導覽與問答（`lib/core/ai/tonight_ai_context.dart` 實作 `TonightAiContextBuilder` 與 `EngineFactsIndex`，將 `TonightPlan`（座標取至 0.01° 兼顧隱私）、月相、天光、天氣、設備、聚焦目標逐時高度與離線 `TutorialLibrary` 清單組裝成 `[ENGINE_DATA]` 並銜接 `SolarSafetyGate`；`lib/core/ai/ai_response_verifier.dart` 實作 `AiResponseVerifier` 核對時間／高度／星等／評分／Bortle／百分比並標示與引擎不符之數字與最近引擎值，以及 `AiTutorialCitationParser` 解析並驗證 `[Title](tutorial:<id>)` 教學連結；`lib/features/ai/ai_guide_session.dart` 與 `ai_guide_page.dart` 實作串流今晚導覽、聚焦目標問答、快速提問、可點擊教學連結直開 `TutorialDetailPage`、數字不一致警語、太陽安全決定性補齊、無金鑰時顯示啟用說明與前往設定；`TonightPage` 與 `TargetDetailPage` 在無金鑰時完全隱藏入口、有金鑰時自動顯示；更新 `aiSettingsNoteBilling` 揭露外送摘要欄位與中英三份 ARB 補齊；新增 14 項單元／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）
- [x] T4.4〔簡單〕 個人化推薦（`lib/core/plan/recommendations.dart` 規則式推薦引擎：結合 `TonightPlan` 評分、日誌已看過紀錄（支援手打 `M 31`／`C 20` 編號比對）、分類偏好與梅西耶／考德威爾收集進度，提供 `excludeObserved` 排除已看過選項，無金鑰可離線運作；`lib/core/ai/recommendation_ai.dart` 透過既有 `ClaudeClient` 與 `[ENGINE_DATA]` 依推薦結果產生一句平實推薦理由、移除地點名稱且座標取至 `0.01°`、寬容解析 JSON 並過濾未知 ID；`lib/features/tonight/recommendations_page.dart` 與 `TonightPage` 入口：無金鑰隱藏 AI 按鈕、紅光純淨、360dp 145% 字級無溢位；中英三份 ARB 與 15 項單元／mock HTTP／元件／紅光逐像素測試）
- [x] T4.5 自然語言輸入（`lib/core/nlp/`：`nlp_models.dart`、`rule_parser.dart` 離線規則解析中英雙語相對／週末／星期／明確日期、白天太陽／光譜／夜空模組、五大目標分類與星表編號、已儲存地點與介系詞／精簡中文地名並標記需 AI 回退之殘餘語句；`ai_query_parser.dart` 於規則無法完整解析且有金鑰時透過既有 `ClaudeClient` 以僅含參考日期之 `[ENGINE_DATA]`（不送已儲存地點與座標）解析 JSON；`observing_query_service.dart` 優先比對已儲存地點再走既有 `NominatimPlaceSearch` 與時區格網；`lib/features/tonight/natural_query_bar.dart` 與 `tonight_page.dart` 於首頁加入細線自然語言輸入列，依解析結果切換日期／地點（含 `© OpenStreetMap` 標示）／目標分類／太陽（維持 `SolarSafetyGate`）或光譜模組；中英三份 ARB 補齊 13 組鍵與 25 項中英句型／mock HTTP／元件／360dp 145%／紅光零綠藍逐像素測試）
- [ ] T4.6〔支線:content〕〔簡單〕教學中心第二批（DeepSkyStacker、ImPPG 太陽影像處理、RSpec、Stellarium 與本 App 清單互通；格式照 docs/CONTENT_GUIDE.md，原創、附官方連結與適用版本、截圖待補標記）
- [ ] T4.7〔支線:content〕〔簡單〕新手學習區（天文名詞小辭典（點名詞就有解釋，中英）、「第一次觀測」教學：架設、對焦、暗適應、安全；辭典資料格式與驗證測試）
- [x] T4.8〔簡單〕 Windows 地平線遮蔽編輯（`lib/core/geo/horizon_profile.dart` 定義 72 格 5° 方位角線性跨 355°→0° 內插 `HorizonProfile`、全景筆畫段繪製、八方位 45° 快速微調與嚴格 JSON 序列化；整合至 `ObservingSite`、`UserDatabase` v2→v3 遷移新增 `user_sites.horizon_json`、`DatabaseSiteStore` 與 `LocalSyncAdapter`；`ObservabilityModel.score` 新增 `horizonAltitudeDeg` 與 `LimitingFactor.horizon` 排除遮蔽時段，`TonightPlanner`／`NightScheduler` 與 `SpectrumPlanner` 全面套用；`lib/features/location/horizon_editor_page.dart` 實作互動式 0°–360° × 0°–90° 地平線繪製畫布、即時方位／仰角讀數、復原／清除／全周 15°／30° 預設與八方位 ±5° 調整，並於 `SiteEditorPage` 加入縮圖預覽與 `LocationsPage` 遮蔽標籤；中英三份 ARB 補齊 19 組鍵與 15 項單元／遷移／同步／評分排程／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）
- [x] T4.9〔簡單〕 手機指天（陀螺儀＋指南針顯示目標方向箭頭）（`lib/core/sensors/`：`EnuVector`／`OrientationReading`／`SkyPointerMath` 以 ENU 單位向量與手機 `-Z` 軸計算無萬向節鎖之指向、角距與螢幕方向箭頭角、`AndroidOrientationSensor` 走 `io.starnote/orientation` EventChannel、`UnsupportedOrientationSensor` 桌面降級、`TargetPositionInterpolator` 球面插值整晚軌跡；`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt` 以原生 `SensorManager` 串流 `TYPE_ROTATION_VECTOR`（依序回退 `TYPE_GEOMAGNETIC_ROTATION_VECTOR`、`ACCELEROMETER`+`MAGNETIC_FIELD`）並依螢幕旋轉重映射；`lib/features/pointer/`：`SkyPointerReticle` 細線準星與箭頭、`SkyPointerPage` 即時導引／校正提示／磁北說明／地平線以下警示／桌面手動預覽拉桿，接線 `TargetDetailPage`；中英三份 ARB 補齊 31 組鍵與 12 項單元／元件／360dp 145%／1440px／紅光零綠藍逐像素測試）
- [ ] T4.10 地平線掃描（手機沿地平線掃一圈自動記錄遮蔽）
- [ ] T4.11〔簡單〕 P4 UI 審美全面檢查（DESIGN.md 清單）與截圖 `docs/screenshots/p4/`

## P5 v1.3+ 豐富化
依使用者回饋排序；以下為預設順序。

- [ ] T5.1 特殊天象核心（`lib/core/events/`：流星雨（ZHR 與月光影響）、合月與行星合相、衝日、最大距角、月掩亮星；以引擎計算並對照參考值測試）
- [ ] T5.2〔簡單〕 天象頁與清單整合（近期天象列表、今晚清單顯示當晚天象、梅西耶馬拉松季節挑戰；中英 l10n 與測試）
- [ ] T5.3 人造衛星過境（CelesTrak TLE 下載與快取、SGP4 純 Dart 實作並對照參考值、ISS 與亮衛星過境預報）
- [ ] T5.4 彗星與小行星（MPC 軌道根數下載與快取、位置與預估亮度、加入清單）
- [ ] T5.5〔支線:data〕雙星與變星目錄（WDS 亮雙星、AAVSO VSX 亮變星預處理進 catalog.sqlite，含授權標示；評分模型支援分離角與變光）
- [ ] T5.6〔簡單〕 最佳夜晚日曆（未來 7–14 夜依月相＋天氣打分，日曆畫面）
- [ ] T5.7〔簡單〕 攝影計算（`lib/core/imaging/`：NPF 法則、建議曝光時間、相機＋望遠鏡視野；與設備檔連動；測試）
- [ ] T5.8〔簡單〕 視野模擬（依望遠鏡＋目鏡或相機，以目錄星點自繪視野／構圖框，可旋轉；紅光測試）
- [ ] T5.9 尋星路線（從亮星跳星的路線計算與圖示）
- [ ] T5.10〔簡單〕 銀河指南（銀河核心升起時間、銀河拱橋最佳時段）
- [ ] T5.11〔簡單〕 匯出擴充（Stellarium、SkySafari 清單與 N.I.N.A. 目標／序列檔；格式對照官方文件；測試）
- [ ] T5.12〔支線:content〕〔簡單〕預產解說擴充到 NGC 亮天體（格式同 T2.5，中英雙深度，通過語氣檢查）
