# 人造衛星過境計算與軌道資料說明（T5.3）

本文件說明 `lib/core/events/satellites/` 所採用的軌道傳播演算法、座標換算、地影與亮度估算、CelesTrak 資料政策與參考值驗證標準。

## 1. 軌道資料來源與政策（CelesTrak）

- 來源：CelesTrak GP/TLE（免費、免金鑰、強制 HTTPS）：
  - `https://celestrak.org/NORAD/elements/gp.php?GROUP=stations&FORMAT=tle`（國際太空站 ISS、中國空間站天宮 CSS 等）
  - `https://celestrak.org/NORAD/elements/gp.php?GROUP=visual&FORMAT=tle`（約 150 顆最亮肉眼可見人造衛星）
- 頻率與快取政策：
  - CelesTrak GP 軌道根數大約每 2 小時更新一次，過於頻繁抓取會觸發暫時封鎖。
  - `CelesTrakService` 自動快取 TTL 為 **6 小時**，手動更新強制受 **2 小時最小間隔**節流（已於 2 小時內更新時回傳本機快取並標註 `rateLimited`）。
  - 軌道資料原子寫入本機快取 `satellites_tle_cache.json`；離線時自動降級使用既有快取，若中位數軌道資料齡超過 7 天，畫面以訊號色提醒過境時刻可能產生數分鐘誤差。
  - 解析時驗證 NORAD 編號一致與標準 modulo-10 校驗碼，並自動略過深空衛星（週期 ≥ 225 分鐘）與格式損壞條目。

## 2. 軌道傳播演算法（純 Dart SGP4 / WGS72）

- 實作：`lib/core/events/satellites/sgp4.dart`（`Sgp4Propagator`），完整依據 Vallado 等人（2006）*Revisiting Spacetrack Report #3* 之近地 SGP4 方程式，採 **WGS72** 重力常數（與 NORAD / CelesTrak TLE 擬合常數一致）：
  - $\mu = 398600.8\ \text{km}^3/\text{s}^2$
  - $R_\oplus = 6378.135\ \text{km}$
  - $J_2 = 0.001082616$、$J_3 = -0.00000253881$、$J_4 = -0.00000165597$
- 涵蓋一般近地大氣阻力與低近地點簡化阻力分支（`isimp == 1`，近地點 < 220 km）與高離心率近地軌道（如 Vanguard 1，$e \approx 0.186$）。
- 深空軌道（週期 $\ge 225$ 分鐘）明確回傳 `Sgp4Error.deepSpaceUnsupported`，不套用錯誤的近地模型。

## 3. 座標轉換、地影與視星等估算

- 實作：`lib/core/events/satellites/satellite_coords.dart`（`SatelliteCoords`）。
- **TEME → ECEF → 地平座標（SEZ）**：以 IAU 1982 GMST（Vallado `gstime`）將 TEME 狀態向量旋至地固座標，搭配 WGS84 參考橢球體計算觀測者位置，輸出方位角（真北順時針）、仰角、斜距（km）與視向速度（km/s）。
- **太陽位置與地球本影檢查**：以純 Dart 天文年鑑太陽座標（精度 ~0.01°）計算太陽在 ECI 的方向向量，採圓柱本影模型（$R_\oplus = 6378.137\ \text{km}$）判斷衛星是否受陽光照射。單一軌跡樣本必須**同時**滿足三個條件才計入可見區間：衛星受日照、該時刻觀測地太陽仰角 $\le -6^\circ$（民用暮光以下）、且衛星仰角不低於最小仰角門檻與該方位之當地地平線遮蔽高度。
- **視星等估算**：採標準漫反射球相位函數（McCants / Molczan 慣例）搭配 Kasten–Young 大氣消光：
  $$m = m_{\text{std}} + 5\log_{10}\!\left(\frac{r}{1000\ \text{km}}\right) - 2.5\log_{10}\!\left(\sin\phi + (\pi - \phi)\cos\phi\right) + 0.12\,X$$
  其中 $m_{\text{std}}$ 為斜距 1000 km、相位角 $90^\circ$（50% 照明）之標準視星等（例如 ISS `-1.8`、天宮 `-0.5`、哈伯 `+1.5`），$X$ 為大氣質量。

## 4. 過境搜尋與地平線遮蔽整合

- 實作：`lib/core/events/satellites/satellite_pass.dart`（`SatellitePassPredictor`）。
- 以 30 秒粗步階掃描（僅搜尋可見過境時自動跳過白天時段以加速計算），升起／落下時刻以二分法精算至 < 1 秒，最高仰角時刻以黃金分割法精算至 < 1 秒。
- 沿過境軌跡取樣 25 點供極座標天空軌跡圖繪製，並僅從同時滿足日照、暮光夠暗與未遭地平線遮蔽之樣本求出可見起迄時段與最亮視星等。
- 若觀測地點設定了地平線遮蔽輪廓（`HorizonProfile`）：在 `visibleOnly: true`（預設）時，若整場過境沒有任何同時滿足日照、天黑與高於當地遮蔽線的樣本即剔除；在 `visibleOnly: false`（顯示全部過境）時，保留以最高點高於當地遮蔽高度的過濾條件，並於樣本記錄 `obstructed` 供軌跡圖以淡色虛線呈現被遮蔽段落。
- 全部計算透過 `compute()` 在背景 isolate 執行，不阻塞介面。

## 5. 參考值驗證（`test/fixtures/satellites_reference.json`）

以 `tool/astro_reference/generate_satellites.py` 使用 `python-sgp4`（Vallado WGS72）與 `Skyfield + DE421` 產生獨立參考值，並於 `test/core/events/satellites/sgp4_reference_test.dart` 驗證：

- **SGP4 TEME 狀態向量**：7 顆衛星（ISS、CSS 天宮、HST、NOAA-19、Ajisai、Vanguard 1 高離心率、低近地點測試星）× 6 個時間點（0～4320 分鐘），位置誤差 **< 10 公尺（0.01 km）**、速度誤差 **< 0.1 m/s（1e-4 km/s）**。
- **地平座標與日照狀態**：36 組台北／雪梨／特羅姆瑟樣本，仰角與方位角誤差 **< 0.15°**、斜距誤差 **< 2 km**、日照判斷 100% 一致。
- **過境預報**：50 場 ISS 與 CSS 過境對照 Skyfield `find_events()`，升起／最高點／落下時刻誤差 **≤ 10 秒**、最高仰角誤差 **< 0.2°**。
