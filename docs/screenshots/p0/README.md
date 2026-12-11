# P0 截圖與跨平台核對（T0.17）

`windows-*.png`、`android-*.png` 由裝置上的整合測試自動產生，不是手動截圖：

```
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/device_test.dart -d windows
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/device_test.dart -d emulator-5554 --no-dds
```

同一個測試也會：
- 在該平台重算 678 個數值（3 地點 × 2 時刻：日月行星的赤經赤緯、方位高度、距離、星等、升中落；晨昏；月相；5 顆恆星/深空天體），
  與 `integration_test/engine_digest_golden.dart` 比對（角度容差 1e-6°、時間 1 秒）
- 量 3000 天體 × 72 時間點的批次計算時間
- 把結果寫到 `build/device_report_<平台>.json`

主機的 `flutter test`（test/engine_digest_test.dart）也比對同一份 golden，所以 CI（Linux）也算第三個平台。
引擎有意變更後重產 golden：`flutter test test/engine_digest_test.dart --dart-define=UPDATE_DIGEST=true`，再 `dart format integration_test`。

## 2026-12-11 結果

| 平台 | 678 筆最大差異 | 3000×72 批次 |
|---|---|---|
| Windows x64（MSVC，debug） | 0 | 25 ms |
| Android 16 模擬器 x86_64（clang，debug） | 角度 8.5e-14°、時間 0、其他 1.8e-15 | 37 ms |

模擬器跑在桌機 CPU 上，不能代表中階 ARM 手機的速度；實機數字待有 Android 手機時補（同一指令換 `-d <裝置>`）。

`home-night.png` 是 T0.6 用 tool/screenshot_windows.ps1 拍的舊圖。
