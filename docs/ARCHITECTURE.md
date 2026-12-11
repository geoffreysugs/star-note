# 架構與目錄

```
lib/
  main.dart              進入點
  app.dart               根元件（主題、語系、路由）
  core/                  與畫面無關的核心邏輯（純 Dart，可單元測試）
    astro/               天文計算：FFI 綁定、座標、晨昏、月相、大氣質量
    content/             教學中心目錄與文件的解析、驗證（格式見 docs/CONTENT_GUIDE.md）
    data/                目錄資料、資料庫（drift）、設備檔
    geo/                 地點：座標 → 時區（離線查表）、時區規則與夏令時間
    util/                時間（UTC）、角度、數學工具
  features/<功能>/       各功能的畫面與狀態（tonight、solar、spectro、learn…）
  ui/
    theme/               色彩 token、字體、夜間 / 白天 / 紅光主題
    widgets/             共用元件（時間軸、高度曲線、星表條目…）
  l10n/                  ARB 翻譯檔（app_en.arb、app_zh_TW.arb）與產生的程式
native/
  astronomy/             astronomy-engine C 原始碼（MIT），由 Windows CMake 與 Android NDK 編譯
assets/
  fonts/                 字體（OFL 授權，附授權檔）
  content/tutorials/     教學文章（index.json + <id>/{zh_TW,en}.md）
  data/                  預處理後的目錄資料
  geo/                   座標 → 時區四元樹（tool/geo/build_tz_grid.py 產生，ODbL）
tool/                    Python 預處理腳本與測試參考值產生器
test/                    對應 lib/ 的目錄結構
```

## 原則
- `core/` 不得 import Flutter 的 UI 套件，只依賴 Dart 與 FFI，確保能在 isolate 中大量計算、也方便測試。
- 所有時間在 `core/` 一律使用 UTC `DateTime`；轉換成當地時間只在顯示層做。
- 當地時間一律依「地點的 IANA 時區」（`TimeZoneRules`）換算，不使用裝置的時區，這樣在台灣規劃澳洲的夜晚也正確。
- 角度在內部一律使用「度」並在命名中標明（如 `altitudeDeg`），避免弧度/度混淆。
- 使用者可見字串只能來自 l10n。
