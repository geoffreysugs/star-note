# P1 UI 審美全面檢查與截圖（T1.12）

本目錄存放 P1 階段（核心清單、目標詳情、地點、設備、設定精靈）依 `docs/design/DESIGN.md` 進行審美全面檢查後，於 Windows 實機引擎以真實打包字體（Fraunces / Noto Serif TC / IBM Plex Sans / IBM Plex Mono）自動擷取的截圖。

## 重現方式

```powershell
flutter drive --driver=test_driver/p1_screenshots.dart --target=integration_test/p1_screenshots_test.dart -d windows
```

自動化審美與紅光像素驗證測試（CI 每次執行）：

```powershell
flutter test test/ui/design_audit_test.dart
```

## 截圖清單

| 檔案 | 畫面 | 尺寸 | 外觀／語系 |
|---|---|---|---|
| `tonight-night-1440.png` | 今晚清單（新手模式） | 1440×900 | 夜間 · 繁中 |
| `tonight-day-1440.png` | 今晚清單（紙本白天） | 1440×900 | 白天 · 繁中 |
| `tonight-red-1440.png` | 今晚清單（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `tonight-night-en-1440.png` | 今晚清單（進階星表模式） | 1440×900 | 夜間 · 英文 |
| `tonight-night-360.png` | 今晚清單（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `target-detail-night-1440.png` | 目標詳情（M42 獵戶座大星雲） | 1440×900 | 夜間 · 繁中 |
| `target-detail-night-360.png` | 目標詳情（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `locations-night-1440.png` | 地點清單（680px 欄寬） | 1440×900 | 夜間 · 繁中 |
| `equipment-night-1440.png` | 設備清單與經驗程度 | 1440×900 | 夜間 · 繁中 |
| `setup-wizard-night-1440.png` | 初次設定精靈 | 1440×900 | 夜間 · 繁中 |

## 本次檢查發現並修正的項目

1. **Material 3 浮層元件統一納入 `AppTheme`**（`lib/ui/theme/app_theme.dart`）：補齊 `dialogTheme`、`popupMenuTheme`、`snackBarTheme`、`tooltipTheme`、`checkboxTheme`、`switchTheme`，消除 M3 預設的 28px 大圓角、陰影與紅光模式下刺眼的 `inverseSurface` 底色，全面改用 `p.surface` + 1px `p.rule` 細線 + 3px 小圓角 + 零陰影。
2. **目標卡片天體名稱改用襯線字體**（`lib/features/tonight/tonight_target_row.dart`）：依 DESIGN.md §4/§5，星表條目名稱由無襯線 `titleSmall` 改回襯線 `titleMedium`（Fraunces / Noto Serif TC）。
3. **字級回歸 5 階比例（12 / 14 / 17 / 22 / 32）**：修正 `tonight_target_row.dart`、`target_detail_page.dart` 中偏離比例的 `13` 與 `map_picker_page.dart` 的 `18`。
4. **360dp 手機寬度防溢位**：
   - `tonight_page.dart`：改以 `LayoutBuilder` 判斷寬度（`< 520dp` 時將地點／設備收進溢出選單），避免 AppBar 在窄螢幕擠壓截斷。
   - `tonight_summary_card.dart`：評級列改以 `Wrap` + `Flexible` 排版，修掉英文版在 360dp 寬度溢位 28px 的問題。
   - `tonight_target_row.dart`：進階模式 `_FigurePair` 改用 `Text.rich`，修掉 RA/Dec 在 360dp 寬度溢位 130–143px 的問題。
5. **桌面版寬螢幕欄寬一致**（`lib/features/location/locations_page.dart`）：比照 `EquipmentPage` 加上 `maxWidth: 680` 置中約束，避免 1440px 寬螢幕上名稱與「編輯」按鈕相隔過遠。

## DESIGN.md §8 審美檢查清單結果

- [x] **拿掉所有顏色只看灰階，層次仍清楚**：標題襯線、次要標記 muted、數據等寬與細線格線構成明確層次。
- [x] **單一強調色**：僅使用黃銅色（`Palette.accent`），無第二強調色；狀態語意僅限 `good` 與 `signal`。
- [x] **無純裝飾元素**：時間軸、高度 sparkline、評分點與星表數字皆對應真實天文與評分資料。
- [x] **數字對齊且等寬**：座標、時間、星等、高度、大氣質量、分數全面使用 `IBM Plex Mono` + `tabularFigures`。
- [x] **辨識度**：深墨／紙本編輯式版面、細線星表、黃銅刻度與晨昏色帶時間軸，與一般圓角漸層範本截然不同。
- [x] **紅光模式零非紅像素**：由 `test/ui/design_audit_test.dart`（4 頁）與 Windows 實機 `tonight-red-1440.png` 逐像素驗證 G=0、B=0 通過。
- [x] **360dp 手機與 1440px Windows 皆已檢查**：中英兩語系自動化無溢位測試 + 實機截圖目視確認通過。
