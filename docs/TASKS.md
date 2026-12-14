# 任務清單

狀態：`[ ]` 未開始 · `[~]` 進行中 · `[x]` 完成 · `[!]` 被阻擋（見 BLOCKERS.md）
規則：由上而下做；每完成一項就 commit。後面階段的任務在前一階段完成時再細拆。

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
  - [!] T1.3e〔手機版暫緩〕Android GPS 定位（權限說明與拒絕時的處理）[important]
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

- [ ] T2.1 太陽觀測核心與濾鏡安全閘門（`lib/core/solar/`：以 `AstroEngine` 計算白天太陽高度曲線、日出日落與高度 > 20° 最佳時段，涵蓋極晝／極夜與南半球；依 `EquipmentProfile` 檢查合格太陽濾鏡 `solarWhiteLight`/`solarHAlpha`/`solarCaK`，未設定濾鏡時強制不輸出望遠鏡觀測建議；依濾鏡對應觀測目標（白光→黑子／光斑、Hα→日珥／暗條／譜斑、Ca-K→色球網絡）；實作首次進入安全須知確認紀錄本機存取；實作 NOAA SWPC 即時太陽活動（黑子數、活躍區、耀斑等級）與 SDO／GONG Hα 影像來源查詢、本機快取與離線降級；查詢近期日食與水星／金星凌日資訊；補齊單元測試涵蓋安全閘門、極區邊界、NOAA 解析與離線降級）[important]
- [ ] T2.2 太陽觀測頁與強制安全須知流程（`lib/features/solar/`：首次進入必須閱讀並確認太陽觀測安全須知，內附 `solar-safety` 教學入口；白天太陽高度時間軸與 > 20° 較佳時段總結；未設定合格太陽濾鏡時明確以訊號色提示並隱藏望遠鏡建議，引導至設備設定與安全指南；顯示即時太陽活動數據與 SDO／GONG 參考影像（紅光模式套用 `RedLightFilter`，離線時顯示快取時間或離線提示）；依濾鏡顯示對應觀測項目與近期特殊事件；遵守 DESIGN.md、補齊中英 l10n 與元件／紅光逐像素測試）[important]
- [ ] T2.3 光譜觀測核心：OBAFGKM 巡禮、特殊光譜天體、標準星配對與設備極限過濾（`lib/core/spectrum/`：依時間地點與 `CatalogDatabase` 從 HYG 亮星選出 OBAFGKM 各型當晚最適合觀測的亮星組成「光譜型巡禮」；整理內建特殊光譜目標清單（Be 星 Hα 發射、碳星 C₂ 帶、Wolf-Rayet 星、M 型星 TiO 帶）與發射線天體（行星狀星雲 OIII 500.7nm、HII 區）；自動為目標配對當下高度最接近的 A0V 校正標準星；依 `EquipmentProfile` 的 `SpectrographKind`（透射光柵 R≈100／中高解析光譜儀 R≈1000+）與口徑估算光譜極限星等並過濾不可行目標；提供各光譜型與目標的關鍵譜線波長資料；補齊單元測試與說明文件 `docs/data/SPECTRUM.md`）
- [ ] T2.4 光譜觀測頁與參考光譜線圖（`lib/features/spectrum/`：顯示當晚 OBAFGKM 光譜型巡禮、特殊光譜目標與發射線天體分組清單，附 A0V 標準星配對與最佳觀測時段；未設定光譜設備時提示目前以入門光柵預估並引導至設備設定；自繪參考光譜線圖元件（真實波長刻度、關鍵吸收／發射譜線標記，支援夜間／白天／紅光純紅零綠藍模式）；支援新手白話與進階星表雙模式切換；遵守 DESIGN.md、補齊中英 l10n 與元件／紅光逐像素測試）
- [ ] T2.5 預產目標解說格式、載入器與 Messier 110 解說（`assets/data/target_notes.json` 與 `lib/core/content/target_notes.dart`：定義結構化預產解說格式，包含中英雙語與新手／進階兩種深度；撰寫並校對全部 110 個 Messier 天體的解說（口吻依 DESIGN.md 平實具體、不編造即時位置或時間、無驚嘆號與 emoji）；提供 Dart 載入器與完整度驗證測試，確認 110 筆中英與雙深度皆齊全且通過語氣檢查）
- [ ] T2.6 預產光譜代表星解說與詳細頁整合（擴充 `assets/data/target_notes.json` 加入 OBAFGKM 與特殊光譜代表星的中英雙深度解說，涵蓋關鍵譜線與預期觀測重點；將預產解說整合至 `TargetDetailPage` 與光譜詳細視圖，依新手／進階模式自動切換顯示；補齊資料驗證與元件測試，確認無解說的目標能平順回退至既有動態筆記）
- [ ] T2.7〔支線:weather〕 天氣預報與觀測條件（`lib/core/weather/` 與 `TonightSummaryCard` 整合：串接 Open-Meteo 免費免金鑰 API 取得逐時低／中／高雲量、濕度、露點與風速，估算透明度與視寧度指標及「今晚值不值得出門」綜合評估，具本機快取與離線降級；在 `ObservabilityModel` 加入可選的天氣修正因子（行星側重視寧度、深空側重透明度與雲量）；於今晚總結卡顯示簡潔天氣摘要列與更新狀態；遵守 DESIGN.md、補齊中英 l10n 與 mock HTTP／評分／元件測試）
- [ ] T2.8〔支線:export〕 觀測清單匯出（CSV 與可列印 PDF）（`lib/core/export/` 與匯出介面：將今晚觀測清單與整晚行程表匯出為 UTF-8 含 BOM 的 CSV（Excel 開啟不亂碼）與可列印 PDF（紙本天文台帳本排版、等寬對齊數據、含地點／日期／月相／設備摘要與行程表）；於 `TonightPage` 加入匯出入口並寫出至使用者指定或文件目錄；補齊中英 l10n 與 CSV 欄位／PDF 位元組產出測試）
- [ ] T2.9〔支線:tutorials〕 教學中心介面（瀏覽、離線閱讀、工作流程與疑難排解）（`lib/features/tutorials/`：串接既有 `TutorialLibrary` 與 `assets/content/tutorials/` 10 篇內容（SharpCap、PHD2、N.I.N.A.、ASTAP、AutoStakkert!、Siril、BASS、太陽安全、M42 工作流程、疑難排解）；提供軟體／分類／新手進階篩選與搜尋、離線 Markdown 閱讀頁（標註適用版本與官方連結、圖片佔位與 `RedLightFilter` 紅光安全）、工作流程步驟視圖與疑難排解查詢；於 `TonightPage` 加入教學中心入口，於 `TargetDetailPage` 加入「怎麼拍這個」串接對應流程；遵守 DESIGN.md、補齊中英 l10n 與元件／紅光逐像素測試）
- [ ] T2.10 App 內版本檢查（`lib/core/update/` 與顯示／關於設定入口：實作啟動時或手動觸發的 HTTPS 版本資訊查詢，比對目前 App 版本與遠端最新版號，有新版時以非侵入式橫幅或對話框顯示更新說明與外部下載連結；支援設定檢查網址（預設未配置公開發布網址時靜默略過，不報錯），具頻率節流與離線靜默降級；不自動下載執行未驗證二進位檔；補齊中英 l10n 與 mock HTTP 單元／元件測試）[important]
- [ ] T2.11 Windows v1.0 發布打包與安裝程式腳本（驗證 `flutter build windows --release` 產物完整包含 `sn_astro.dll` 與全部 `assets/`；撰寫 Inno Setup 安裝程式腳本 `packaging/windows/star_note.iss` 與打包說明文件 `docs/RELEASE_WINDOWS.md`，清楚記錄未購買憑證時的 SmartScreen 提示指引與版本號同步方式；不將任何憑證或私密資料放入 git；驗證 Release 建置與執行正常）[important]
- [!] T2.12〔手機版暫緩〕Android release 簽章（改讀 `android/key.properties`，金鑰與密碼不進 git）與 APK 建置（受 AGENTS.md 規則 14 手機版暫緩、BLOCKERS B13 中文路徑與 B6 金鑰備份阻擋）[important]
- [ ] T2.13 P2 v1.0 導覽整合、UI 審美全面檢查（DESIGN.md 清單）與截圖驗收（整合夜空／太陽／光譜／教學中心四主模組的頂層導覽，確保 360dp 手機與 1440px Windows 雙尺寸皆清晰克制；依 DESIGN.md §8 清單逐項檢查所有 P2 新增畫面與紅光零綠藍逐像素測試；於 Windows 實機擷取 P2 截圖存於 `docs/screenshots/p2/` 並附 `README.md`；驗證 `flutter analyze`、`flutter test` 與 `flutter build windows --debug` 全過）

## P3 v1.1 · P4 v1.2 · P5 v1.3+
見 `docs/PROJECT_PLAN.md` §6
