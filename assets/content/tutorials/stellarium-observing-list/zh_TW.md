# 把觀測清單帶到 Stellarium

Star Note 可以把觀測清單匯出成 Stellarium 的 `.sol` 檔，在電腦上的星圖逐一找目標、核對位置。內容依 Stellarium 26.3 的觀測清單功能核對。

## 開始之前

這一步確認兩邊的角色。

- 匯出是單向的：Star Note 匯出給 Stellarium。Star Note 的匯入功能只讀自己的分享清單，不讀 `.sol`。
- `.sol` 檔不含你的觀測地點經緯度。地點和時間要在 Stellarium 自己設定。
- 從 [Stellarium 官方網站](https://stellarium.org/) 下載安裝。

## 在 Star Note 匯出

這一步產生 `.sol` 檔。

1. 在夜空頁按 **匯出**。
2. 檔案格式選 **Stellarium 觀測清單 (.sol)**。
3. 選匯出範圍：僅整晚行程表、目前篩選清單，或全部可見目標。
4. 按 **匯出檔案**。Windows 預設存到「文件」下的 Star Note 資料夾；Android 可以按「選擇儲存位置…」。
5. 手機匯出時，把檔案傳到電腦（雲端硬碟或傳輸線）。

## 匯入 Stellarium

這一步把清單載入星圖。

1. 在 Stellarium 按 **Alt+B** 開啟 **Observing lists** 視窗（快速鍵可能被自訂過，可在快速鍵設定裡查）。
2. 按 **Import list...**，選剛才的 `.sol` 檔。
3. 在清單上方的下拉選單確認選到匯入的清單。

![Observing lists 視窗：已匯入 Star Note 的清單，目前選取火焰星雲](images/observing-lists.webp)

## 使用清單

這一步用星圖核對每個目標。

1. 先在 Stellarium 的地點視窗設定你的觀測地點，在日期時間視窗設定觀測當晚。
2. 雙擊清單中的目標，畫面會移到它。
3. 按 **Highlight all** 在天空上標出清單內的所有目標；**Clear highlight(s)** 移除標記。
4. 「Also load」的地點、日期等勾選框保持不勾，避免覆蓋你剛設定的值。
5. 和 Star Note 的高度、方位比對。兩邊時間與地點相同時應該很接近；差很多時先檢查時區。

## 疑難排解

**雙擊目標沒有反應**
- 症狀：清單有這一列，畫面不動。
- 原因：Stellarium 用星表編號尋找目標，找不到這個編號（例如它沒有載入該星表、彗星或小行星沒有資料）。
- 解法：用搜尋（F3）手動找；彗星和小行星要先在 Stellarium 的太陽系編輯器外掛匯入軌道資料。

**目標位置和 Star Note 對不上**
- 症狀：高度或方位差很多。
- 原因：Stellarium 的地點、日期、時間或時區不同。
- 解法：把地點和時間改成和 Star Note 一致。

**匯入時看不到檔案**
- 症狀：選檔視窗裡找不到匯出的檔案。
- 原因：副檔名篩選不是 `.sol`，或檔案在別的資料夾。
- 解法：確認篩選選到 Stellarium Single Observing List，並到匯出時顯示的路徑找。

## 延伸閱讀

- [Stellarium 使用手冊（英文）](https://stellarium.org/guide/)
- [今晚拍 M42](tutorial:m42-tonight)
