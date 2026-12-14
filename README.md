# Star Note（觀星手帖）

給一個時間和地點，排出一份觀測清單：今晚能看什麼、什麼時候看最好、往哪裡找、看到會是什麼樣子、要怎麼拍。
涵蓋夜空、太陽、光譜目標與特殊天象，並內建天文攝影軟體教學。

Windows + Android · 完全免費 · 新手／進階雙模式 · 繁體中文／English

*Star Note turns a date and a place into a ranked observing plan — what is up tonight, when it is best, where to look and how to shoot it. Windows and Android, free, bilingual (Traditional Chinese / English).*

![今晚清單（夜間主題）](docs/screenshots/p1/tonight-night-1440.png)

| 目標詳細頁 | 手機寬度 | 白天主題 |
|---|---|---|
| ![目標詳細頁](docs/screenshots/p1/target-detail-night-1440.png) | ![手機寬度的今晚清單](docs/screenshots/p1/tonight-night-360.png) | ![白天主題](docs/screenshots/p1/tonight-day-1440.png) |

## 目前能做什麼（v0.5）

- **今晚清單**：今晚總結卡（適合度、天黑時段、月光、前三推薦）、依可觀測度排序、分類篩選、五種排序、換日期。
- **整晚行程**：自動排出觀測順序，先看早落下的目標，減少來回轉向；晨昏色帶時間軸與每個目標的高度曲線。
- **目標詳細頁**：中英雙名、類型、升落與中天、可見時段、逐時高度／方位／大氣質量、觀測筆記。
- **地點**：常用地點、座標手填（小數或度分秒）、地名搜尋、地圖點選；依座標自動判斷時區與夏令時間（離線）。
- **設備**：常見器材預設清單、三步驟設定精靈（地點 → 設備 → 經驗程度）；依設備與光害過濾看不到的目標。
- **夜間友善**：夜間／白天／紅光三套主題，紅光模式全畫面零綠藍；大字體觀測模式。
- **教學中心內容**：太陽觀測安全、SharpCap、PHD2、N.I.N.A.、ASTAP、AutoStakkert!、Siril、BASS Project，以及「今晚拍 M42」工作流程與疑難排解（介面在 v1.0）。

計算精度（對照 Skyfield + JPL DE421，7 個地點 × 5 個日期）：行星位置最差 12″、恆星 22″、晨昏時刻 46 秒。

## 路線圖

| 階段 | 內容 | 狀態 |
|---|---|---|
| P0 技術驗證 | 跨平台骨架、天文計算引擎（FFI）、多語系、精度對照 | 完成 |
| P1 v0.5 核心清單 | 地點、設備、評分排序、清單與詳細頁、紅光與大字體 | 完成 |
| P2 v1.0 | 太陽模組（含濾鏡安全閘門）、光譜模組、天氣、匯出 CSV／PDF、教學中心介面、預產目標解說、Windows 安裝程式與 Android APK | 開發中 |
| P3 v1.1 | 帳號與雲端同步、觀測日誌、成就、提醒 | 規劃完成 |
| P4 v1.2 | 自帶金鑰 AI 導覽與問答、自然語言輸入、手機指天、地平線掃描 | 規劃完成 |
| P5 v1.3+ | 天象、衛星過境、彗星、攝影計算、視野模擬、尋星路線 | 規劃完成 |

逐項任務與進度在 [`docs/TASKS.md`](docs/TASKS.md)，每天做了什麼在 [`docs/DEVLOG.md`](docs/DEVLOG.md)。

## 技術

- **Flutter（Dart）**，Windows 與 Android 共用一套程式碼。
- **天文計算**：[Astronomy Engine](https://github.com/cosinekitty/astronomy) C 版 v2.1.19，經 Dart FFI 呼叫，由 `hook/build.dart` 編譯；晨昏、月相、升落中天、大氣質量、歲差章動與大氣折射。
- **目錄資料**：SQLite（drift，唯讀資產）；深空天體 12,119 筆、亮星 8,920 顆。
- **地圖**：flutter_map + OpenStreetMap。
- **多語系**：Flutter gen-l10n（`zh_TW`、`zh`、`en`）。
- 架構與各模組的寫法見 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

```
lib/core/       與畫面無關的計算與資料（astro、data、geo、sky、plan、equipment…）
lib/features/   各功能的畫面（tonight、location、equipment、settings…）
lib/ui/         主題、時間軸與共用元件
native/         Astronomy Engine C 原始碼
assets/         字體、目錄資料、教學文章、時區資料
tool/           Python 預處理、參考值產生、開發狀態網頁
```

## 建置

需要 Flutter SDK；Windows 版另需 Visual Studio 2022（C++ 桌面開發）。

```
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Android：`flutter build apk --debug`。專案路徑若含非英文字元，Android Gradle 外掛會拒絕建置，請放在純英文路徑下建。

## 怎麼開發的

這個專案由 AI 接力開發，使用者負責決策、帳號與授權：

- **Antigravity CLI（agy）** 照 [`AGENTS.md`](AGENTS.md) 寫程式、測試、commit。
- **Claude Code** 審查每個 commit（[`docs/reviews/`](docs/reviews/)），並在測試失敗或卡住時除錯。
- `scripts/autopilot.ps1` 在桌機 24 小時接力，每次 commit 後跑 analyze、test 與 Android APK 建置檢查；`scripts/watchdog.ps1` 確認它一直在跑。
- 設計準則刻意避免「AI 模板感」，見 [`docs/design/DESIGN.md`](docs/design/DESIGN.md)。

## 資料來源與授權

| 資料 | 來源 | 授權 |
|---|---|---|
| 天文計算 | Astronomy Engine（Don Cross） | MIT |
| 深空天體 | OpenNGC | CC BY-SA 4.0 |
| 亮星 | HYG Database | CC BY-SA |
| 光害 | Falchi et al. 2016, *The new world atlas of artificial night sky brightness* | CC BY-NC 4.0 |
| 時區邊界 | timezone-boundary-builder | ODbL |
| 地圖與地名 | © OpenStreetMap contributors（Nominatim） | ODbL |
| 字體 | Fraunces、IBM Plex Sans／Mono、Noto Serif TC 等 | SIL OFL 1.1 |

光害資料為非商業授權，所以本 App 維持免費、無廣告。教學中的軟體名稱僅作識別，內容為原創撰寫並附官方連結。
