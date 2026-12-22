# 光譜觀測核心（`lib/core/spectrum/`）

程式：
- `lib/core/spectrum/spectral_lines.dart`：MK 光譜分類解析、關鍵吸收／發射／分子譜線波長、參考光譜輪廓
- `lib/core/spectrum/spectral_limits.dart`：依設備口徑、光譜儀解析度與天空亮度估算光譜極限星等
- `lib/core/spectrum/spectral_catalog.dart`：內建特殊光譜恆星（Be、碳星、Wolf-Rayet、M 型）與發射線星雲（行星狀星雲、H II 區）清單
- `lib/core/spectrum/standard_star.dart`：A0V 校正標準星配對
- `lib/core/spectrum/spectrum_plan.dart`：`SpectrumPlanner` 整晚光譜規劃（isolate 安全）

測試：`test/core/spectrum/`。

## 1. OBAFGKM 光譜型巡禮

從 `CatalogDatabase` 載入 V ≤ 5.5 的 HYG 亮星，透過 `SpectralTypeParser.primaryClass` 依主光譜型分組為 O、B、A、F、G、K、M 七類（自動排除 `WC`/`WN`、`C`、`DA`、`sdB` 等非 OBAFGKM 符號）。

對每一類候選星，於當晚可用暗夜時段（天文／航海夜採太陽高度 ≤ −12°；民用暮光夜 ≤ −6°；白夜 ≤ −0.833°；極晝則回傳空清單）以 10 分鐘步距批次呼叫 `AstroEngine.fixedHorizon` 計算高度：
- 高度門檻預設 `15°`（低於 15° 大氣色散與消光會嚴重扭曲光譜斜率）。
- 每點評分結合高度因子（15° → 50° smoothstep）與光譜星等餘裕 logistic（斜率 1.8），對非特殊／非複合光譜型給予小幅加權（×1.04），優先選出各型當晚高仰角、明亮且典型的代表星。
- 若某型當晚無符合高度與設備極限之恆星，記錄於 `missingTourClasses`，不強行塞入不可觀測目標。

## 2. 特殊光譜天體與發射線天體

內建清單涵蓋南北半球四季代表目標，座標、星等與星雲主軸角徑（`sizeArcmin`）對照 `assets/data/stars.json`、`assets/data/dso.json`（北天 V > 6.5 之 Wolf-Rayet 星採 SIMBAD / VIIth Catalogue of Galactic Wolf-Rayet Stars J2000 數值）：

| 分類 | 代表目標 | 關鍵譜線（空氣波長，nm） |
|---|---|---|
| Be 星 | γ Cas、φ Per、ζ Tau、δ Sco、P Cyg 等 | Hα 656.3 發射、Hβ 486.1、He I 587.6（P Cyg 採 P Cygni 風輪廓） |
| 碳星 | Y CVn (La Superba)、U Hya、TX Psc、UU Aur 等 | C₂ Swan 帶（473.7、516.5、563.6）、Na D 589.3、CN 692.5 |
| Wolf-Rayet 星 | γ² Vel、θ Mus、WR 140、WR 137、WR 134、WR 6 等 | WC：C III/C IV 465.0、C III 569.6、C IV 580.8；WN：N III 464.0、He II 468.6 / 541.2 |
| M 型星 | α Ori、α Sco、β And、α¹ Her、γ Cru、μ Cep 等 | TiO 分子帶（495.5、544.8、615.9、705.4）、Na D 589.3、Ca I 422.7 |
| 行星狀星雲 | 小型高面亮度（IC 418、NGC 3242、NGC 6543、NGC 6572、M57、NGC 7009、NGC 7662 等）及延伸型（M27） | [O III] 500.7 / 495.9、Hβ 486.1、Hα 656.3、[N II] 658.4 |
| H II 區 | M42、M8、M17、NGC 3372、NGC 2070（大面積延伸星雲，需狹縫光譜儀） | Hα 656.3、[O III] 500.7 / 495.9、Hβ 486.1、[N II] 658.4、[S II] 672.4 |

無狹縫透射光柵（R ≈ 100，如 Star Analyser）拍攝角徑過大的延伸星雲時，各條發射線會分別成像為互相重疊的星雲單色像，無法量出可用的一維光譜；因此僅主軸角徑 ≤ `2.0′` 的小型行星狀星雲適合無狹縫光柵，較大的行星狀星雲（如 M27）與所有 H II 區需搭配狹縫光譜儀（`highResSpectrograph`）。

每條譜線皆標記 `requiresHighRes`（區分 R ≈ 100 透射光柵即可見與需 R ≈ 1000+ 才能解析之近距雙線／微弱線），並提供 `SpectralReferenceProfile` 供 T2.4 繪製 380–720 nm 參考光譜圖。

## 3. A0V 校正標準星配對

業餘光譜觀測需拍攝與目標**高度（大氣質量）接近且天區鄰近**的 A0V 標準星，以求取儀器響應曲線、扣除大氣消光並避免不同方位光害或透明度差異造成的誤差。

