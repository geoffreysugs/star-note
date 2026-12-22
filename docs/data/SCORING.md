# 評分模型（觀測容易度 0–100）

程式：`lib/core/sky/sky_model.dart`（目標方向的天空亮度）、`lib/core/sky/observability.dart`（評分）、`lib/core/weather/weather_conditions.dart`（天氣條件換算）。
測試：`test/core/sky/sky_model_test.dart`、`test/core/sky/observability_test.dart`、`test/core/weather/weather_test.dart`。

v1 只看「此刻、此地、這台設備能不能看到」；v1.1 加入可選的天氣乘法修正（未提供天氣時 `weatherFactor = 1.0`，結果與 v1 完全一致）。個人偏好、整晚排序（T1.10）不在本文件範圍內。
進階模式的自訂權重見第 7 節。

## 1. 目標方向的天空亮度

三項以亮度（nL）相加，再換回 mag/arcsec²：

| 項目 | 模型 | 來源 |
|---|---|---|
| 暗天空（自然 + 光害） | B(Z) = B_zen · 10^(−0.4k(X−1)) · X | Krisciunas & Schaefer 1991 (K&S) eq. 2；B_zen 來自 T1.4 光害地圖或使用者的 Bortle/SQM |
| 月光 | K&S eqs. 15、20、21（Rayleigh + Mie 散射，相位角 α 的月亮亮度） | K&S 1991, PASP 103, 1033 |
| 曙暮光 | 天頂亮度隨太陽高度線性內插：日落 8.0、−6° 12.0、−18° 23.5 mag/arcsec²；白天固定 4.0 | **本專案近似**，非擬合模型；太陽模組需要時再換成量測剖面 |

- 散射用的大氣質量 X = (1 − 0.96 sin²Z)^−½（K&S eq. 3），地平線處為 5；目標星光的消光則用 Kasten–Young 大氣質量。
- 消光係數 k 預設 0.20 mag/大氣質量（低海拔一般值；K&S 毛納基用 0.172）。
- 月距 < 10° 時散射函數超出擬合範圍，取 10° 的值（低估），呼叫端應視為「在月光眩光內」。
- 地平線光罩（城市光源方向性）未建模。
- nL ↔ mag/arcsec²：B = 34.08 exp(20.7233 − 0.92104 V)（K&S eq. 1；22.0 ≈ 54 nL）。

驗證：月光公式與手算一致（滿月高 60°、目標高 60°、相距 60°、k = 0.172 → 1390 nL）；滿月下暗空 SQM 約 18.4，與觀測者常見讀數 18–19 相符。

## 2. 能見餘裕（margin，星等）

正值表示應該看得到。

**點光源**（恆星、行星、角徑 < 0.3′ 的天體）：

    margin = LM − (m + k(X − 1))
    LM     = NELM(S) + 5·log10(D / 7 mm) − 光學損失

NELM(S) 用 T1.4 的 Unihedron 公式，S 為目標方向的天空亮度。NELM 本身是天頂經驗值，已含 1 個大氣質量的消光，所以只扣 X − 1。光學損失：望遠鏡 0.4、雙筒 0.3、肉眼 0。

**延伸天體**：取點光源餘裕與「對比餘裕」中較小者。

對比 C = 10^(−0.4(SB − S))，SB 為平均表面亮度（星等分攤到橢圓面積，再加 kX 消光）。放大倍率不改變 C，但改變眼睛的閾值：

    log10 Cth = −2.0 + 0.12·(B_eye − 17) + log10(1 + 300′/θ)

- B_eye：眼睛看到的背景 = S + 光學損失 + 5·log10(7 / 出瞳)；倍率越高背景越暗、閾值越高。
- θ：視角大小 = 等效直徑 × 倍率。size 項斜率 1（Piper 定律）；最初試 Ricco（斜率 2、30′）時口徑對 M101 這類中型暗星系完全沒有幫助，與經驗不符，改為 Piper 斜率與 300′。
- 在設備的倍率範圍（出瞳 7 mm 到 2×口徑、上限 350×；雙筒固定）內取 17 個對數等距倍率，取最佳者。

    對比餘裕 = 2.5·(log10 C − log10 Cth)

