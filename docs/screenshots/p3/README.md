# P3 v1.1 UI 審美全面檢查與截圖驗收（T3.12）

本目錄存放 P3 v1.1 階段新增畫面（觀測日誌列表與月曆、日誌編輯頁、成就與統計頁、隱私與分享頁、提醒中心）依 `docs/design/DESIGN.md` 進行審美全面檢查後，於 Windows 實機引擎以真實打包字體（Fraunces / Noto Serif TC / IBM Plex Sans / IBM Plex Mono）自動擷取的截圖。

## 重現方式

```powershell
flutter drive --driver=test_driver/p3_screenshots.dart --target=integration_test/p3_screenshots_test.dart -d windows
```

自動化審美與紅光像素驗證測試（CI 每次執行）：

```powershell
flutter test test/ui/design_audit_test.dart test/ui/accessibility_test.dart
```

## 截圖清單

| 檔案 | 畫面 | 尺寸 | 外觀／語系 |
|---|---|---|---|
| `journal-night-1440.png` | 觀測日誌（列表檢視，依觀測夜分組） | 1440×900 | 夜間 · 繁中 |
| `journal-night-360.png` | 觀測日誌（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `journal-calendar-1440.png` | 觀測日誌（月曆檢視） | 1440×900 | 夜間 · 繁中 |
| `journal-red-1440.png` | 觀測日誌（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `journal-editor-1440.png` | 觀測紀錄編輯頁（評分、筆記、快照與附件區） | 1440×900 | 夜間 · 繁中 |
| `journal-achievements-1440.png` | 成就與統計頁（目錄進度、太陽連續觀測、里程碑） | 1440×900 | 夜間 · 繁中 |
| `journal-achievements-360.png` | 成就與統計頁（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `privacy-night-1440.png` | 隱私與分享頁（同步／分享座標模糊化與資料說明） | 1440×900 | 夜間 · 繁中 |
| `privacy-day-1440.png` | 隱私與分享頁（白天紙本主題） | 1440×900 | 白天 · 繁中 |
| `privacy-red-1440.png` | 隱私與分享頁（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `reminders-night-1440.png` | 提醒中心（目前／即將到來提醒、太陽安全警語與規則開關） | 1440×900 | 夜間 · 繁中 |
| `reminders-night-360.png` | 提醒中心（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `reminders-en-1440.png` | 提醒中心（英文介面） | 1440×900 | 夜間 · 英文 |
| `reminders-red-1440.png` | 提醒中心（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |

## 本次檢查項目與目視觀察

1. **自動化紅光像素純淨度擴充**（`test/ui/design_audit_test.dart`）：
   - 將紅光逐像素（G=0、B=0）自動檢查從 9 頁擴充至 13 頁，新增 `JournalPage`、`JournalAchievementsPage`、`PrivacyPage`、`ReminderCenterPage`。
2. **目視觀察（細微可改善點，非阻塞）**：
   - `journal-achievements-1440.png`：「太陽連續觀測」區塊的 4 張統計小格在 1440px 寬螢幕下呈現 3+1 換行（第 4 格「最長連續觀測夜」獨占第二列），在 360dp 手機上則整齊排成 2×2；無溢位、可讀性良好，後續若要微調可改為對稱 2×2 或單列 4 格。

## DESIGN.md §8 審美檢查清單結果

- [x] **拿掉所有顏色只看灰階，層次仍清楚**：襯線標題、次要 muted 說明、等寬數據、1px 細線分隔與黃銅選取外框在灰階下層次清楚。
- [x] **單一強調色**：全介面僅使用黃銅色（`Palette.accent`）；太陽安全警語使用訊號色（`signal`）。
- [x] **無純裝飾元素**：日誌月曆標記、成就細線進度條、座標模糊化範例、提醒時間與安全警語皆對應真實資料或規則。
- [x] **數字對齊且等寬**：日期、時間、觀測筆數、進度分數、座標範例、雲量與月面照度皆採 `IBM Plex Mono` 等寬數字。
- [x] **辨識度**：深墨／紙本編輯式版面、細線星表與帳本式條列，風格與 P1/P2 完全一致。
- [x] **紅光模式零非紅像素**：由 `test/ui/design_audit_test.dart`（13 頁）與 Windows 實機 `journal-red-1440.png`、`privacy-red-1440.png`、`reminders-red-1440.png` 逐像素驗證 G=0、B=0 通過。
- [x] **360dp 手機與 1440px Windows 皆已檢查**：`test/ui/accessibility_test.dart` 與本次 14 張實機截圖逐張目視驗收通過。