`SpectralTypeParser.isA0VStandard` 從 HYG 亮星（V ≤ 5.5）篩選乾淨的主序 A0V 星（接受 `A0V`、`A0Vn`、`A0Vvar`、`A0V SB` 等；排除次巨星／巨星 `A0IV`/`A0III`、化學特殊星 `p`/`m`、發射星 `e` 及複合光譜 `+`）。

`StandardStarMatcher.match` 於目標的 `bestTime` 計算所有候選 A0V 星地平座標：
1. 排除目標本身（避免 Vega 配對自己）、低於 `minAltitudeDeg`（預設 15°）者，以及暗於當下連續譜極限星等者。
2. 採兩段式篩選：先求出所有合格候選星的最小高度差 `bestAltDiff = min(|alt_standard − alt_target|)`，再從 `altitudeDiffDeg ≤ bestAltDiff + 2.0°`（`StandardStarMatcher.altitudeToleranceDeg`）的候選中，選出與目標角距（`angularSeparationDeg`）最小者；若角距相同，依序比星等（較亮優先）與 ID。

## 4. 光譜極限星等與設備過濾

光譜觀測將星光色散到數百至數千像素，極限星等遠亮於直接目視或成像。模型以 200 mm 口徑、暗空（SQM ≥ 21.0）、天頂為基準：

    LM_zenith = base_200 + 5·log10(D / 200 mm) − (lightLoss − 0.4) − skyPenalty
    LM(alt)   = LM_zenith − k·(X(alt) − 1)

| 參數 | 透射光柵（R ≈ 100，如 Star Analyser 100） | 中高解析光譜儀（R ≈ 1000+） |
|---|---|---|
| `base_200`（連續譜恆星） | 9.5 mag | 7.5 mag |
| 發射線星雲加成（能量集中於窄發射線） | +1.5 mag（11.0 mag） | +1.5 mag（9.0 mag） |
| 天空亮度懲罰斜率（SQM < 21.0 時） | 0.35 mag / mpsas | 0.20 mag / mpsas |

- 消光係數 `k` 沿用 `defaultExtinctionK = 0.20` mag/airmass，大氣質量 `X(alt)` 採 Kasten–Young 公式。
- 若使用者尚未設定光譜設備（`SpectrographKind.none` 或無設備檔），自動以入門透射光柵（R ≈ 100）預估並標記 `isEstimatedWithDefaultGrating = true`；若為肉眼檔則以 80 mm 口徑預估並標記 `isEstimatedAperture = true`，供介面提示使用者前往設備設定。
- **無狹縫透射光柵角徑上限**：當 `effectiveSpectrograph == SpectrographKind.transmissionGrating`（含未設光譜設備之預設預估）且目標 `sizeArcmin > SpectralLimitModel.slitlessMaxExtentArcmin`（`2.0′`）時，將該延伸星雲判為不可行（`SpectrumInfeasibleReason.tooExtendedForSlitless`），不納入推薦並計入 `filteredOutCount`。
- **有狹縫光譜儀之延伸目標近似**：`highResSpectrograph` 目前仍以積分星等與發射線加成估算可達性（不受無狹縫角徑上限排除）；後續版本改採星雲核心面亮度搭配狹縫取樣面積建模（避免以整片均勻圓盤平均面亮度低估如 M42 亮核之可觀測性）。
- 預設過濾掉無法達 `minAltitudeDeg`、超過無狹縫角徑上限或 `target.magnitude > LM(bestAlt)` 的目標，並於 `filteredOutCount` 記錄被濾除筆數。

## 5. 行星與月光（T6.6）

月球、木星、土星、天王星、海王星以「反射的太陽光」處理：連續譜用 G 型色溫，吸收線用太陽的主要譜線；四顆行星另加甲烷帶。位置逐時間步由 `AstroEngine.position` 計算，星等取太陽午夜的視星等，沿用第 4 節的高度門檻、極限星等與無狹縫角徑上限（月球 31′，需狹縫光譜儀；行星角徑都小於 2′）。

甲烷帶波長（`spectral_lines.dart`，常數旁有出處）：

| 圖上中心 (nm) | 文獻區間 (Å) | 用於 |
|---|---|---|
| 541.4 | 5368–5459 | 天王星、海王星 |
| 576.0 | 5732–5788 | 天王星、海王星 |
| 619.0 | 6180–6200 | 四顆行星 |
| 666.3 | 6627–6699 | 天王星、海王星 |
| 726.6 | 7174–7358 | 四顆行星（超出 720 nm，圖上只看得到藍側） |

- 區間出自 F. Joos & H. M. Schmid, *Limb polarization of Uranus and Neptune. II*（arXiv:astro-ph/0612213）表 1。
- 木星、土星的 619／727／890 nm 甲烷帶：NASA/JPL PIA02865（https://www.jpl.nasa.gov/images/pia02865-jupiter-clouds-in-depth/）。
- 圖上的帶深只是示意（依表 1 各區間反照率的高低排序），不是實測深度。
- **太陽本身不列入**：`SpectrumPlanner` 只在太陽低於地平線的取樣點評分，沒有任何直接太陽光譜目標。

