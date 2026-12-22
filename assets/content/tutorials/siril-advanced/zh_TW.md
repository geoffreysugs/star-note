# Siril 進階：背景、色彩與拉伸

這篇從疊好的線性影像開始，把挑片、去背景、校色、降噪、拉伸和星點處理做細。內容依 Siril 1.4.6 下載頁與官方 1.4 系列文件核對；名稱以英文介面為準。還不熟腳本疊圖的話先看 [Siril 深空處理入門](tutorial:siril-deep-sky)。

## 開始之前

這一步讓每個階段都能回頭。

- 降噪、背景和校色都在**線性**影像上做，最後才拉伸。
- 盡量用 32 位元處理。16 位元影像在去背景後比較容易出現色階斷層。
- 每完成一步另存一個 FITS，檔名寫上做了什麼。
- 螢幕的 **AutoStretch** 只是預覽，資料仍是線性。

## 先挑掉壞影格

這一步在重新疊圖前排除拖線、薄雲和失焦的影格。

1. 腳本跑完後載入對齊過的序列，切到 **Plot** 分頁。
2. 依序看 **FWHM**（星點大小）、**Roundness**（圓度）、**Background**（天空亮度）和 **# Stars**（用於對齊的星數）。**wFWHM** 會把星數一起考慮，容易抓出被雲遮到的影格。
3. 在圖上點一個點可以排除或開啟那張影格；也可以框選一批後按右鍵。
4. 只排除明顯離群的。排掉太多，雜訊反而上升。
5. 用剩下的影格重新疊圖。

## 去背景梯度

這一步移除光害和月光造成的漸層，但不能吃掉天體。

1. 開啟 **Image Processing → Background Extraction**。
2. 設 **Samples per line**，按 **Generate**。亮區超過 **Grid tolerance** 的地方不會放點；梯度很強時可勾 **Keep all samples**，再手動刪掉蓋到天體的點。
3. 左鍵可新增取樣點，右鍵移除。
4. **Polynomial**：先用階數 1；階數太高會過度修正。**RBF**：彈性較大，**Smoothing** 從 50% 開始，通常需要的取樣點比多項式少。
5. **Correction** 選 **Subtraction** 處理光害、月光這類相加的梯度。**Division** 用於暗角這類相乘的問題，但暗角應該優先用平場解決。
6. 出現色帶時勾 **Add dither**。
7. 按 **Compute Background** 預覽，按住 **Show original image** 比較，再按 **Apply**。

梯度在整晚中旋轉、單次去不乾淨時，可以改在疊圖前對每張影格用一階的背景移除（主控台指令 `seqsubsky`）。

## 用 SPCC 校色

這一步依星表光譜和你的感光元件、濾鏡校正顏色。

1. 影像必須仍是線性，而且已經解析座標；沒有的話先用 **Image Plate Solver**。
2. 開啟 **Image Processing → Color Calibration → Spectrophotometric Color Calibration**。
3. 選對單色或彩色，再選感光元件和濾鏡；找不到完全相同的就選最接近的。
4. 單眼相機清單裡的感光曲線是整台相機量的：**沒改機的相機，低通濾鏡選 Full spectrum**，選原廠濾鏡會重複計算一次。
5. 白參考預設是 **Average Spiral Galaxy**；想以太陽光為白色時選 G2V 型恆星。
6. SPCC 預設向 Gaia 線上星表查詢，需要網路；也可以安裝離線星表。

## 線性階段降噪

這一步在拉伸前壓雜訊。

1. 開啟 **Image Processing → Noise Reduction**。
2. **Cosmetic Correction** 預設開啟，先清掉孤立的亮點暗點。
3. 次要演算法一次只能選一種：**Anscombe VST** 適合訊號很少的影像；**Data Adaptive Dual Domain Denoising** 細節保留較好但較慢；**SOS** 重複迭代。
4. 用 **Modulation** 控制強度：1 是完全套用，調低會混回原圖，背景太像塑膠時使用。
5. 用 **ROI Preview** 放大看暗星雲和小星點有沒有被抹掉。

## 分次拉伸

這一步把暗部拉出來，同時不讓星點膨脹和亮部爆掉。

1. 想保留星色可以先用一次溫和的 **Asinh Transformation**。
2. 開啟 **Generalised Hyperbolic Stretch**。第一次把對稱點 **SP** 放在直方圖主峰稍左，**b** 用 6 以上，**D** 慢慢加到主體剛浮現。
3. 之後每次只處理一段亮度：SP 點在想加強對比的位置，確認後按 **Apply**，再做下一次。
4. 用 **HP** 保護亮部，避免星點變胖。
5. 背景太亮時，把拉伸類型改成線性的黑點移動（**BP shift**）往左收。
6. **Histogram Transformation** 用來微調。畫面上有被裁掉的像素百分比，保持很小；它的自動拉伸按鈕不建議直接套用。

## 星點與色彩收尾

這一步控制星點搶戲和殘留的綠色。

- **分離星點**：StarNet 要另外下載。Siril 內建的 StarNet 介面已標為過時，StarNet 2.5 要透過腳本庫裡的 Python 腳本使用。分離後分別處理星雲和星點，再用 **Star Recomposition** 合回去。
- **去綠雜訊**：**Remove Green Noise** 要在拉伸之後用，保持勾選 **Preserve lightness**。有彗星或行星狀星雲時，綠色可能是真的。
- **飽和度**：**Color Saturation** 的 **Background factor** 讓太暗的背景不被加色，避免彩色雜訊。
- 最後存一份 32 位元 FITS 或 TIFF，再輸出分享用的 JPEG。

## 疑難排解

**去背景後天體周圍有暗圈**
- 症狀：星雲或星系外圍比背景黑。
- 原因：取樣點蓋到天體，或模型彈性太大。
- 解法：復原，刪掉那些點；降低階數或提高 Smoothing。

**SPCC 解不出座標或校色很怪**
- 症狀：解析失敗，或整張偏單一顏色。
- 原因：焦距與像素尺寸不對、影像已經拉伸過、濾鏡選錯。
- 解法：回到線性影像，確認資料後重做解析。

**拉伸後星點又大又白**
- 症狀：星點蓋過目標。
- 原因：一次拉太多、沒有保護亮部。
- 解法：改用多次小幅的 GHS，或分離星點後分開拉。

## 延伸閱讀

- [Siril 使用手冊（英文）](https://siril.readthedocs.io/en/stable/)
- [Siril 官方教學（英文）](https://siril.org/tutorials/)
- [Siril 深空處理入門](tutorial:siril-deep-sky)
