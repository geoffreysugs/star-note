# P2 v1.0 導覽整合、UI 審美全面檢查與截圖驗收（T2.13）

本目錄存放 P2 v1.0 階段（四主模組頂層導覽殼、今晚清單＋天氣摘要、太陽觀測與安全須知、光譜觀測與參考光譜線圖、離線教學中心、顯示設定與版本檢查）依 `docs/design/DESIGN.md` 進行審美全面檢查後，於 Windows 實機引擎以真實打包字體（Fraunces / Noto Serif TC / IBM Plex Sans / IBM Plex Mono）自動擷取的截圖。

## 重現方式

```powershell
flutter drive --driver=test_driver/p2_screenshots.dart --target=integration_test/p2_screenshots_test.dart -d windows
```

自動化審美、頂層導覽與紅光像素驗證測試（CI 每次執行）：

```powershell
flutter test test/features/shell/app_shell_test.dart test/ui/design_audit_test.dart
```

## 截圖清單

| 檔案 | 畫面 | 尺寸 | 外觀／語系 |
|---|---|---|---|
| `shell-night-1440.png` | 頂層導覽殼（左側細線索引欄）＋ 今晚夜空（含天氣摘要與時間軸） | 1440×900 | 夜間 · 繁中 |
| `shell-night-360.png` | 頂層導覽殼（底部細線分頁列）＋ 今晚夜空（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `shell-red-1440.png` | 頂層導覽殼（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `shell-night-en-1440.png` | 頂層導覽殼 ＋ 今晚夜空（英文介面） | 1440×900 | 夜間 · 英文 |
| `solar-notice-1440.png` | 太陽觀測頁（首次進入強制安全須知流程） | 1440×900 | 夜間 · 繁中 |
| `solar-main-day-1440.png` | 太陽觀測頁（已確認安全須知 ＋ 合格白光太陽濾鏡與仰角曲線） | 1440×900 | 白天 · 繁中 |
| `solar-main-360.png` | 太陽觀測頁（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `spectrum-night-1440.png` | 光譜觀測頁（OBAFGKM 巡禮、A0V 標準星與參考光譜線圖） | 1440×900 | 夜間 · 繁中 |
| `spectrum-night-360.png` | 光譜觀測頁（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `tutorials-night-1440.png` | 教學中心（離線目錄、現場快速入口與篩選） | 1440×900 | 夜間 · 繁中 |
| `tutorials-detail-1440.png` | 教學中心詳情頁（M42 整晚工作流程與檢查清單） | 1440×900 | 夜間 · 繁中 |
| `display-about-1440.png` | 顯示設定與版本檢查頁（紅光調光、字級與版本檢查） | 1440×900 | 夜間 · 繁中 |

## 本次整合與審美檢查發現並修正的項目

1. **四主模組頂層導覽整合**（`lib/features/shell/app_shell.dart`、`lib/features/shell/section_icons.dart`、`lib/app.dart`）：
   - 統一整合「夜空 / 太陽 / 光譜 / 教學」四個主模組：寬螢幕（`>= 840px`，含 1440px Windows）採左側 196px 細線天文台索引欄（上方四主模組、下方設定與工具）；窄螢幕（`< 840px`，含 360dp 手機）採底部細線分頁列，並以單一 2px 黃銅刻度線標示作用中分頁，零陰影、無膠囊。
   - 以 `CustomPainter` 自繪統一 1.5px 線寬的四枚極簡天文儀器記號（新月、太陽圓點、狹縫譜線、翻開手帖），避免系統彩色 emoji 字體介入並確保紅光模式零綠藍像素。
   - 採延遲掛載 `IndexedStack` 保留已造訪分頁狀態且不拖慢啟動；不巢狀外層 `Scaffold`，各分頁 AppBar 依 `AppShellScope` 自動去重。
2. **四主模組紅光切換與模式切換控制一致化**：
   - `TutorialsPage` 補齊 AppBar 紅光一鍵切換按鈕（`tutorials-redlight-toggle`），四主模組皆可一鍵切換紅光。
   - `SpectrumPage` 右上新手／進階切換按鈕由無邊框 `TextButton` 統一改為與 `TonightPage` 一致的細線 `OutlinedButton`。
   - 依首次截圖目視檢查修正新月記號兩段弧線交接處，改以封閉 `arcToPoint` 幾何路徑使尖端俐落閉合。
3. **全面盤點 P2 畫面之 DESIGN.md 規範**：
   - 全數 UI 程式碼零非零 `elevation`、零 >4px 大圓角卡片、零偏離 5 階比例字級、零非透明 `Colors.*` 硬編碼。
   - 擴充 `test/ui/design_audit_test.dart` 與新增 `test/features/shell/app_shell_test.dart`，涵蓋 `AppShell`、`SolarPage`（未確認／已確認）、`SpectrumPage`、`TutorialsPage`、`DisplayPage` 於 360dp／1440px（中英雙語與 145% 字級）無溢位及紅光模式逐像素 G=0、B=0 驗證。

## DESIGN.md §8 審美檢查清單結果

- [x] **拿掉所有顏色只看灰階，層次仍清楚**：襯線標題、次要 muted 說明、等寬數據、1px 細線格線與 2px 作用中刻度線在灰階下層次分明。
- [x] **單一強調色**：全介面僅使用黃銅色（`Palette.accent`），狀態語意僅限低飽和綠（`good`）與訊號紅（`signal`）。
- [x] **無純裝飾元素**：晨昏時間軸、太陽高度曲線、參考光譜線圖、高度 sparkline 與天氣指標皆對應真實計算或資料。
- [x] **數字對齊且等寬**：座標、時間、星等、仰角、波長、黑子數與版本號皆採 `IBM Plex Mono` 等寬數字。
- [x] **辨識度**：深墨／紙本編輯式版面、左側天文台索引欄、細線星表與古典天文記號，一眼可與一般圓角漸層範本區分。
- [x] **紅光模式零非紅像素**：由 `test/ui/design_audit_test.dart`（9 頁）、`test/features/shell/app_shell_test.dart`（寬窄雙殼）與 Windows 實機 `shell-red-1440.png` 逐像素驗證 G=0、B=0 通過。
- [x] **360dp 手機與 1440px Windows 皆已檢查**：自動化中英雙語（含 145% 字級）零溢位測試 + 12 張實機截圖逐張目視驗收通過。