### 常數如何定

三個常數（−2.0、0.12、300′）不是由視覺實驗資料擬合，而是用觀測者普遍經驗當錨點調整（測試「visibility anchors」）：

| 目標 | 條件 | 期望 |
|---|---|---|
| 6 等星 | 肉眼 Bortle 2 / 6 | 看得到 / 看不到 |
| M31 | 肉眼 Bortle 2 / 8 | 容易（> 1） / 看不到 |
| M33 | 肉眼 Bortle 2 / 5 | 勉強 / 看不到 |
| M13 | 肉眼 Bortle 2 / 6；10×50 Bortle 6 | 勉強 / 看不到；容易 |
| M57 | 肉眼；80 mm Bortle 6 | 看不到；看得到 |
| M101 | 200 mm Bortle 2 / 8 | 看得到 / 看不到 |
| M51 | 200 mm Bortle 6；10×50 Bortle 8 | 看得到；看不到 |
| 14 等小星系 | 200 / 400 mm Bortle 2 | 看不到 / 勉強 |

另有單調性測試：口徑變大、天空變暗、高度變高都不會讓分數變差。

## 3. 分數

    score = 100 · visibility · altitudeFactor · weatherFactor
    visibility     = 1 / (1 + e^(−2.5·margin))      （+1 mag → 0.92，−1 mag → 0.08）
    altitudeFactor = smoothstep(最低高度 → 40°)      （預設最低高度 10°）
    weatherFactor  = 1.0（未提供天氣時）或見第 5 節

高度因子處理消光以外的低空問題（視寧度、霧霾、遮蔽）。

## 4. 主要限制因素（給 UI 說明「為什麼分數低」）

依序判斷：高度因子 < 0.5 → 高度；margin ≥ 1 → 無；曙暮光大於其他兩項總和 → 曙暮光；月光 > 暗天空 → 月光；換成無光害天空（22.0）時 margin ≥ 0.5 → 光害；否則 → 口徑。提供天氣時另加天氣覆寫條件（見第 5 節）。

## 5. 天氣修正（v1.1）

由 Open-Meteo 逐時預報（`WeatherConditions.evaluateHour` → `toObservabilityCondition`）換算三個歸一化輸入（皆在 0..1）：

1. **有效雲量** `c`（`effectiveCloudFraction`，0 = 晴朗、1 = 全陰）：依低／中／高雲的光學厚度做獨立層重疊加權，低雲權重 **1.0**、中雲 **0.85**、高雲（卷雲）**0.55**：

       weighted = 1 − (1 − low)·(1 − 0.85·mid)·(1 − 0.55·high)
       c = max(weighted, 0.5 · total)

   當分層雲量全為 0 但總雲量 `total > 0` 時，直接取 `c = total`。

2. **不含雲大氣透明度** `t`（`aerosolTransparencyIndex`，1 = 乾燥清澈）：由 2 m 相對濕度（`relative_humidity_2m`）與氣溫－露點差（`temperature_2m − dew_point_2m`）計算水氣與霧霾衰減：

       rhExcess = clamp((RH − 45) / 55, 0, 1)
       humidityFactor = 1 − 0.48 · rhExcess²
       dewFactor = (dewSpread < 3°C) ? 1 − 0.30 · clamp((3 − dewSpread) / 3, 0, 1) : 1.0
       t = humidityFactor · dewFactor

   評分路徑使用不含雲的 `aerosolTransparencyIndex`，避免雲量在 `t` 與 `clear = 1 − c` 中被重複計算兩次（介面摘要列顯示的整體透明度另乘 `1 − c`）。

