# 待審查佇列

<!-- 格式：- [ ] <commit hash> <範圍說明>；審查完改成 [x] 並附審查檔名 -->
- [x] 3a7ee6f T0.3 Flutter 專案骨架：pubspec、analysis_options（嚴格 lint）、lib/app.dart 空殼、Windows/Android 名稱設定、.gitignore → 2026-12-11-3a7ee6f.md
- [x] 84c5652 T0.4 目錄結構與測試合併 → 2026-12-13-84c5652.md
- [x] d9c2469 T0.5 多語系、原生名稱在地化 → 2026-12-13-d9c2469.md
- [x] 0d439d0 T0.6 主題、色彩 token、字體打包、視窗尺寸 → 2026-12-13-0d439d0.md
- [x] dcc3dce — T0.8–T0.15 天文引擎（native/astronomy, hook/, lib/core/astro, 對照測試） [important] → 2026-12-13-dcc3dce.md
- [x] 044b9bf T0.16 星曆核對除錯頁（lib/features/debug/、lib/ui/format/sky_format.dart、l10n） → 2026-12-13-044b9bf.md
- [x] 54c48c2 TC.1 教學內容格式（lib/core/content、assets/content/tutorials、docs/CONTENT_GUIDE.md、pubspec assets） → 2026-12-13-54c48c2.md
- [x] 9e081a5 T1.1〔支線:data〕目錄資料預處理（tool/catalog/、assets/data/、docs/data/NAMES_ZH_REVIEW.md、test/core/data/） → 2026-12-13-9e081a5.md
- [x] c99275c T0.17 跨平台一致性：integration_test/（裝置測試、引擎摘要與 golden）、test_driver/、test/engine_digest_test.dart、P0 截圖 → 2026-12-13-c99275c.md
- [x] 7c64ad6 TC.2 太陽觀測安全指南（assets/content/tutorials/solar-safety、index.json、test/core/content/solar_safety_content_test.dart） [important] → 2026-12-13-7c64ad6.md
- [x] 1092e29 TC.3 SharpCap 入門（assets/content/tutorials/sharpcap-basics、index.json、solar_safety_content_test.dart 新增內文連結檢查；含拍太陽安全段落） [important] → 2026-12-13-1092e29.md
- [x] 7789ae5 TC.4 PHD2 導星入門（assets/content/tutorials/phd2-basics、index.json、pubspec assets） → 2026-12-13-7789ae5.md
- [x] 5f991e4 T1.2〔支線:data〕目錄打包為 SQLite 資產（tool/catalog/build_sqlite.py、assets/data/catalog.sqlite、lib/core/data/catalog_database.dart、test/core/data/catalog_database_test.dart、pubspec、CI） [important] → 2026-12-13-5f991e4.md
- [x] f9de687 T1.4〔支線:data〕光害估算（tool/skyglow/、assets/data/skyglow.bin、assets/data/ATTRIBUTION.md、lib/core/data/sky_glow_atlas.dart、lib/core/sky/sky_brightness.dart、test/core/data/sky_glow_atlas_test.dart、test/core/sky/、test/fixtures/skyglow_reference.json、pubspec assets） [important] → 2026-12-13-f9de687.md
- [x] 0f43279 T1.3a 時區解析（tool/geo/build_tz_grid.py、assets/geo/、lib/core/geo/、test/core/geo/、pubspec 加 timezone） → 2026-12-13-0f43279.md
- [x] d7b87fc T1.6〔支線:data〕評分模型 v1（lib/core/sky/sky_model.dart、lib/core/sky/observability.dart、test/core/sky/sky_model_test.dart、test/core/sky/observability_test.dart、docs/data/SCORING.md） [important] → 2026-12-13-d7b87fc.md
- [x] 11ed0f2 TC.5 N.I.N.A. 入門（assets/content/tutorials/nina-basics、index.json、pubspec assets） → 2026-12-13-11ed0f2.md
- [x] d0cfe8d T1.3b 地點資料模型與地點選擇頁（lib/core/geo/observing_site.dart、coordinate_input.dart、site_store.dart、lib/features/location/、MainActivity.kt storage channel、main.dart、app.dart、l10n、test/core/geo/、test/features/location/；使用者資料檔格式與存放位置） [important] → 2026-12-13-d0cfe8d.md
- [x] afe794d TC.6 ASTAP 入門（assets/content/tutorials/astap-basics、index.json、nina-basics 連結、pubspec assets） → 2026-12-13-afe794d.md
- [x] b1c0d21 TC.7 行星/月面幸運成像疊圖（assets/content/tutorials/lucky-imaging-stacking、index.json、pubspec assets；含太陽影像安全提醒） [important] → 2026-12-13-b1c0d21.md
- [x] 14c42ee TC.8 Siril 深空處理入門（assets/content/tutorials/siril-deep-sky、index.json、pubspec assets） → 2026-12-13-14c42ee.md
- [x] e8e210a TC.9 BASS Project 光譜處理入門（assets/content/tutorials/bass-spectroscopy、index.json、pubspec assets） → 2026-12-13-e8e210a.md
- [x] d21f1d0 TC.10 工作流程「今晚拍 M42」與疑難排解索引（assets/content/tutorials/m42-tonight、troubleshooting-index、index.json、pubspec assets） → 2026-12-13-d21f1d0.md
- [x] f38731e T1.10〔支線:data〕整晚行程排序演算法（lib/core/plan/night_schedule.dart、test/core/plan/night_schedule_test.dart、docs/data/SCHEDULING.md） [important] → 2026-12-13-f38731e.md
- [x] 6430d01 T1.3c 地名搜尋 Nominatim（lib/core/geo/place_search.dart、lib/features/location/place_search_page.dart、site_editor_page.dart、site_controller.dart LocationScope、app.dart、l10n、AndroidManifest INTERNET 權限、測試）；外部服務送出搜尋文字（隱私）與 Android 權限 [important] → 2026-12-13-6430d01.md
- [x] 7609962 審查 d0cfe8d 修正：地點檔讀取失敗時仍能啟動、未知時區替換、無資料夾提示（lib/core/geo/observing_site.dart、site_store.dart、lib/features/location/、main.dart、l10n、測試）；使用者資料檔不被覆蓋 [important] → 2026-12-13-7609962.md
- [x] 1fe25f6 審查 6430d01 修正：地名搜尋所有連線/解碼錯誤都結束搜尋、隱私說明補上語言與 IP（lib/core/geo/place_search.dart、lib/features/location/place_search_page.dart、l10n、測試）；外部服務隱私文案 [important] → 2026-12-13-1fe25f6.md
