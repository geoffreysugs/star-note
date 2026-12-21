# 測試夾具來源說明

本資料夾存放單元測試與對照測試使用的 JSON 夾具。外部軟體匯出結構範本與天文計算參考值來源不同，請勿混用。

## 外部軟體格式結構範本（非實際軟體匯出檔）

- `nina_sequence_schema.json`：依審查紀錄與 N.I.N.A. 2.x/3.x 進階序列器結構整理之參考範本，**非 N.I.N.A. 軟體實際匯出之樣本檔**。實機載入驗證（特別是南天負赤緯如 M42 `−05° 23′` 與 `−0° 30′`）追蹤於 `docs/BLOCKERS.md` B21。
- `stellarium_sol_schema.json`：依審查紀錄與 Stellarium 24.x `ObsListDialog` v2.0 結構整理之參考範本，**非 Stellarium 軟體實際匯出之樣本檔**。實機匯入驗證追蹤於 `docs/BLOCKERS.md` B21。

## 天文計算參考值夾具

- `astro_reference.json`、`events_reference.json`、`minor_bodies_reference.json`、`satellites_reference.json`、`skyglow_reference.json`：由 `tool/` 腳本以 Skyfield／DE421／SGP4 等獨立實作產生的數值對照夾具。