3. **視寧度** `s`（`seeingIndex`，1 = 氣流平穩）：由 10 m 地面風速（`wind_speed_10m`）、10 m 陣風差（`wind_gusts_10m`）與 250 hPa 高空噴流風速（`wind_speed_250hPa`）相乘估算，不乘雲量：

       surfaceFactor = 1 − 0.65 · clamp((wind10m − 8) / 37, 0, 1)
       gustFactor    = (gusts > wind10m + 8) ? 1 − 0.25 · clamp((gusts − wind10m − 8) / 25, 0, 1) : 1.0
       jetFactor     = 1 − 0.55 · clamp((wind250hPa − 45) / 115, 0, 1)
       s = surfaceFactor · gustFactor · jetFactor

### 三種目標敏感度公式

令 `clear = 1 − c`，`ObservabilityModel.weatherFactor` 依 `WeatherSensitivity` 計算乘法係數（夾在 0..1）：

| 敏感度 `WeatherSensitivity` | 適用目標 | 公式 | 設計考量 |
|---|---|---|---|
| `deepSky` | 星系、星雲、星團 | `clear^1.4 · (0.82·(0.20 + 0.80·t) + 0.18·(0.50 + 0.50·s))` | 暗弱延伸天體對雲量與透明度最敏感，些許雲霧即大幅降低對比 |
| `planetary` | 行星、月球 | `clear · (0.78·(0.20 + 0.80·s) + 0.22·(0.40 + 0.60·t))` | 高倍細節取決於視寧度，對薄雲與輕微霧霾容忍度較高 |
| `star` | 亮星 | `clear^1.1 · (0.60·(0.30 + 0.70·t) + 0.40·(0.40 + 0.60·s))` | 介於深空與行星之間，同時受雲量、透明度與星點閃爍影響 |

### 限制因素改判為 `LimitingFactor.weather` 的條件

當同時滿足以下條件時，將原本的限制因素改判為 `LimitingFactor.weather`：

    weather != null && wFactor < 0.6 && altFactor >= 0.5 && (baseLimit == none || visibility >= 0.5)

理由：只有在目標仰角足夠（`altFactor >= 0.5`）且在無雲條件下本來就看得到或接近看得到（`baseLimit == none || visibility >= 0.5`）時，才應告訴使用者「是因為天氣不好才看不到」；若目標原本就太低、太暗或口徑不足，維持原本的 `altitude`／`aperture`／`skyBrightness` 提示才不會誤導。

## 雙星與變星（T5.5a）

### 雙星分離（`lib/core/sky/double_star.dart`、`ObservabilityModel.scoreDoubleStar`）

能見度用**較暗的那顆**照第 1–3 節的點光源公式算（天氣用恆星敏感度），再乘上分離係數。

- 可分開的最小角距 = max(眼睛 240″ ÷ 最高倍率, max(Dawes 116″ ÷ 口徑 mm, 視寧度)) × 亮度差修正。
  肉眼只用 240″。視寧度無預報時 1.2″，有預報時 0.7″ + 2.3″ × (1 − 視寧度指數)。
- 亮度差修正 = 10^(0.12 × max(0, Δm − 1))。
- 分離係數：實際角距 ÷ 最小角距，0.8 以下為 0、1.4 以上為 1，中間平滑漸變。
- 係數 < 0.5 且沒有其他限制時，限制因素為 `resolution`。

常數是依常見觀測經驗定的（天鵝座 β 在 10×50 雙筒勉強可分、開陽與輔肉眼可分），不是實測擬合。

### 變星亮度（`lib/core/sky/variable_star.dart`）

- 食雙星（`EA`）：除了食甚前後（假設占週期 12%，線性深入）維持最亮。
- 脈動變星（`M`、`DCEP`、`CW*`、`RR*`）：最亮到最暗之間用餘弦內插，曆元為極大。
- 其他類型，或缺週期／曆元：取亮度範圍中點，`phased = false`。
- 一律是**估計值**，介面必須這樣標示；長週期變星可能差數週、每輪亮度也不同。

### 併入清單（`lib/core/plan/visual_stars.dart`、`TonightPlanner`）

