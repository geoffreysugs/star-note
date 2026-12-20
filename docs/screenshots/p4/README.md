# P4 v1.2 UI 審美全面檢查與截圖驗收（T4.11）

本目錄存放 P4 v1.2 階段新增畫面（自然語言輸入列、AI 金鑰設定頁、AI 今晚導覽與問答頁、個人化推薦頁、地平線遮蔽編輯器、指天尋星頁、手機地平線掃描頁）依 `docs/design/DESIGN.md` 進行審美全面檢查後，於 Windows 實機引擎以真實打包字體（Fraunces / Noto Serif TC / IBM Plex Sans / IBM Plex Mono）自動擷取的截圖。

## 重現方式

```powershell
flutter drive --driver=test_driver/p4_screenshots.dart --target=integration_test/p4_screenshots_test.dart -d windows
```

自動化審美與紅光像素驗證測試（CI 每次執行）：

```powershell
flutter test test/ui/design_audit_test.dart test/ui/accessibility_test.dart
```

## 截圖清單

| 檔案 | 畫面 | 尺寸 | 外觀／語系 |
|---|---|---|---|
| `tonight-nlp-night-1440.png` | 夜空清單頁（含自然語言輸入列與 Nominatim 隱私說明） | 1440×900 | 夜間 · 繁中 |
| `ai-settings-night-1440.png` | AI 觀測助手設定頁（未設定金鑰狀態、輸入框與資料說明） | 1440×900 | 夜間 · 繁中 |
| `ai-settings-configured-night-1440.png` | AI 觀測助手設定頁（已設定測試金鑰狀態、測試連線與刪除金鑰） | 1440×900 | 夜間 · 繁中 |
| `ai-settings-red-1440.png` | AI 觀測助手設定頁（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `ai-guide-night-1440.png` | 今晚導覽與問答頁（未設定金鑰引導狀態） | 1440×900 | 夜間 · 繁中 |
| `ai-guide-night-360.png` | 今晚導覽與問答頁（未設定金鑰引導狀態，手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `ai-guide-red-1440.png` | 今晚導覽與問答頁（未設定金鑰引導狀態，紅光逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `ai-guide-answer-night-1440.png` | 今晚導覽與問答頁（已設金鑰＋模擬回覆、教學引用連結與數字核對差異橫幅） | 1440×900 | 夜間 · 繁中 |
| `ai-guide-answer-night-360.png` | 今晚導覽與問答頁（已設金鑰＋模擬回覆，手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `ai-guide-answer-red-1440.png` | 今晚導覽與問答頁（已設金鑰＋模擬回覆，紅光逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `recommendations-night-1440.png` | 個人化推薦頁（排除已觀測、分類偏好與推薦清單） | 1440×900 | 夜間 · 繁中 |
| `recommendations-night-360.png` | 個人化推薦頁（手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `recommendations-red-1440.png` | 個人化推薦頁（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `horizon-editor-night-1440.png` | 地平線遮蔽編輯器（互動全景畫布與八方位微調） | 1440×900 | 夜間 · 繁中 |
| `horizon-editor-day-1440.png` | 地平線遮蔽編輯器（白天紙本主題） | 1440×900 | 白天 · 繁中 |
| `horizon-editor-red-1440.png` | 地平線遮蔽編輯器（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `sky-pointer-night-1440.png` | 指天尋星頁（地平線上目標正常導引、細線準星、角距與桌面手動預覽） | 1440×900 | 夜間 · 繁中 |
| `sky-pointer-night-360.png` | 指天尋星頁（地平線上目標正常導引，手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `sky-pointer-below-horizon-night-360.png` | 指天尋星頁（目標位於地平線以下警示狀態，手機窄螢幕） | 360×800 | 夜間 · 繁中 |
| `sky-pointer-red-1440.png` | 指天尋星頁（地平線上目標正常導引，紅光逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |
| `horizon-scanner-night-1440.png` | 地平線掃描頁（360° 羅盤覆蓋率表盤與即時全景輪廓） | 1440×900 | 夜間 · 繁中 |
| `horizon-scanner-en-1440.png` | 地平線掃描頁（英文介面） | 1440×900 | 夜間 · 英文 |
| `horizon-scanner-red-1440.png` | 地平線掃描頁（紅光模式，實機逐像素 G=0, B=0 驗證） | 1440×900 | 紅光 · 繁中 |

## 本次檢查項目

1. **自動化審美與紅光像素純淨度擴充**（`test/ui/design_audit_test.dart`）：
   - 將 360dp／1440px 中英響應式佈局檢查擴充涵蓋 6 個 P4 頁面（`AiSettingsPage`、`AiGuidePage`、`RecommendationsPage`、`HorizonEditorPage`、`SkyPointerPage`、`HorizonScannerPage`）。
   - 將紅光逐像素（G=0、B=0）自動檢查從 13 頁擴充至 19 頁。
2. **目視驗收**：
   - 逐張檢視 23 張 Windows 實機截圖，涵蓋 AI 設定（未設定／已設測試金鑰）、AI 今晚導覽（未設定引導／已設金鑰含模擬回覆、教學連結與數字核對差異橫幅）、個人化推薦、地平線遮蔽編輯器、指天尋星（地平線上正常導引／地平線以下警示）、地平線掃描頁，含夜／日／紅三套外觀、中／英雙語及 1440×900／360×800 尺寸，未發現溢位、對比不足或非設計準則元素。

## DESIGN.md §8 審美檢查清單結果

- [x] **拿掉所有顏色只看灰階，層次仍清楚**：襯線標題、次要 muted 說明、等寬數據、1px 細線分隔與黃銅選取框在灰階下層次分明。
- [x] **單一強調色**：全介面僅使用黃銅色（`Palette.accent`）；太陽安全與地平線以下警示使用訊號色（`signal`）。
- [x] **無純裝飾元素**：全景地平線輪廓、羅盤覆蓋率表盤、指天準星箭頭、推薦評分與已觀測標籤皆對應真實資料與計算結果。
- [x] **數字對齊且等寬**：方位角、仰角、角距、星等、遮蔽百分比、推薦分數與時間皆採 `IBM Plex Mono` 等寬數字。
- [x] **辨識度**：深墨／紙本編輯式版面、黃銅儀器刻度與細線帳本條列，風格與 P1–P3 完全一致。
- [x] **紅光模式零非紅像素**：由 `test/ui/design_audit_test.dart`（19 頁）與 Windows 實機 7 張紅光截圖逐像素驗證 G=0、B=0 通過。
- [x] **360dp 手機與 1440px Windows 皆已檢查**：`test/ui/design_audit_test.dart` 與本次 23 張實機截圖目視驗收通過。
