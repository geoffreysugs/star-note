# N.I.N.A. 進階：整晚自動拍攝

這篇給已經用 N.I.N.A. 拍過幾次的人：用 Advanced Sequencer 把對準、對焦、導星、中天翻轉和收工排成一套能應付整晚變化的流程。內容依 N.I.N.A. 3.2 的下載頁與官方線上文件核對；名稱以英文介面為準。

## 開始之前

這一步確認每個環節單獨都能成功。序列只是照順序呼叫它們。

- 手動做得到以下四件事：解析成功、自動對焦出現對稱的曲線、PHD2 能導星、赤道儀能停放與解除停放。做不到就先看 [N.I.N.A. 入門](tutorial:nina-basics)。
- PHD2 的 **Tools → Enable Server** 要勾選，N.I.N.A. 才能下導星與抖動指令。
- **Options → Plate Solving** 的 **Plate Solver** 與 **Blind Solver** 都設好，見 [ASTAP 入門](tutorial:astap-basics)。
- 在白天確認鏡筒過中天前後不會撞到腳架，線材在兩側都不會拉扯。

## 理解序列的結構

這一步決定每個指令、條件和觸發要放在哪一層。

- **Start、Target、End** 三區：開機動作、各目標、收工動作。
- **指令組（Instruction Set）** 可以層層包起來。**Deep Sky Object** 指令組帶有目標座標，裡面的對準指令會自動使用。
- **Loop Conditions** 決定指令組要重複到什麼時候，時間類條件成立與否會持續檢查，到時會中斷正在執行的動作。
- **Triggers** 在指令組內每個指令結束後檢查，事件發生就插入執行。放在外層的觸發，裡層的曝光也會套用。
- 指令旁出現紅色驚嘆號代表前提沒滿足，**這個指令會被跳過**。開始前把每個驚嘆號都處理掉。
- 每個指令的三點按鈕可以設定 **Number of attempts** 和 **On error**：繼續、跳過目前指令組、中止，或跳到收工區。要確保失敗時赤道儀最後仍會停放，選跳到收工區比直接中止合適。

## Plate Solving 的整晚設定

這一步讓無人看管時的解析失敗能自己恢復。

- **Pointing Tolerance** 的單位是角分。太小會一直重拍。
- **Number of Attempts** 設大於 1 才會重試，**Delay between attempts** 的單位是分鐘；薄雲經過時間隔幾分鐘再試比較有用。
- 開啟 **Use Blind Solver For Failures**。
- 解析曝光、濾鏡和 **Binning** 要讓畫面穩定有足夠星點。解析失敗的影像會留在 `%LOCALAPPDATA%\NINA\PlateSolver\Failed`，隔天可以打開看原因。
- **Slew and center** 會先停止導星，對準後再恢復。只想讓赤道儀知道目前指向、不移動時用 **Solve And Sync**。
- 長時間拍攝可以加 **Center After Drift** 觸發：每隔幾張在背景解析影像，偏離超過設定的角分就重新對準。

## 自動對焦調校

這一步找出可靠的步長與曝光，並決定什麼時候重新對焦。

1. **AF Method** 用 **Star HFR**。**Auto Focus Initial Offset Steps** 一般用預設的 4。
2. 找步長的一個做法：從準焦位置往外移，直到 N.I.N.A. 幾乎偵測不到星，取這段總步數的八成，再除以 Initial Offset Steps。
3. 曝光要讓亮星接近但多數不飽和，失焦到曲線兩端時仍偵測得到星。
4. **AF Curve Fitting** 官方建議 **Hyperbolic**。
5. 反向間隙補償建議用 **Overshoot**，IN 或 OUT 只填一個，官方建議 OUT。
6. 用離軸導星時開啟 **AF Disable Guiding**。
7. 對焦後的 HFR 比開始時差 15% 以上會判定失敗並回到原位。紀錄在 `%LOCALAPPDATA%\NINA\Autofocus\`。

重新對焦的觸發：

- **AF After Temperature Change**：調焦器有溫度探頭時使用。
- **AF After Filter Change**：沒有設定濾鏡焦點偏移時使用。
- **AF After HFR Increase**：星點持續變大就重新對焦；視寧度差的夜晚容易誤觸發。
- 依張數或時間重新對焦的觸發，官方文件不建議當成主要方法。

## 中天翻轉

這一步讓赤道儀在安全的時間換邊，再回到原目標。

在序列加上 **Meridian Flip** 觸發，再到 **Options → Imaging** 設定：

- **Minutes after Meridian** 與 **Max. Minutes after Meridian**：過中天後最早與最晚的翻轉時間。兩者拉開一段範圍時，曝光在範圍內結束就直接翻轉，不用空等。
- **Use Telescope Side of Pier**：官方強烈建議開啟。
- **Recenter after flip**：開啟，翻轉後重新解析對準。
- **Scope Settle time**：翻轉後第一次解析星點拖線時加長。
- **Auto Focus after Flip**：主鏡會位移或翻轉後焦點會跑時開啟。
- **Pause before meridian**：只有器材在過中天前就會碰到腳架才設定，否則保持 0。

## 排出一整晚

這一步把前面的設定排成順序。

1. **Start**：**Cool Camera**、**Unpark Scope**、**Wait For Time**（例如 **Astronomical Dusk**）。
2. **Target**：**Slew and center** → **Run Autofocus** → **Start Guiding** → **Smart Exposure**。
3. 目標指令組的條件：**Loop Until Time**（例如 **Astronomical Dawn**）或 **Loop Until Altitude Sets Below**。
4. 觸發：**Meridian Flip**、**Dither After Exposures**、對焦觸發、**Restore Guiding**（雲過後重新開始導星）。
5. 多個目標時，每個目標一個 Deep Sky Object 指令組，可用 **Wait Until Above Horizon** 等它升起。
6. **End**：**Stop Guiding**、**Park Scope**、**Warm Camera**。
7. 有安全監控設備時加 **Loop While Safe**，並同時搭配時間條件，避免一直迴圈。
8. 按 **Ctrl+S** 存檔，常用的指令組另存成範本。

## 交給它之前

這一步在睡覺前把整條流程看過一次。

1. 先用短曝光、少張數跑完 Start、一輪 Target 和 End。
2. 正式開始後看到第一次抖動完成、第一張長曝光正常再離開。
3. 電腦關閉自動睡眠與自動更新重開機，硬碟空間足夠。
4. 有下雨可能、又沒有自動屋頂與安全監控時，不要整晚無人看管。

## 疑難排解

**序列跳過某個指令**
- 症狀：例如沒有冷卻或沒有對焦就開始拍。
- 原因：指令的前提沒滿足（設備沒連上或不支援），被標了紅色驚嘆號。
- 解法：滑鼠停在驚嘆號看缺什麼，補上後重新開始。

**雲過後一直拍偏掉的畫面**
- 症狀：天亮後發現後半段目標跑掉或沒有導星。
- 原因：導星停了沒有重啟，赤道儀持續漂移。
- 解法：加 **Restore Guiding** 與 **Center After Drift**。

**翻轉後解析失敗**
- 症狀：翻轉後停住不拍。
- 原因：鏡筒還在晃、焦點跑掉或雲。
- 解法：加長 **Scope Settle time**、開啟 **Auto Focus after Flip**、增加解析重試次數。

## 延伸閱讀

- [N.I.N.A. 使用手冊（英文）](https://nighttime-imaging.eu/docs/master/site/)
- [N.I.N.A. 入門](tutorial:nina-basics)
- [PHD2 進階：判讀曲線與調校](tutorial:phd2-tuning)