- 位置相距 60″ 內且亮度相符的視為同一顆星，只列一筆；HYG 把五車二、北河二、南門二等亮伴星另列一筆，60″ 內只留最亮的主星；亮星（HYG ≤ 3.0 等）沿用原本的識別碼。
- 雙星取當晚評分最高的一對（同分取分得最開的），因為最開的一對可能伴星太暗而看不到（例如雙筒看天鵝座 61）。亮星或變星若當晚用雙星評分達不到可見門檻，仍照單星評分（例如肉眼看織女星）。
- 變星以太陽午夜的估計亮度評分；沒有可用週期的亮星沿用星表亮度。
- 「全部」清單只列亮星與排進行程的雙星／變星（完整清單在各自的分類），行程最多考慮 3 組雙星、2 顆變星，避免上千筆暗目標蓋過其他目標。

## 6. 已知限制與後續

- 瞳孔固定 7 mm；年長觀測者（5–6 mm）的肉眼與低倍結果會偏樂觀。
- 只有 V 星等的資料才準；只有 B 星等時用 B − 0.8（多數是星系的典型色指數）。
- 行星狀星雲等高表面亮度小天體用平均表面亮度，對亮核天體（M51、球狀星團）偏保守。
- 未考慮觀測者經驗、斜視、濾鏡（UHC/OIII）、行星細節。
- 曙暮光模型是近似值，日落附近（太陽觀測）不可依賴它做安全判斷。

## 7. 自訂權重（進階模式，T6.5）

程式：`lib/core/sky/score_weights.dart`、`ObservabilityModel._weightedScore`。測試：`test/core/sky/score_weights_test.dart`。

前五個權重是各因子的指數，範圍 0..2。指數為預設值（前四項 1、難度偏好 0）時直接走第 3 節原公式，結果逐位元相同。新手模式一律用預設。

    visibility = equipment × sky
    equipment  = max(visibility, 無光害、無月光、無曙暮光的天空下的 visibility)   （設備能力）
    sky        = visibility / equipment                                          （天空亮度）
    ease       = clamp(margin / 2, 0, 1)

    score = 100 · equipment^we · sky^ws · altitudeFactor^wa · weatherFactor^ww · (0.5 + 0.5·ease)^wd

| 權重 | 對應計畫 4.7 的項目 | 預設 |
|---|---|---|
| wa | 高度／大氣質量 | 1 |
| ws | 天空亮度（光害、月光、晨昏） | 1 |
| we | 設備能力 | 1 |
| ww | 天氣 | 1 |
| wd | 個人偏好／難度（偏好好找的目標） | 0 |

限制（不論權重為何）：

- 低於地平線或地景遮蔽：0（在套用權重之前就回傳）。
- 某因子剛好是 0（低於最低高度、全陰）：分數 0，權重 0 也一樣。
- margin < 0（依模型看不到，含超出設備能力）：分數不得高於預設分數，只能更低。
- 雙星分離係數不加權；係數 < 0.5（分不開）時，分數不得高於預設分數。
- 各因子與結果都在 0..1／0..100 內。
- 限制因素（第 4 節）不受權重影響。太陽濾鏡安全檢查與近太陽警告與評分無關，不受影響。

### 目標類型偏好（T6.25）

第六個選項 `preference`（0..2，預設 0）加上一組勾選的天體類型。只有類型被勾選、margin ≥ 0 且分數 ≥ 40（可見門檻）的目標才加分，加在上面算出的分數之後：

    score' = score + 0.25 · preference · min(score − 40, 100 − score)

- 預設（0 或沒勾任何類型）時分數與沒有這個選項完全相同。
- 看不到的目標（低於門檻、margin < 0、雙星分不開）不加分，也不會因此進入可見清單。
- 只增不減、同類目標的相對順序不變、不超過 100；限制因素不受影響。
- 行星類型包含月球。「推薦」頁（`recommendations.dart`）的偏好是另一套，互不影響。
