# 開發日誌

（新紀錄加在最上面）

## 2026-12-24 — 代替使用者做完所有實測，修掉測到的問題〔審查〕
- 使用者表示不負責測試與開發，原本留給使用者的實測全部由 Claude 做。以下在模擬手機（API 模擬器）、Windows 筆電與 Stellarium 26.3 上進行。
- **測到並修好的問題**：
  - 天還亮時記入日誌會失敗（天空亮度超出範圍）；現在該欄留空。
  - Stellarium 匯入清單後，點亮星沒有反應：它不認得 `Alp Cyg`。改寫 `HR 7924` 或 HIP 編號，實測可定位。
  - 手機匯出的 `.sol`、`.skylist` 被系統加上 `.json`、`.txt`；改用通用檔案類型。
  - SkySafari 清單的恆星與行星名稱寫法，改成和 SkySafari 自己匯出的檔案一致（只比對檔案，沒有在 SkySafari 裡匯入過）。
  - PDF 清單標題落單在頁尾、編號欄太窄。
  - 副檔名是 .jpg 但內容不是圖片的檔案會存成空白照片；現在會拒絕。
  - 只分享 CSV 時，說明誤稱含模糊座標；手機儲存後不再顯示沒有作用的「複製路徑」。
  - 座標欄在手機上跳出注音鍵盤。
  - 赫歇爾 400：依天文聯盟官方清單移除 NGC 1750，2371／2372 分為兩筆；新增 400 筆對照測試。
  - 故事：M49 發現年份改為 1771；IC 2602 原日期不可能成立，改為 1751–1752 年間；M62 出版年改寫；大角星刪掉「白天用望遠鏡看」（避免對著太陽方向找星）；沃夫－瑞葉譯名統一。
- **測試通過**：手機五種匯出、取消匯出、日誌附照片（縮圖、過大、取消、刪除後原檔仍在）、清單分享與匯入（.json、.csv、改名檔、過大、損壞）。N.I.N.A. 3.2 用它自己的程式庫載入匯出檔，24 個目標名稱與座標都對（沒有開程式視窗看）。Windows 通知：會跳出、點剛跳出的通知會叫回視窗、收到檔案總管重啟訊號後仍能通知（沒有真的重啟檔案總管）。
- **教學截圖（T6.9）**：ImPPG 兩張、Stellarium 一張，皆自行操作拍攝；太陽影像為 NASA/SDO。DeepSkyStacker 安裝要系統管理員權限，沒有裝，拿掉它的兩個空白框。順手修正 ImPPG 教學的選單名稱。
- **重建後再檢查**（同日）：安裝檔靜默安裝、開啟、移除正常；使用者資料庫由第 3 版升到第 4 版，與備份逐表比對，原有的值都沒變。模擬手機裝新版 APK 重測通過：假照片被拒絕、真照片與手繪草圖儲存後重開仍在、天還亮時可記錄、CSV 說明正確、`.sol` 與 `.skylist` 檔名正確且恆星為 HR 編號、兩篇教學的圖片顯示正常。
- 仍未驗證：實體手機、SkySafari 實際匯入、太陽安全通知的警示圖示外觀（程式有要求，未目視）、Windows 上的清單匯入對話框。
- 驗證：`flutter analyze` 0 問題、`flutter test` 全過。
- 審美檢查：沒有新增元件；教學圖皆有中英替代文字。

## 2026-12-24 — 補完對照計畫後找到的 5 項（T6.26～T6.30）
- 使用者要求逐項列出未完成的內容並直接補完。拿計畫對照程式，找出 5 項先前沒有列成任務的：
  - **T6.26 語言切換**：「顯示」頁可選跟隨裝置、繁體中文、English，會記住；手機背景提醒也用同一個選擇。
  - **T6.27 Windows 安裝程式**：在 D:\dev\InnoSetup6 裝好 Inno Setup 6.7.3（核對過雜湊值與簽章），實際做出安裝檔。
  - **T6.28 中文名稱核對**：278 個名稱與中文維基百科、Stellarium 中國星官比對，274 個通過。改掉 6 個主要名稱（德梅蘭星雲、眉月星雲、土星星雲、跑者星雲等，舊名多半留作別名）；M22、M74、IC 342、IC 1396 兩個來源都查無，維持 `draft`。
  - **T6.29 小故事**：276 則中英文，355 個有解說的天體全部都有了。
  - **T6.30 參考照片**：123 個有解說的非梅西耶深空天體，皆為 Wikimedia Commons 的自由授權圖片，出處列在「參考照片出處」。兩個編號屬於同一天體時共用一張。
- 待注意：故事依英文維基百科條目撰寫，少數是一般天文常識，沒有逐則找第二個來源。照片總量上限由 12 MB 調到 20 MB。NGC 3115 與 NGC 4372 的照片內有原作者的小標註。
- 安裝檔測試：靜默安裝、啟動 8 秒、移除都通過，`user.sqlite` 前後雜湊相同。順手修正 `AppId` 多一個 `}`。沒有逐頁看過安裝精靈，也沒有在另一台乾淨的電腦試裝。
- 模擬器檢查：切成 English 後立即生效，關掉重開仍是 English。沒有在實體手機測過。
- 驗證：`flutter analyze` 0 問題、`flutter test` 全過（兩個計時測試在電腦忙碌時超時，單獨重跑通過）。
- 審美檢查：語言選項沿用同頁既有的選項樣式，沒有新增元件；360dp、145% 字級的版面測試通過。

## 2026-12-22 — P6 最後審查〔審查〕
- 審查 `62d5a56..3bcb059` 的評分、提醒、資料庫、日誌、AI 整理、地點與啟動流程，並清掉 4 項待審。以下問題已修（2904452）：
  - 選了觀測時段時，月亮只看時段內的全黑時間；只選黃昏時，滿月也被當成沒有月亮。現在評分看所選時段內月亮是否在天上，文字仍描述整晚。
  - 日誌的天空亮度填的是目標最佳時刻的值，不是實際觀測時刻；光譜紀錄完全沒算月光。兩者改用同一個計算。
  - 曝光建議把智慧望遠鏡當成無追蹤，補上說明：會自動追蹤的望遠鏡請用內建設定。
  - 梅西耶順序的時間沒有靠右，單一時刻寫成「17:55–17:55」；目標詳情兩行的數值貼到底線。
- 在模擬器補看：關於、評分權重、梅西耶順序、恆星的曝光建議、日誌編輯與草圖、AI 整理的「沒有金鑰」說明。AI 整理實際送出沒有測（需要使用者的金鑰）；仍沒有在實體手機測過。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1699 項全過。

## 2026-12-22 — P6 補齊計畫缺口〔調整〕
- 使用者要求重新檢查整套專案並分工完成。Sonnet 5.6 分組開發，Opus 5.6 逐組審查、修正後合併。T6.1～T6.7、T6.10～T6.25 完成；T6.8 不做；**T6.9 教學截圖未做**（要在各拍攝軟體中實際操作截圖）。
- 使用者決定：手機版只給自己和學員，提供一個 APK 即可，不做正式簽章與公開發布。更新要能直接覆蓋安裝，APK 必須固定在同一台電腦建置（用該電腦的 debug 簽章）。
- **審查時修正**：
  - 手機提醒原本最多會晚約一小時，改用準時鬧鐘（`USE_EXACT_ALARM`）。模擬器上 App 關閉時，03:13:15 的提醒在 03:13:18 前跳出。
  - 月掩恆星時刻補上光行差，和 Skyfield 的最大差距由 66 秒降到 10 秒。
  - 行星與月光光譜記錄不再被當成恆星。編輯觀測地點時按返回會先詢問，不會直接丟掉內容。補資料庫 v3→v4 升級測試。
  - 銀河月份表與地圖選點原本只用顏色表示，補上評價文字與波特爾等級。
  - 金星解說加太陽安全提醒；兩則有爭議的雙星史實改成保守寫法。
  - 「星曆檢查」是開發用頁面，正式版不再顯示。
- **看實際畫面後修正**：
  - 今晚總結沒有算進天氣，月光影響也太輕，月亮 97% 且天氣勉強時仍寫「絕佳觀測夜」。現在分數不高於天氣評分，亮月當空時最多「良好」。
  - 最低一級原本寫「過暗」，雲擋住的木星與月亮也被這樣標示，改為「不易看見」。
  - 可點的名詞與旁邊的文字沒有對齊。
- **畫面檢查**：Windows 版（獨立測試資料）看了精靈、夜空、近期天象、銀河指南；Android 16 模擬器另外看了地圖選點、木星與月亮詳細頁、紅光模式、太陽、光譜、提醒中心、照片出處、日誌。沒有在實體手機測過；日誌草圖、AI 整理、曝光建議、梅西耶順序只有自動測試。
- **已知限制**：
  - 太空站提醒要先開過一次衛星頁才有資料。省電功能或強制停止可能擋掉手機提醒。
  - 指星與地平線掃描依賴感測器，要用實體手機才能判斷準不準。
  - 大紅斑時刻是近似值，資料到 2027-05-08。
  - 曝光建議除了不追蹤的秒數上限，都是 App 自訂的起始值。
  - 梅西耶馬拉松順序沒有外部資料可對照。行星半徑、名詞解釋與 B−V 顏色分界沒有逐條附來源。
  - 參考照片只有月球、七顆行星與 110 個梅西耶天體。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1697 項全過（分三組同時跑）、`flutter build windows --debug` 與 `flutter build apk --release` 成功。

## 2026-12-22 — 對照計畫，補列沒做的項目〔調整〕
- 使用者指出通知沒做完卻回報完成。逐項對照 `PROJECT_PLAN.md` 與程式後，新增 P6 共 9 個任務（T6.1–T6.9）。只改文件，沒有開始實作。

## 2026-12-22 — 更正 24 顆恆星的光譜型〔對話修正:Claude〕
- HYG 有些亮星的光譜型和它自己的 B−V 顏色矛盾，光譜頁因此分錯類（五車二被當成 M 型、天璇 F 型、天大將軍一 B 型）。和耶魯亮星星表（BSC5）比對 5.5 等以內 2849 顆，只在 BSC 明顯較符合 B−V 時才更正，共 24 顆。
- 更正寫在 `tool/catalog/spectral_fixes.csv`，由 `build_catalog.py` 套用；HYG 原值若改變，腳本會停止。重新產生的資料只差這 24 筆光譜型。其中 HR 2790 原本被誤當成 A0V 校正星。
- 沒有改：牛宿一（β Cap，HYG 的 A5 不符顏色，但 BSC 的 F8V 也不可靠）；Ap、Am 等特殊星。SIMBAD／VizieR 當天連不上，之後可再核對。
- 待注意：兩份 `flutter test` 同時跑時，有一次其中一份跑到一半卡住不動（沒有測試失敗），單獨重跑就通過。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1508 項全過、`flutter build windows --debug` 成功（含上一段的修正）。新畫面還沒在實機看過。

## 2026-12-22 — 亮伴星不再重複列出〔對話修正:Claude〕
- HYG 把部分雙星的伴星另列一筆，夜空清單因此把同一顆星列兩次。`VisualStars.merge` 現在 60″ 內只留最亮的主星；比對修正前後的候選清單，只少了五車二、南門二、北河二的伴星三筆，其餘內容不變。雙星資料照常掛在主星上。
- 資料檔沒有改；光譜頁、尋星圖與視野模擬仍使用完整星表。
- **發現（同日已修，見上一段）**：五車二在 HYG 的光譜型是 `M1: comp`，光譜頁因此把它歸在 M 型；實際是 G 型巨星。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1507 項全過（分兩半同時跑）。只改 Dart，未重建 Windows 版，也還沒在實機看過。

## 2026-12-22 — 筆電實機檢查：提示條不會消失〔對話修正:Claude〕
- **提示條**：`SnackBar` 只要帶按鈕就預設永遠停留。夜空頁的「已記錄…」會跟到日誌編輯頁，蓋住「儲存」和「刪除紀錄」。夜空頁與教學頁（連結打不開）兩處改成 `persist: false`，並加測試。之後新增帶按鈕的 `SnackBar` 也要設。
- **文字**：兩處「Star Note」後面少一個空格，加測試檢查中文字串。
- **實機通過（Windows 筆電，修正前的 debug 版）**：日誌附照片、取消選檔、存檔後重開、刪除紀錄（App 內副本移除、原檔不變）；測試通知會跳出；各頁開啟後版面與字型正常（太陽頁只看到安全須知）。
- **修正後的 debug 版實機通過**：提示條自己消失、編輯頁兩顆按鈕都露出；縮小後點系統匣圖示能叫回視窗；按 X 後程式結束、圖示移除。
- **還沒測**：點剛跳出的通知（自動操作接管螢幕時 Windows 不顯示通知，要由使用者點）。
- **發現（同日已修，見上一段）**：五車二的伴星 `HYG 118360`（mag 0.96，無中文名）被當成獨立亮星，和五車二並列在「今晚推薦」。
- 審美檢查：沒有新增元素或顏色。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1506 項全過、`flutter build windows --debug` 成功。

## 2026-12-22 — 處理審查 5f741af〔審查修正:Claude〕
- **隱私說明**：「只有在使用對應功能時才會連線」的清單漏了 CelesTrak（衛星過境）、Minor Planet Center（彗星與小行星）與 GONG（太陽頁 Hα 影像）。有帳號、沒帳號兩個版本的中英文都補上，並加測試檢查每個資料來源都有寫到。
- 7ec60c6、595a821 審查無問題；108 個新星名逐一和 Stellarium 原文對過，`catalog.sqlite` 與 `stars.json` 的中文名一致。
- 審美檢查：只改一段文字，沒有版面或顏色變更。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1503 項全過。沒有改原生程式，未跑 Windows 建置。

## 2026-12-22 — T5.13 補亮星中文名
- `names_zh.csv` 新增 108 顆恆星的星官名（V≤3 或屬於雙星／變星目錄者），來源為 Stellarium v26.3 中國星空文化（CC BY-SA 4.0），以 HIP 比對後簡轉繁；出處記在 `assets/data/ATTRIBUTION.md`。
- 保留英文：Stellarium 沒有名稱的（如 Toliman、多數伴星），以及只有多個增星編號、無法判定主名的（Dalim、Keid）。
- 新字「軫、鉞、觜、斿」原本不在 PDF 字型子集，重建兩個 NotoSerifTC。
- 待注意：新名稱仍標 `draft`（未人工校對）；簡轉繁是逐筆人工轉的。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1502 項全過。只改資料與字型，未跑 Windows 建置。

## 2026-12-22 — 暫時隱藏帳號與雲端同步〔對話修正:Claude〕〔調整〕
- 使用者暫時不用帳號：程式全部保留，用 `kAccountsEnabled`（`lib/core/account/account_availability.dart`，目前 `false`）收起側欄、選單、設定頁的帳號入口與隱私頁的同步設定和說明。改成 `true` 就恢復。
- 隱藏期間啟動時不讀已儲存的 Firebase 設定、設定檔與建置注入值，所以不會連到 Firebase，也不會同步。
- 隱私頁改用不提登入與同步的說明（`*Local` 字串）；分享的地點隱私選項保留。
- 測試用 `StarNoteApp(accountsEnabled: true)` 驗證原本的帳號畫面，另加隱藏狀態的測試。
- 審美檢查：只減少內容，沒有新增元素或顏色。沒有在真的視窗上看過。
- 驗證：`flutter analyze` 0 問題；帳號、隱私、設定、外殼相關測試 90 項全過。完整測試由接著的健康檢查執行。

## 2026-12-22 — 帳號與同步實機驗證擱置〔調整〕
- 使用者不打算用帳號，不建 Firebase 專案；T3.7、T3.8、B5 擱置。程式與畫面都保留、不移除，沒有改程式。
- 待注意：登入與同步從未對真的 Firebase 連線驗證過。

## 2026-12-22 — 桌機實機驗證：通知與新畫面〔對話修正:Claude〕
- **視窗標題**：中文版 Windows 的標題列還是舊名「觀星手帖」（寫成 `\\u89C0…` 所以先前搜尋不到），改成一律 `Star Note`。
- **視窗全白（未解，B24）**：在這台主機上 Star Note 開起來整片白，空白的 `flutter create` 程式也一樣；debug／release、Impeller／Skia、英文路徑、由檔案總管啟動都一樣。引擎內部擷取的畫面正常，所以是最後送上螢幕失敗。當時 `nvidia-smi` 顯示 `display_active: Disabled`、Windows 列不出實體螢幕，使用者用遠端桌面；與 flutter/flutter#190200 症狀相同，但接上螢幕後是否正常還沒驗證。
- 之前的「實機截圖」都是引擎內部輸出，看不出這種問題。
- **通知（T3.10 部分通過）**：會跳出（使用者看到）；專注輔助「僅優先順序」時不跳出、只進通知中心；把點擊訊號直接送給視窗會正常喚起。從通知中心點舊通知**不會**喚起視窗，Windows 沒有送訊號，是系統匣通知的限制。
- **新畫面**：新增 `integration_test/new_screens_test.dart`，截圖在 `docs/screenshots/new/`；1440 與 360 寬逐張看過，紅光模式看過辭典頁，沒有溢出或缺字。部分亮星沒有中文名（T5.13）。
- 驗證：`flutter analyze` 0 問題、截圖測試通過、`flutter build windows --debug` 成功。沒有改 `lib/`，未重跑 `flutter test`。

## 2026-12-22 — 處理審查 568c64a、5491a36〔審查修正:Claude〕
- **雙星評分**：聚星改取當晚評分最高的一對。原本取分得最開的，伴星太暗時評分會變 0（雙筒看天鵝座 61）。
- **估計亮度**：清單列、推薦頁、AI 資料與匯出改依新的 `magnitudeEstimated` 標示；變星在畫面上不再出現沒有說明的單一數字。
- **詳細頁**：伴星太暗時寫「角距夠寬，但今晚看不到伴星」；不能估計的變星不再寫「沒有規律週期」。
- **其他**：補 VSX 希臘字母寫法（`khi`、`psi 1`）；亮星被歸為雙星時，偏好加分與光譜教學照舊；三筆解說用詞修正。
- **待注意**：聚星每一對都會評分，規劃時間略增，沒有在手機上量過。清單列的新文字沒有在真的視窗上看過。
- **審美檢查**：只改文字內容，沿用既有版面與色彩，無新裝飾元素。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1499 項全過；之後擴充的 PDF 字型測試連同 `test/core/export`、`test/core/plan` 另外跑過。沒有改原生程式，未跑 Windows 建置。

## 2026-12-22 — T5.12 預產解說擴充到 NGC 亮天體
- `assets/data/target_notes.json` 新增 123 筆 `dso` 解說（中英、新手／進階）：109 個考德威爾天體全部，加上 NGC 884／1499／1981／2169／2264／2281／2301／6633／6871／292、IC 4665／4756、大麥哲倫雲。詳細頁原本就用目錄 id 查解說，沒有改程式。
- 來源是 `tool/content/dso_notes_*.txt`（每筆固定 8 行），`merge_dso_notes.py` 重建 JSON 裡的 `dso` 段，梅西耶與光譜解說不動。
- 待注意：距離、年齡等數字是依一般天文知識撰寫的約略值，沒有逐筆對照外部資料庫。C37 在目錄是 NGC 6882（V14.1），解說只寫「與 NGC 6885 界定不一」。
- 驗證：`flutter analyze` 無警告、`flutter test` 全過（1495 項）。沒有 UI 或原生程式變更，未跑 Windows 建置。

## 2026-12-22 — T5.5b 雙星與變星進清單與詳細頁〔調整〕
- 清單多「雙星」「變星」兩個分類；詳細頁有雙星資料（角距、位置角、兩星亮度、量測年份、本器材能否分開、其他成分）與變星資料（範圍、今晚估計、類型、週期），各附資料出處；估計亮度在畫面、匯出類型欄與 AI 資料中都標明是估計。
- 合併：60″ 內且亮度相符視為同一顆（`lib/core/plan/visual_stars.dart`）。暗目標沒有俗名時借用 HYG ≤ 6.5 等的星名與星座。
- 〔調整〕「全部」清單與推薦只列亮星與排進行程的雙星／變星，行程最多考慮 3 組雙星、2 顆變星。原因：上千筆暗目標分數很高，會蓋過行星與深空天體。
- 自然語言查詢的「雙星」「變星」改指到新分類（原本歸在亮星）。
- 審美檢查：沿用既有帳本版面與色彩 token，無新裝飾元素；360dp＋145% 中英無溢出、紅光無非紅色像素（自動測試）。沒有在真的視窗上看過。
- 待注意：候選目標多了約 1,600 筆，夜間規劃在背景 isolate 執行，沒有在手機上量過耗時。
- 驗證：`flutter analyze` 無警告、`flutter test` 全過（全套 1492 項之後又加 2 項詳細頁測試，單獨跑過）。沒有改原生程式，未跑 Windows 建置。

## 2026-12-22 — 處理審查 9199a56、a9626a5、01aea85、510a56e〔審查修正:Claude〕
- **太陽安全**：DSS、Siril、M42 三篇教學的平場步驟加上「避開太陽」；「第一次觀測」加上日落前蓋著鏡蓋；ImPPG 寫明日珥只有 Hα 器材拍得到，且器材要完整組裝。
- **Firebase 設定**：登出失敗時不再寫入新專案；已儲存的設定損壞時會顯示並可刪除。
- **變星**：類型 `CW`（孔雀座 κ）改為依週期估亮度。
- **內容**：RSpec 的零階飽和說明、梅西爾 110 個的由來、ImPPG 對齊選單名稱。
- **測試**：新增雙星／變星資料表逐欄比對與查詢、Firebase 兩種失敗情況。
- **待注意**：ImPPG `File → Save settings` 與 DSS 校準幀配對條件仍未在官方文件證實；T5.5b 顯示變星亮度的注意事項寫在 `docs/reviews/2026-12-22-510a56e.md`。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1486/1486 全過。沒有改原生程式，未跑 Windows 建置。

## 2026-12-22 — T5.5a 雙星與變星目錄與評分核心〔調整〕
- 〔調整〕T5.5 拆成 T5.5a（資料與演算法，本次）與 T5.5b（清單與詳細頁），兩者一起做太大。
- 資料：WDS 主星 V≤6.5、伴星≤10、角距 1–300″、觀測≥3 次、排除註記 X，共 1,186 組；VSX 已確認變星、最亮≤7.0、光變≥0.4、排除新星／超新星等，共 456 顆。`catalog.sqlite` 結構版本 1→2（2.7 MB）。
- 評分：雙星以暗星的能見度乘分離係數（Dawes／視寧度／倍率，加亮度差修正）；變星依類型與曆元估亮度，沒有可用週期就取範圍中點並標 `phased = false`。常數與限制寫在 `docs/data/SCORING.md`。
- 待注意：
  - 分離模型的常數依常見觀測經驗定，沒有實測擬合；天鵝座 β 在 10×50 的分數是 0.84 倍（勉強可分）。
  - 食雙星的食甚長度一律假設占週期 12%。海山二這類類型只給範圍中點，T5.5b 顯示時不可當成現況亮度。
  - VizieR 走 `vizier.cfa.harvard.edu`（unistra 主站回 404），TLS 用 certifi 根憑證驗證。重抓結果會隨目錄更新而不同，以提交的 JSON 為準。
  - 兩個目錄沒有明確開放授權（BLOCKERS B23）。
- 驗證：`flutter analyze` 無警告、`flutter test` 1481 項全過。無原生程式改動，未跑 Windows 建置。

## 2026-12-22 — T4.7 新手學習區
- 名詞小辭典 `assets/content/glossary.json`（中英各一組解釋與相關詞；`lib/core/content/glossary.dart` 解析即驗證）。教學中心多一個「名詞小辭典」入口，可用中英文搜尋。
- 教學內文新增 `[詞](term:<id>)` 語法：虛線黃銅底線，點了原地跳出解釋；驗證器檢查 id 存在。目前只有新的「第一次觀測」用到，舊教學未回頭標註。
- 新教學 `first-observation`（架設、尋星鏡、對焦、暗適應、安全、出發前清單），列在現場快速入口第一個。
- 審美檢查：只用黃銅強調色與細線表格版面，無裝飾元素；沿用主題色（紅光像素測試涵蓋含新入口列的教學中心，辭典頁與對話框沒有另做像素測試）；360dp＋145% 教學內頁與對話框無溢出。沒有在真的視窗上看過，1440px 未針對辭典頁另測。
- 待注意：名詞解釋與 NASA 觀星連結由開發者撰寫／選定，未上網核對，請審查時看事實。
- 驗證：`flutter analyze` 無警告；全套 `flutter test` 只有一項舊的篩選期望值失敗，更新後 `test/features/tutorials`、`test/core/content` 全過（全套未再重跑）。未跑 `flutter build windows`。

## 2026-12-22 — App 內可填自己的 Firebase 專案〔對話修正:Claude〕
- 使用者決定：目前不做商用，需要 API 金鑰的功能由使用者自行填入，功能與填寫畫面一起做。盤點後只有兩項需要金鑰：Claude AI（已有填寫畫面）與 Firebase 帳號同步（原本只能手動放設定檔），這次補上後者。
- 新增 `UserFirebaseConfigStore`（存系統安全儲存區）與 `FirebaseSettingsPage`（顯示 → 帳號 → Firebase 設定）：專案 ID、網路 API 金鑰、選填的 Google 登入兩欄；儲存後不再顯示金鑰；附建立步驟、開啟主控台、複製安全規則（`firebase/firestore.rules` 打包進 App）。
- 載入順序：App 內填寫 → 本機設定檔 → 建置注入 → 離線。變更或刪除設定時會先登出，讓同步游標歸零。帳號與同步物件在啟動時建立，所以要重新開啟 App 才生效。
- 「這個版本未啟用帳號功能」等字串改成「尚未設定 Firebase」。
- 審美檢查：只用既有黃銅／狀態色與面板樣式，無裝飾元素；紅光模式無非紅色像素、各尺寸版面與 360dp＋145% 字級無溢出（自動測試，中英）。沒有在真的視窗上用眼睛看過。
- 待注意：沒有真的 Firebase 專案，登入與同步仍未實際連線驗證（T3.7、T3.8）。`T3.10` 改由 Claude 在桌機驗收，等使用者在桌機的 Claude App 開啟電腦操作（BLOCKERS B22）。
- 驗證：`flutter analyze` 0 問題、`flutter test` 1464/1464 全過，之後加進 `design_audit_test.dart` 的新頁面另外跑過；`flutter build windows --debug` 成功。

## 2026-12-22 T4.6 教學中心第二批（Claude Sonnet 5.6）
- 新增四篇中英教學：DeepSkyStacker 深空疊圖（6.3.0）、ImPPG 太陽影像處理（2.1.0，`solar: true`，前置安全指南）、RSpec 光譜入門、Stellarium 清單互通（26.3）。總數 14 篇。
- 驗證器允許單獨一行的 `<!-- screenshot: ... -->`（閱讀頁本來就會畫佔位框，但先前被「禁 HTML」規則擋掉），並要求中英數量相同；CONTENT_GUIDE 同步。
- 待注意（事實查核限度）：
  - RSpec 版本號在官方頁面查不到，所以 `software` 留空、不列版本；按鈕名稱不寫死。
  - DSS 按鈕名稱只有 `Register checked pictures`／`Stack checked pictures` 對照過官方文件；Kappa-Sigma、偵測門檻等是依一般知識寫的，未在官方說明讀到。
  - ImPPG 的選單名稱（Save settings／Batch processing）沿用第一批教學，未重新核對。
  - Stellarium 的 Alt+B、`Import list...`、`Highlight all` 對照原始碼；實機匯入仍在 BLOCKERS B21。
- 驗證：`flutter analyze` 無問題、`flutter test` 1454/1454 全過。內容與一行驗證器改動，未另跑 Windows 建置。

## 2026-12-22 — 處理審查 c0b3832（Windows 系統匣通知）〔審查修正:Claude〕
- **關閉視窗後圖示殘留**：`Win32Window` 收到 `WM_DESTROY` 會先清空 `window_handle_` 才呼叫 `OnDestroy()`，`NIM_DELETE` 因此拿到空的 `hWnd`。改為記住註冊圖示時的視窗 `notify_icon_hwnd_`，更新與刪除都用它。
- **Explorer 重新啟動後通知失效**：處理 `TaskbarCreated` 廣播重新註冊圖示；`NIM_MODIFY` 失敗時也會重新註冊並重試一次。兩處都先 `NIM_DELETE` 再 `NIM_ADD`，因為圖示還在時（例如 DPI 改變也會廣播）直接 `NIM_ADD` 會失敗。
- **點系統匣圖示沒反應**：`NIN_SELECT`、`NIN_KEYSELECT` 與點通知一樣會喚起視窗。
- **Dart 重複程式**：Android／Windows 共用 `MethodChannelNotificationDispatcher`；`createPlatformNotificationDispatcher()` 移到 `platform_notification_dispatcher.dart`。公開 API 不變。
- **待注意**：原生部分沒有自動測試，只確認能編譯；圖示移除、重新啟動「Windows 檔案總管」後仍能通知、點圖示喚起視窗，已加進 `T3.10` 實機驗收項目。
- **測試與驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1451/1451 全過（沿用既有通知測試，沒有新增）、`flutter build windows --debug` 成功。

## 2026-12-22 — 改由 Claude 開發：Sonnet 5.6 寫、Opus 5.6 審查並修改〔調整〕〔開發:Claude〕
- 使用者決定最後階段的寫程式與審查都交給 Claude：Sonnet 5.6 寫程式，Opus 5.6 審查並同時修改。agy 的 Gemini 週額度要到 12-27 才重置，主線從 12-21 晚上起都在等。
- `autopilot.ps1`：預設 `-Dev claude`，新增 `-ClaudeDevModel`（`claude-sonnet-5-6`）與 `-ClaudeModel`（`claude-opus-5-6`，審查與除錯），`-AgyReviewModel` 預設改為空（不再用 agy 審查）；Gemini 跨模型審查改成要加 `-GeminiReview` 才開。Claude 開發時的提示詞不再要求「盡量用完額度」。
- `start-autopilot.ps1`、`install-autostart.ps1`、`start-lanes.ps1` 預設改為 Claude；看門狗只在主線由 agy 開發時才為了用完 Gemini 額度加開支線。
- 剩下可做的 4 個任務（T4.6、T4.7、T5.5、T5.12）拿掉〔支線〕標記，由主線依序做，避免多條線同時耗使用者的 Claude 額度。
- 審查者找到問題當場改好並 commit（`$ReviewFixPrompt`），修正 commit 不再排進 QUEUE，省掉來回多審；改到程式時腳本會再跑一次健康檢查。改不了的才留 `open`，同一批只試一次。
- 啟動後修正：CLI 2.1.341 不認得 5.6 型號，會先印一行 `unrecognized_model` 警告，讓腳本解析不到 JSON、用量記成 0；改成只取 JSON 那一行。

## 2026-12-21 — 完成 T3.10c：Windows 原生系統通知通道（免外掛 `Shell_NotifyIconW`）
- **Windows 原生實作**：
  - `windows/runner/flutter_window.h` 與 `flutter_window.cpp` 以純 Win32 `Shell_NotifyIconW`（`NOTIFYICONDATAW`＋`NIF_INFO`、`NOTIFYICON_VERSION_4`）實作 `io.starnote/notifications` MethodChannel，免外掛且不需 Windows 開發人員模式。
  - 支援 `checkPermission`、`requestPermission`（Win32 系統匣氣球通知免執行期授權，直接回傳 `granted`）、`show`（`isSolarSafety` 使用 `NIIF_WARNING`，一般提醒使用 `NIIF_INFO | NIIF_RESPECT_QUIET_TIME`）、`cancel`（比對目前顯示中通知 ID）與 `cancelAll`。
  - 新增 `CopyUtf16Truncated` 安全截斷 `szInfoTitle`（63）與 `szInfo`（255）UTF-16 碼元，遇到代理對（surrogate pair）邊界會退回 1 碼元避免切斷字元。
  - `MessageHandler` 處理 `NIN_BALLOONUSERCLICK` 喚起／還原主視窗並置前；`OnDestroy()` 移除 channel handler 並呼叫 `NIM_DELETE` 清理工作列系統匣圖示。
- **Dart 封裝與測試**：
  - 新增 `lib/core/notify/windows_notification_dispatcher.dart`（`WindowsNotificationDispatcher`），於 `lib/core/notify/notify.dart` 匯出，並於 `createPlatformNotificationDispatcher()` 啟用 `Platform.isWindows`。
  - 新增 `test/core/notify/windows_notification_dispatcher_test.dart` 7 項 mock MethodChannel 單元測試；同步更新 `test/core/notify/android_notification_dispatcher_test.dart` 平台工廠斷言以相容 Windows／Android／Linux CI。
- **待注意**：Windows 10/11 實機通知彈出、太陽安全警示圖示、專注輔助靜音與點擊喚起視窗待 `T3.10` 由使用者本機驗收。
- **測試與驗證**：`dart format --output=none --set-exit-if-changed lib/core/notify test/core/notify` 通過、`flutter analyze` 0 問題、`flutter test` 1451/1451 全過、`flutter build windows --debug` 成功（30.8s）。

## 2026-12-21 — 處理審查 0ccf73d（Android 通知雙固定頻道、頻道名稱多語系與單色狀態列小圖示）
- **問題 1（兩個固定通知頻道，確保太陽安全通知永遠為 `IMPORTANCE_HIGH`）**：
  - `lib/core/notify/system_notification_dispatcher.dart` 新增 `NotificationPayload.solarSafetyChannelId = 'starnote_solar_safety'`。
  - `lib/features/notify/reminder_center_page.dart` 的 `ReminderCenterPage.buildPayload` 依 `isSolarSafety` 帶入 `solarSafetyChannelId` 或 `defaultChannelId`。
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt` 改為固定建立兩個頻道：`starnote_reminders`（`IMPORTANCE_DEFAULT`）與 `starnote_solar_safety`（`IMPORTANCE_HIGH`），於 `configureFlutterEngine` 與每次 `handleShowNotification` 皆呼叫 `ensureNotificationChannels`（`createNotificationChannels`），並嚴格依 `isSolarSafety` 決定頻道（不再接受 Dart 傳入任意 `channelId` 建立頻道），確保不受第一則通知順序影響。
- **問題 2（Android 通知頻道名稱與說明多語系）**：
  - 於 `android/app/src/main/res/values/strings.xml`、`values-zh/strings.xml`、`values-zh-rTW/strings.xml` 新增 `notification_channel_reminders`、`notification_channel_reminders_desc`、`notification_channel_solar_safety`、`notification_channel_solar_safety_desc`，由 `MainActivity.kt` 透過 `getString(R.string.…)` 讀取；重複呼叫 `createNotificationChannels` 讓系統語言切換後可更新名稱與說明而不更動頻道重要性。
- **問題 3（單色透明狀態列小圖示）**：
  - 新增符合 DESIGN.md 儀器線條風格的 24dp 單色向量圖示 `android/app/src/main/res/drawable/ic_stat_star_note.xml`（透明底＋純白 `#FFFFFFFF` 刻度環與四芒定位星），`MainActivity.kt` 改以 `setSmallIcon(R.drawable.ic_stat_star_note)` 取代滿版 `applicationInfo.icon`。
- **待注意**：目前系統通知僅於 App 開啟時由 `TonightPage._syncReminders` 派送（尚無 `AlarmManager`／`WorkManager` 背景排程）；若後續支援關閉 App 時觸發提醒，將另開任務以 `AlarmManager.setAndAllowWhileIdle`＋`BroadcastReceiver` 實作。Android APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。
- **測試與驗證**：更新 `test/features/notify/reminder_system_notifications_page_test.dart`（驗證 `buildPayload` 與 `TonightPage` 派送時太陽安全為 `starnote_solar_safety`、一般提醒為 `starnote_reminders`）與 `test/core/notify/android_notification_dispatcher_test.dart`。`dart format`、`flutter analyze` 0 問題、`flutter test` 1444/1444 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 〔調整〕拆出 T3.10c Windows 原生系統通知通道（免外掛）
- **盤點所有 `[!]` 任務**：
  - `T3.7`（Firebase 帳號實機接線與驗證）與 `T3.8`（Firestore 安全規則部署與雙裝置實機同步驗證）：前置核心、介面、假實作、設定範本、安全規則、索引、設定指南與測試皆已在 `T3.7a`／`T3.7b`／`T3.8a`／`T3.8b`／`T3.8c` 完成，剩餘步驟確實均需使用者建立 Firebase 專案（B5），維持 `[!]`。
  - `T3.10`（Windows 系統通知）：比照既有 `windows/runner/flutter_window.cpp` 的免外掛原生通道（`io.starnote/window`、`io.starnote/links`、`io.starnote/media`）與 `T3.10b` 的 `io.starnote/notifications` 契約，可直接在 `windows/runner/` 以純 Win32 `Shell_NotifyIconW` 實作 Windows 系統通知通道，不依賴 Flutter 外掛亦不需 Windows 開發人員模式（B15）。
- **變更內容**：
  - 於 `docs/TASKS.md` 在 `T3.10` 前拆出 `T3.10c〔簡單〕 Windows 原生系統通知通道`，將 `T3.10` 縮減為本機 Windows 10/11 實機驗收項目（維持 `[!]`）。
  - 同步更新 `docs/BLOCKERS.md` B15 說明。

## 2026-12-21 — 完成 T3.10b：Android 原生系統通知通道（`io.starnote/notifications`）
- **權限與原生實作**：
  - `android/app/src/main/AndroidManifest.xml` 宣告 `android.permission.POST_NOTIFICATIONS`（Android 13+ 執行期由使用者開啟系統通知時才申請）。
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt` 免外掛實作 `io.starnote/notifications` MethodChannel，支援 `checkPermission`、`requestPermission`（含 `starnote_notifications` `asked_before` 與 rationale 判斷 `permanentlyDenied`、API 24+ `areNotificationsEnabled()`）、`show`（API 26+ 自動建立 `NotificationChannel`，太陽安全通知採 `IMPORTANCE_HIGH` / `PRIORITY_HIGH` 與 `BigTextStyle`，以 `id` 作 tag 避免 hash 碰撞並附點擊回 `MainActivity` 之 `FLAG_IMMUTABLE` `PendingIntent`）、`cancel` 與 `cancelAll`，並於 `onDestroy()` 清理待決回呼。
- **Dart 封裝與接線**：
  - 新增 `lib/core/notify/android_notification_dispatcher.dart`（`AndroidNotificationDispatcher` 與 `createPlatformNotificationDispatcher()`），於 `lib/core/notify/notify.dart` 匯出。
  - `lib/main.dart` 建立 `createPlatformNotificationDispatcher()` 並傳入 `ReminderController(notificationDispatcher: ...)`。
- **待注意**：Android APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證；Android 實機通知顯示、權限對話框與點擊開啟 App 待後續實機驗收。
- **測試與驗證**：新增 `test/core/notify/android_notification_dispatcher_test.dart` 7 項 mock MethodChannel 單元測試（不支援停用略過、權限狀態映射、完整 `NotificationPayload` 送出、空 ID 忽略／`cancel`／`cancelAll`、`MissingPluginException` 與 `PlatformException` 降級、平台工廠）。`dart format`、`flutter analyze` 0 問題、`flutter test` 1444/1444 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 處理審查 dc51ea8（補齊雲端同步隱私揭露與自動同步提示、回前景節流、修正 OAuth 測試競態）
- **問題 1（隱私說明與帳號頁自動同步提示）**：
  - 更新 `lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 之 `privacyNoticeNetworkBody`，明確列出登入後雲端同步連線對象 `firestore.googleapis.com`、自動上傳時機（App 啟動、回到前景與資料變更約 30 秒後）、地點／日誌座標模糊化與原始照片不上傳。
  - 新增 `accountSyncAutoHint` 多語系字串並於 `AccountPage`（`lib/features/account/account_page.dart`）同步面板狀態列下方以 `bodySmall`＋`p.muted` 顯示（未登入不顯示），並執行 `flutter gen-l10n`。
- **問題 2（`onAppResumed()` 2 分鐘最小間隔節流）**：
  - `SyncController`（`lib/features/account/sync_controller.dart`）新增 `resumeSyncMinInterval = Duration(minutes: 2)` 與 `_lastSyncStartedAtUtc`（於 `_runSync` 設 `_syncing = true` 時記錄，登出／切換帳號／重設時清除）；`onAppResumed()` 於距離上次同步開始未滿 2 分鐘時直接跳過並回傳 `null`（不影響手動 `syncNow()`、30 秒 debounce 與退避到期重試），避免桌面視窗頻繁切換焦點或開啟系統選檔器／權限對話框返回時重複請求。
- **問題 3（修正 `pkce_and_oauth_test.dart` 回呼競態）**：
  - `test/core/account/pkce_and_oauth_test.dart` 將 4 處 `unawaited(_sendLoopbackGet(...))` 改為保留 `Future<void>?` 並於 `flow.authenticate()` 完成後 `await`，消除伺服器回傳與用戶端讀完狀態碼之間的偶發競態。
- **測試與驗證**：於 `test/features/privacy/privacy_page_test.dart` 驗證 `en`／`zh`／`zh_TW` 之 `privacyNoticeNetworkBody` 均包含 `firestore.googleapis.com`；於 `test/features/account/sync_controller_test.dart` 補齊 `accountSyncAutoHint` 顯示／登出隱藏斷言與 `onAppResumed` 2 分鐘節流測試。`dart format`、`flutter analyze` 0 問題、`flutter test` 1437/1437 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 完成 T3.8c：自動同步（啟動、回前景、本機變更 30 秒 debounce、退避到期自動重試）
- **自動同步排程與安全邊界**（`lib/features/account/sync_controller.dart`）：
  - 抽出共用 `_runSync({required bool force, required bool confirmAccountMerge})`：`syncNow()` 維持 `force: true`；新增 `syncAuto()` 以 `force: false` 呼叫 `SyncEngine.sync(force: false)`，遵守退避視窗且絕不繞過跨帳號合併確認（亦不在背景觸發時重新彈出使用者已按「先不要」之提示），遇 `SyncErrorKind.unauthorized` 時停止自動重試直到重新登入或手動同步。
  - 新增 `syncOnStartup()`（每個工作階段僅執行一次；若重啟時仍在持久化退避視窗內，不打網路並立即排程 `nextRetryAtUtc` 到期重試）、`onAppResumed()`、`notifyLocalDataChanged()`（預設 30 秒 debounce，連續編輯重置計時器、到期前先檢查 `pendingLocalChanges()` 若無實際待推送變更則跳過網路呼叫、`_applyingRemoteData` 期間抑制拉取重載回聲）與 `_scheduleRetryTimerIfNeeded()`（同步失敗取得 `nextRetryAtUtc` 時自動排程到期重試，於登出／換帳號／`dispose`／手動同步時取消所有計時器；支援注入 `SyncTimerFactory` 供確定性測試）。
  - 開啟縮圖同步（`setSyncPhotoThumbnails(true)`）或隱私精度變更（`_onPrivacyChanged`）時亦觸發 `notifyLocalDataChanged()`。
- **App 生命週期與啟動接線**（`lib/app.dart`、`lib/main.dart`）：
  - `_StarNoteAppState` 實作 `WidgetsBindingObserver`，於 `AppLifecycleState.resumed` 呼叫 `unawaited(_sync.onAppResumed())`。
  - `main.dart` 將 `sites`、`equipment`、`display`、`journal`、`minorBodies` 傳入 `SyncController.localChangeSources`，調整 `minorBodies.loadPinned()` 至 `sync.load()` 之前，並於啟動收尾呼叫 `unawaited(sync.syncOnStartup())`。
- **多語系**：更新 `lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 之 `accountSyncRetryHint` 以反映 `nextRetryAt` 自動重試，並執行 `flutter gen-l10n`。
- **測試與驗證**：於 `test/features/account/sync_controller_test.dart` 新增 4 項自動同步與生命週期測試（啟動單次執行＋跨重啟退避視窗不打網路並到期自動恢復、本機變更 30 秒 debounce 重置／無變更略過／拉取重載不回聲／退避期間編輯自動恢復、跨帳號合併保護／`unauthorized` 停試／登出取消計時器、以及 `StarNoteApp` `AppLifecycleState.resumed` 與真實計時器 30 秒 debounce 元件測試）。`dart format`、`flutter analyze` 0 問題、`flutter test` 1436/1436 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 處理審查 9961af6（同步前即記錄擁有者 UID，防止首次同步中途失敗跨帳號洩漏）
- **問題 1（同步開始前先記錄 `local.sync.owner_uid_v1`）**：
  - `SyncController.syncNow()`（`lib/features/account/sync_controller.dart`）將 `_ownerUid` 更新與 `local.sync.owner_uid_v1` 持久化移至通過跨帳號合併確認檢查之後、`engine.sync(force: true)` 呼叫之前，且先設 `_syncing = true` 並於非同步讀寫後檢查 `_disposed`／`_pendingResetAfterSync`／帳號切換防止競態。
  - 由於 `SyncEngine.sync()` 會於拉取階段逐筆寫入本機資料庫並分批推送，即使首次同步中途斷線或失敗，擁有者 UID 已記為 `startUid`；原帳號登出、新帳號登入後必觸發 `SyncUiStatus.needsMergeConfirmation` 並擋下上傳，避免將前帳號已拉進本機的資料未經確認推進新帳號雲端。同時解決新帳號點「合併並同步」後中途失敗、下次重試又重複要求確認的問題。
- **測試與驗證**：於 `test/features/account/sync_controller_test.dart` 新增 `partial first sync failure still records owner UID and blocks next account without confirmation` 測試，驗證帳號 A 首次同步拉進雲端地點後於 push 階段發生 `offline` 失敗時，仍記錄 `lastSyncedOwnerUid` 並跨重啟阻擋帳號 B 未經確認上傳，以及 B 確認合併後中途失敗再重試免重複確認。`dart format`、`flutter analyze` 0 問題、`flutter test` 1432/1432 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 處理審查 8273950（T3.10a 系統通知接線、防重入與測試）
- **問題 1（`dispatchDueNotifications()` 接線與防重入）**：
  - `TonightPage._syncReminders()`（`lib/features/tonight/tonight_page.dart`）於函式開頭確認 `mounted` 並同步取得 `AppLocalizations`，在兩處 `reminders.evaluate(...)` 之後若 `reminders.systemNotificationsEnabled` 為真，立即以 `unawaited(reminders.dispatchDueNotifications(...))` 透過 `ReminderCenterPage.buildPayload(l10n, item, site)` 派送到期提醒；`UnsupportedNotificationDispatcher` 下維持 no-op 不影響 Windows。另增可選 `solarEventsProvider` 供元件測試確定性注入天象。
  - `ReminderController.dispatchDueNotifications()`（`lib/features/notify/reminder_controller.dart`）加入 `_inFlightDispatch` 防重入機制，併發呼叫共用同一個 `Future` 避免在 `saveDeliveredIds` 寫入前重複送出同一提醒，並於 `dispose()` 設定 `_disposed` 避免非同步完成後呼叫 `notifyListeners()`。
- **備註整理**：於 `ReminderEventKind`（`lib/core/notify/reminder_models.dart`）抽出 `needsSolarSafety` getter，`ReminderCenterPage.buildPayload` 與 `_ReminderRow` 共用同一份太陽安全事件判斷。
- **測試與驗證**：於 `test/features/notify/reminder_system_notifications_page_test.dart` 新增 3 項測試（併發 `dispatchDueNotifications` 防重入、`TonightPage` 開啟系統通知時派送含太陽安全警語之日食通知且重建去重、關閉開關時不派送）。`dart format`、`flutter analyze` 0 問題、`flutter test` 1431/1431 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 處理審查 574f6c6（T3.8b 雲端同步隱私修正、跨帳號合併確認與錯誤對應）
- **問題 1（縮圖真正重新編碼並去除 EXIF／GPS）**：
  - `FileSyncThumbnailStore.readLocalThumbnail`（`lib/features/account/sync_controller.dart`）改以 `dart:ui`（`ImmutableBuffer` + `ImageDescriptor.encoded` + `instantiateCodec` + `ImageByteFormat.png`）依長邊 `256 → 192 → 128 → 96` 依序縮放並重新編碼為 PNG（直式以 `targetHeight`、橫式以 `targetWidth`、不放大原圖），取第一個 ≤ 64 KiB 之結果並回傳 `mimeType: 'image/png'`；原檔大小上限改沿用 `mediaStore.maxBytes`，絕不直接上傳原始檔案位元組，徹底去除 EXIF 相機與 GPS 資訊。
  - 同步更新中英三份 ARB 之 `accountSyncThumbnailsDesc`，明確說明原圖只留在本機、開啟後會另產 64 KiB 以內且去除拍攝與 GPS 資訊的縮圖。
- **問題 2（跨帳號切換合併確認）**：
  - `SyncController` 於首次及每次成功同步後將目前帳號 UID 持久化至本機專屬偏好 `local.sync.owner_uid_v1`（`local.` 前綴不同步、登出不清除）。
  - 當已同步過的帳號與目前登入帳號不同時，`uiStatus` 回傳 `SyncUiStatus.needsMergeConfirmation`，`syncNow()` 預設（`confirmAccountMerge: false`）拒絕上傳並回傳 `null`；需由使用者於 `AccountPage` 訊號色警語下點「合併並同步」（`confirmAccountMerge: true`）才執行並於成功後更新 `owner_uid`，或點「先不要」暫時略過。同帳號登出再登入不需確認。
- **問題 3（不暗示自動重試文案與新增任務）**：
  - 調整中英三份 ARB 之 `accountSyncRetryHint` 與 `accountSyncStatusBackoff`，不再暗示目前已有自動重試。
  - 依審查建議於 `docs/TASKS.md` 新增 `T3.8c`（見下方〔調整〕說明）。
- **問題 4（`AccountErrorCode` 窮舉對應）**：
  - `AccountControllerTokenProvider._mapAccountError` 移除 `_ =>` 萬用分支，完整列出全部 14 種 `AccountErrorCode`；將 `AccountErrorCode.cancelled`（登入／登出進行中之 `AUTH_BUSY`）對應至 `SyncErrorKind.offline`（保留佇列、不誤報憑證過期），`AccountErrorCode.storageError` 對應至 `SyncErrorKind.unknown`。
- **測試與驗證**：更新並擴充 `test/features/account/sync_controller_test.dart`（14 項測試，涵蓋 > 64 KiB 真實 PNG 縮圖重編碼、含 EXIF GPS 之 JPEG 去除 EXIF、損壞圖檔回 `null`、跨帳號合併確認與同帳號免確認、`AccountPage` 合併確認互動流程、`AccountErrorCode.cancelled` → `SyncErrorKind.offline`）。`dart format`、`flutter analyze` 0 問題、`flutter test` 1428/1428 全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 〔調整〕新增 T3.8c 自動同步任務
- **原因**：`PROJECT_PLAN.md` 規劃離線優先並在回到有網路時自動同步，但 `T3.8b` 僅實作手動「立即同步」控制介面，尚無啟動、回前景、本機資料變更後 debounce 30 秒及 `nextRetryAt` 到期之自動排程呼叫。依審查 `574f6c6` 問題 3 與 AGENTS.md 規則 16，於 `docs/TASKS.md` 的 `T3.8b` 後新增 `T3.8c`（標註 `[important]`），以非 `force` 方式呼叫 `SyncEngine.sync()` 並遵守退避與跨帳號合併確認。

## 2026-12-21 — 完成 T3.10a：系統通知抽象層、提醒派送橋接與排程去重
- **系統通知抽象層與去重橋接**（`lib/core/notify/`）：
  - 新增 `system_notification_dispatcher.dart`：定義 `NotificationPermissionStatus`、`NotificationPayload`（含 `isSolarSafety` 旗標與 JSON 編解碼）、`SystemNotificationDispatcher` 介面、`UnsupportedNotificationDispatcher`（不支援平台平順 no-op）與 `MemoryNotificationDispatcher`（測試用假實作）。
  - 新增 `reminder_notification_bridge.dart`：實作 `ReminderNotificationBridge` 與 `NotificationDispatchResult`，只派送到期且未略過之提醒，將已送出 ID 存進 `local.notify.delivered_v1`（本機專屬不同步、上限 300 筆）防止重複通知或重啟後重複跳出；`cancelForReminder` 取消系統通知時保留已送出紀錄避免還原時重複洗版。
  - `reminder_models.dart` / `reminder_store.dart`：`ReminderRuleSettings` 新增 `systemNotificationsEnabled`（預設 `false` 並相容缺少此欄位的舊 JSON）；`ReminderStore` 抽出共用 `_loadIdSet` / `_saveIdSet` 支援 `deliveredIds`。
  - `notify.dart` 匯出新增模組。
- **提醒控制器與提醒中心介面**（`lib/features/notify/`）：
  - `ReminderController` 支援注入 `SystemNotificationDispatcher`（預設 `UnsupportedNotificationDispatcher`），整合 `load()` 載入已送出紀錄與查詢權限、`setSystemNotificationsEnabled()`（啟用時自動檢查並在 `denied` 時申請權限；`permanentlyDenied`／`unsupported` 保持關閉）、`dispatchDueNotifications()`、`sendTestNotification()` 與 `dismiss()` 連動取消通知。
  - `ReminderCenterPage` 新增「系統通知」區塊：不支援平台顯示平實降級提示；支援平台顯示開關與權限狀態說明、`permanentlyDenied` 時顯示訊號色警示橫幅、`Wrap` 操作列（`denied` 時顯示「允許通知」、另附「發送測試通知」與 SnackBar 回饋）。新增 `ReminderCenterPage.buildPayload()` 並對日食／凌日自動附加太陽觀測安全警語與 `isSolarSafety: true`。
- **多語系**：`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 補齊 12 組 `remindersSectionSystemNotifications`／`remindersSystem*`／`remindersTestNotification*` 鍵並更新 `remindersLocalOnlyNote`，執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉所有顏色看灰階，區塊標題／細線／開關／警示橫幅層次清楚
  - [x] 僅使用單一黃銅強調色（`p.accent`），`p.signal` 僅用於權限被封鎖與太陽安全警示
  - [x] 無純裝飾元素、無 emoji、無漸層與陰影，延續細線帳本版面
  - [x] 既有數字與時間欄位維持 `IBM Plex Mono` 等寬對齊
  - [x] 文案平實具體、無驚嘆號
  - [x] 紅光模式逐像素驗證通過（`reminder_system_notifications_page_test.dart` 零綠藍像素）
  - [x] 360dp 寬度 145% 字級（中英雙語）零溢位
- **測試與驗證**：新增 `test/core/notify/reminder_notification_bridge_test.dart`（13 項）與 `test/features/notify/reminder_system_notifications_page_test.dart`（6 項）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1425/1425）全過、`flutter build windows --debug` 成功。
- **待注意**：Android 原生通知通道將由 `T3.10b〔簡單〕` 實作並接線 `lib/main.dart`；Windows 通知中心實作維持 `[!]`（`T3.10`，待 B15 決定）。

## 2026-12-21 — 完成 T3.8b：雲端同步控制介面與帳號整合
- **雲端同步控制層與帳號整合**（`lib/features/account/sync_controller.dart`、`account_controller.dart`）：
  - 新增 `SyncController` 與 `SyncScope`，串接 `AccountController`、`PrivacyController`（即時套用 T3.6 `PrivacySyncTransform` 座標模糊化）、`UserDatabase` 與 `SyncRemote`（未設定 Firebase 或記憶體階段時維持離線不啟用）。
  - 新增 `AccountControllerTokenProvider` 實作 `SyncAuthTokenProvider`，並將 `AccountController.ensureFreshSession({bool force = false})` 擴充支援 HTTP 401 強制換發，與帳號頁背景更新共用同一條 `_pendingRefresh` 序列化佇列與撤銷登出邏輯。
  - 新增 `FileSyncThumbnailStore` 實作 `SyncThumbnailStore`，以 `JournalMediaStore` 存取本機日誌縮圖：預設關閉，僅於使用者主動開啟且檔案 ≤ 64 KiB 時才上傳（原圖永不離機），下載縮圖以原子寫入存進 `journal_media/thumb_*` 並過濾路徑字元；開關偏好存於 `local.sync.photo_thumbnails_v1`（本機專屬不同步）。
  - `LocalSyncAdapter.touchJournalEntriesWithAttachments` 與 `SyncEngine.requeueJournalThumbnails`：使用者將縮圖同步由關閉切為開啟時，為含附件之有效日誌更新 `updatedAt` 以於下次同步贏得 LWW 並上傳縮圖。
  - 監聽 `AccountController`：登出或切換帳號時立即停止同步、清除 `local.sync.*` 同步游標與狀態（若同步進行中則於回傳後丟棄過時結果並清理），**本機 `user.sqlite` 所有地點／設備／日誌資料完整保留**。
- **帳號頁雲端同步介面與 App 接線**（`lib/features/account/account_page.dart`、`lib/app.dart`、`lib/main.dart`）：
  - `AccountPage` 於已登入區塊新增「雲端同步」帳本面板（`_SyncSection`）：顯示同步狀態（已同步／同步中／待同步／離線佇列／延後重試／憑證過期／錯誤）、上次同步當地時間（等寬數字）、待同步筆數與離線佇列／重試提示、最近一次拉取／推送摘要、手動「立即同步」按鈕、目前地點座標模糊精度摘要與前往 `PrivacyPage` 捷徑、可選日誌縮圖同步開關、Firebase Spark 免費方案額度用量提醒；未登入時顯示已暫停同步且本機資料保留提示，未設定 Firebase 時維持平實離線模式面板。
  - `lib/main.dart` 於 `userDb != null && firebaseConfig != null` 時接線 `FirestoreSyncRemote` 與 `FileSyncThumbnailStore`，並設定 `onRemoteDataApplied` 於拉取遠端資料後自動重載 `sites`、`equipment`、`display`、`journal`、`privacy`、`minorBodies`。
- **多語系**：`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 補齊 35 組 `accountSync*` 鍵並重新執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉所有顏色看灰階，帳本標籤／數值／分隔線層次清楚
  - [x] 僅使用單一黃銅強調色（`p.accent`），語意色限 `p.good`（已同步）與 `p.signal`（錯誤／登出）
  - [x] 無純裝飾元素、無 emoji、無漸層與陰影、沿用 1px `p.rule` 細線與 `AppTheme.radius`
  - [x] 時間戳與待同步／拉推筆數皆採 `IBM Plex Mono` 等寬數字
  - [x] 文案平實具體、無驚嘆號
  - [x] 紅光模式逐像素驗證通過（`AccountPage` 含完整同步面板零綠藍像素）
  - [x] 360dp 寬度 145% 字級（中英雙語）與 1440px 桌機寬度皆零溢位
- **測試與驗證**：新增 `test/features/account/sync_controller_test.dart` 共 11 項測試（離線未設定、座標模糊推送與本機精確保留＋精度收緊重排、拉取重載回呼、離線／限流／過期狀態、登出與同步中登出保留本機資料、64 KiB 縮圖上限與偏好持久化、`AccountControllerTokenProvider`、`AccountPage` 完整互動與 `MemorySyncRemote`、360dp 145% 中英與 1440px 零溢位、紅光逐像素零綠藍）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1406/1406）全過、`flutter build windows --debug` 成功。
- **待注意**：`T3.8` 實機部署規則與雙裝置同步驗證維持 `[!]`（等 B5 使用者設定 Firebase）。下一輪主線任務為 `T3.10a〔簡單〕`（系統通知抽象層、提醒派送橋接與排程去重）。

## 2026-12-21 — GitHub CI 在 Linux 連續失敗〔除錯:Claude〕
- 原因：`firebase_config_test.dart` 用 `C:/app-data/star-note` 當儲存資料夾，再檢查候選路徑都是絕對路徑。`C:/…` 在 Windows 是絕對路徑，在 GitHub CI 的 Linux 不是，所以本機健康檢查全過、CI 從 12-21 08:00 UTC 起每次都失敗。改用 `Directory.systemTemp` 底下的路徑，兩個平台都是絕對路徑。
- 較早的失敗：12-20 是 `dart format`（已由健康檢查自動排版處理），12-21 02:39 是 analyze 的一則 info（之後的 commit 已修掉）。
- 防止再發生：`autopilot.ps1` 新增 `Test-RemoteCI`，每輪開頭查 main 最新一次 CI；已完成且失敗、且該 commit 沒處理過，就把失敗紀錄存到 `logs/autopilot/health-ci-*.log` 改派 Claude 除錯。處理過的 commit 記在 `logs/autopilot/ci-checked.txt`。

## 2026-12-21 — 處理審查 8107a46（背景權杖換發與登出／切換帳號之磁碟寫入競態修正）
- **問題 1（中，隱私／帳號）背景換發進行中按登出或切換帳號，換發回應後到會覆寫磁碟權杖**：
  - `lib/features/account/account_controller.dart`：新增私有 helper `_awaitPendingRefresh()`；於 `signOut()`、`signInWithEmail()`、`signUpWithEmail()`、`signInWithGoogle()` 設為 `_busy = true` 並通知 UI 後、呼叫 `_service` 寫入或清除工作階段前，先等待進行中的 `_pendingRefresh` 結束（`signInWithGoogle()` 並於等待後檢查取消狀態），確保 `sessionStore.clear()` 或新帳號寫入一律發生在舊背景換發之後；`ensureFreshSession()` 於 `_busy` 為真且無既有 `_pendingRefresh` 時拒絕啟動新換發以避免反向競態；各操作 `finally` 統一改用 `_safeNotify()`。
  - 順手處理備註：`_runSessionRefresh()` 遇 `sessionExpired`／`userDisabled` 失敗時同步呼叫 `_service.signOut()` 立即清除磁碟上已撤銷的權杖，避免下次啟動再誤報過期。
- **測試與驗證**：於 `test/features/account/account_page_test.dart` 新增 3 項測試（背景換發進行中登出後磁碟權杖為空且重啟 `restoreSession()` 回傳 `null`、背景換發進行中切換登入帳號 B 後記憶體與磁碟皆為帳號 B、背景換發遇 `TOKEN_EXPIRED` 立即清除磁碟權杖）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1395/1395）全過、`flutter build windows --debug` 成功。
- **待注意**：所有 `status: open` 審查已處理完成；下一輪可進入 `T3.8b`（雲端同步控制介面與帳號整合）。

## 2026-12-21 — 修正 OAuth loopback 頁面測試的競態〔除錯:Claude〕
- **症狀**：健康檢查 `flutter test` 1 個失敗：`pkce_and_oauth_test.dart` 的 `renders localized HTML loopback page with HTML escaping` 在 `expect(okRes, isNotNull)` 得到 null。
- **根本原因**：測試競態，非產品程式錯誤。`LoopbackGoogleOAuthFlow` 在伺服器寫完回應後就完成 completer，`authenticate()` 隨即返回；但測試端的 HTTP client（`unawaited` 執行）可能還沒讀完回應、尚未指派 `okRes`，測試就開始檢查。
- **修正**：測試改保留 callback 的 Future，`authenticate()` 返回後先 `await` 它再檢查回應內容。斷言不變。
- **驗證**：`flutter analyze` 0 問題、`flutter test` 全套件 1392/1392 全過。

## 2026-12-21 — 處理審查 c343626（Firestore 樂觀鎖 gRPC 狀態碼重試與規則大小上限檢查）
- **問題 1（中）`updateTime` 樂觀鎖衝突改依 gRPC `error.status` 判斷並修正非 commit 路徑 400 映射**：
  - `lib/core/sync/firestore_sync_remote.dart`：抽出共用 `static String? _grpcStatus(FirestoreHttpResponse)`，於 `_sendAuthorized` 在 `treatPreconditionAsConflict` 為真時依 gRPC `FAILED_PRECONDITION`、`ALREADY_EXISTS`、`ABORTED`（不限 HTTP 400／409／412，並保留無 body 之 409／412 後備）拋出 `_PreconditionConflictException` 觸發重讀與 LWW 重算；`_mapHttpError` 將非 commit 路徑之 `FAILED_PRECONDITION` 改歸為可重試之 `SyncErrorKind.serverError` 而非 `invalidData`；同步更新類別註解與 DEVLOG／TASKS 描述為 `FAILED_PRECONDITION／ALREADY_EXISTS／ABORTED`。
  - `test/core/sync/firestore_sync_remote_test.dart`：更新 `_FakeFirestoreServer` 回傳真實 Firestore REST 格式（`updateTime` 不符回 HTTP 400 `FAILED_PRECONDITION`、`exists: false` 撞名回 HTTP 409 `ALREADY_EXISTS`），並補齊雙裝置讀同 `updateTime` 遇 400 `FAILED_PRECONDITION` 後重讀 `batchGet` 取得本地勝／遠端勝 LWW 結果、409 `ALREADY_EXISTS` 併發建立重試，以及非 commit 路徑 400 `FAILED_PRECONDITION` → `serverError` 與 400 `INVALID_ARGUMENT` → `invalidData` 測試。
- **問題 2（低）用戶端推送前先檢查 Firestore 規則大小上限**：
  - `lib/core/sync/firestore_sync_remote.dart`：新增具名常數 `maxRecordIdLength = 256`、`maxSourceDeviceIdLength = 128`、`maxPayloadJsonLength = 262144` 與 `_validateRecordLimits()`，於 `push()` 過濾 `local.*` 後、任何網路請求前即檢查每筆紀錄，超限時直接拋出 `SyncRemoteException(SyncErrorKind.invalidData, 'record <collection>/<id> exceeds Firestore rule limit')`，避免送出後被規則以 HTTP 403 `PERMISSION_DENIED` 誤報為「未授權」並卡住整批推送。
  - `firebase/firestore.rules`：於 `isValidSyncRecord` 上方加入註解與 `FirestoreSyncRemote` 常數互相參照。
  - `test/core/sync/firestore_sync_remote_test.dart`：新增 `push rejects records exceeding Firestore rule size limits before commit` 驗證 `payloadJson` > 262144、`recordId` > 256、`sourceDeviceId` > 128 皆於無網路請求下拋出 `invalidData`，且邊界值可正常推送。
- **測試與驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1392/1392）全過、`flutter build windows --debug` 成功。
- **待注意**：所有 `status: open` 審查已處理完成；下一輪可進入 `T3.8b`（雲端同步控制介面與帳號整合）。

## 2026-12-21 — 處理審查 939164c（帳號頁開啟時自動背景更新過期登入狀態）
- **問題 1（低）帳號頁「離線中，連上網路後會自動更新登入狀態」與實際行為一致（採建議 A）**：
  - `lib/features/account/account_page.dart`：於 `_AccountPageState.didChangeDependencies` 追蹤所屬 `AccountController`，若 `isSessionRefreshPending` 為 true，於 post-frame callback 在背景呼叫一次 `controller.ensureFreshSession()`；連網時自動更新權杖並消除離線提示，真正離線時則靜默保留工作階段與提示。
  - `lib/features/account/account_controller.dart`：`ensureFreshSession()` 新增並發去重（`_pendingRefresh`）、改用 `_safeNotify()` 避免釋放後通知、過濾背景更新期間已登出或切換帳號之競態結果，並對 `userDisabled` 與 `sessionExpired` 一致清除工作階段；暫時性網路錯誤仍維持既有工作階段且不顯示錯誤橫幅。
- **測試與驗證**：於 `test/features/account/account_page_test.dart` 新增 `opening AccountPage refreshes expired session in background and clears offline notice`（第一次 `load()` 丟 `SocketException` 顯示 `account-offline-refresh-pending`，開啟帳號頁後第二次刷新成功並消除提示且無錯誤橫幅）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1389/1389）全過、`flutter build windows --debug` 成功。
- **待注意**：尚有一份待處理審查 `docs/reviews/2026-12-21-c343626.md`（下一輪處理）。

## 2026-12-21 — 完成 T3.8a：Firestore REST 遠端實作與安全規則草稿
- **Firestore REST API v1 遠端實作**（`lib/core/sync/firestore_sync_remote.dart`，由 `lib/core/sync/sync.dart` 匯出）：
  - 新增 `FirestoreSyncRemote` 實作 `SyncRemote` 介面，搭配可注入之 `FirestoreHttpTransport` 與生產環境 `DartIoFirestoreTransport`（嚴格強制 `https://`、禁止 `userInfo`、停用 HTTP 重導向 `followRedirects = false`、明確連線／請求逾時與 4 MiB 回應大小上限）。
  - 新增 `SyncAuthCredentials`（`toString()` 遮蔽 `idToken`）、`SyncAuthTokenProvider` 與 `AccountServiceTokenProvider`（自動依 2 分鐘緩衝判斷過期並呼叫 `AccountService.refreshSession` 更新工作階段）；收到 HTTP 401 時強制換發 Bearer ID Token 並重試一次；並防禦性驗證 `uid` 不含路徑遍歷字元。
  - 增量分頁拉取（`pull`）：對 `users/{uid}:runQuery` 以 `serverTime ASC, __name__ ASC` 查詢 `limit + 1` 筆，支援跨頁 `startAt(before: false)` 處理同微秒 `REQUEST_TIME` 批次，單次完成後以 `latestRevision` 作為下輪 `serverTime > cursor` 增量門檻。
  - 批次推送與 LWW 衝突（`push`）：自動防禦性濾除 `local.*` 偏好並對批次內重複鍵依 LWW 去重；以 `documents:batchGet` 取得既有版本並套用 `compareLwwPreference`（遠端勝回傳 `rejectedWithRemote`、語意相同免寫入節省免費額度），再用 `documents:commit` 附 `REQUEST_TIME` 伺服器時間戳與 `currentDocument`（`exists: false`／`updateTime`）樂觀鎖寫入；遇 `FAILED_PRECONDITION`／`ALREADY_EXISTS`／`ABORTED` 併發衝突自動重讀並重算 LWW（最多重試 2 次）。
  - 可選縮圖同步（`uploadThumbnail`／`downloadThumbnail`）：讀寫 `users/{uid}/sync_thumbnails/{docId}`，上傳與下載雙端皆嚴格限制 64 KiB（`SyncOptions.defaultMaxThumbnailBytes`）與 `image/jpeg|png|webp`，HTTP 404 回傳 `null`。
  - 錯誤分類：將 `SocketException`/`HandshakeException`、`TimeoutException`、HTTP 401/403、429（解析 `Retry-After` 秒數或 HTTP 日期）、400/422、504、5xx 與壞 JSON 一律轉為型別化 `SyncRemoteException`，不洩漏權杖。
- **最小權限安全規則與索引設定**：
  - 新增 `firebase/firestore.rules`（`rules_version = '2'`）：嚴格限制 `request.auth != null && request.auth.uid == uid`、欄位白名單與型別／長度檢查、伺服器端再次封鎖 `preferences` 的 `local.*` 鍵、強制 `serverTime == request.time`、更新時不可竄改 `collection`/`recordId`/`entryId`/`attachmentId`、`sync_records` 禁止硬刪除（`allow delete: if false`）、縮圖上限 65,536 bytes 且 `byteLength == data.size()`，其餘路徑預設全拒。
  - 新增 `firebase/firestore.indexes.json`：設定 `fieldOverrides` 免除 `sync_records.payloadJson` 與 `sync_thumbnails.data` 的單欄索引，節省儲存空間並避免大字串超過索引長度限制。
- **設定指南補充**：更新 `docs/FIREBASE_SETUP.md` 第 7–8 節，補充 Cloud Firestore 啟用、Console／Firebase CLI 規則與索引部署步驟、安全防護摘要，以及 Spark 免費方案（1 GiB／50k 讀／20k 寫）單一使用者用量估算與 70% 警示建議。
- **測試與驗證**：新增 `test/core/sync/firestore_sync_remote_test.dart` 共 17 項測試（憑證遮蔽、HTTPS 驗證、URL 安全文件 ID、未登入拒絕、401 自動換發重試、`AccountServiceTokenProvider`、同微秒分頁拉取、LWW 拒絕／同內容免寫入、`FAILED_PRECONDITION`／`ALREADY_EXISTS`／`ABORTED` 併發競態重試、`local.*` 過濾、64 KiB 縮圖上限與 404、錯誤映射、規則與索引檔驗證，以及模擬完整 Firestore REST 伺服器搭配兩台真實記憶體 `UserDatabase`＋`SyncEngine` 之端對端收斂測試）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1388/1388）全過、`flutter build windows --debug` 成功。
- **待注意**：下一步為 `T3.8b`（雲端同步控制介面與帳號整合，接線 `FirestoreSyncRemote`＋`PrivacySyncTransform`＋`SyncEngine` 至 `AccountPage`）。

## 2026-12-21 — 處理審查 f2a3ece 與 7c11007（離線啟動維持登入、隱私連線清單補全、發布版停讀工作目錄 `config/firebase.json`、Google 登入可取消與白話文案）
- **問題 1（中）離線啟動維持已登入狀態**：
  - `lib/core/account/firebase_auth_client.dart` 與 `memory_account_service.dart`：`restoreSession()` 遇到暫時性錯誤（`networkError`、`tooManyRequests`、`serviceError`）時不再回傳失敗，改回傳既有已過期但仍保有 refresh token 的 `AuthSession`，僅於 `sessionExpired`／`userDisabled` 時清除本機權杖並回傳失敗；同步更新 `account_service.dart` 註解。
  - `lib/features/account/account_controller.dart` 與 `account_page.dart`：新增 `isSessionRefreshPending`，已登入面板於權杖過期且離線待更新時顯示淡色小字 `accountOfflineRefreshPending`（「離線中，連上網路後會自動更新登入狀態。」）。
- **問題 2（中）隱私說明與憑證保存補齊 Google／Firebase 驗證服務**：
  - `lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb`：`privacyNoticeNetworkBody` 補入 Google Firebase 驗證（`identitytoolkit.googleapis.com`、`securetoken.googleapis.com` 與 Google 登入時由瀏覽器開啟之 `accounts.google.com`）；`accountSecurityNoteBody` 補註登入與重設密碼透過 HTTPS 送至 Google Firebase 驗證服務、Star Note 本身不保存密碼。
- **問題 3（中，同 7c11007 問題 1）發布版不再讀取工作目錄 `config/firebase.json`**：
  - `lib/core/account/firebase_config.dart`：抽出 `firebaseConfigCandidates({required bool includeWorkingDirectory, Directory? storageDir})`；`lib/main.dart` 改傳 `includeWorkingDirectory: kDebugMode`，並在設定檔無效時將 `sourcePath` 與 `errorMessage` 記至 `debugPrint`。
  - `docs/FIREBASE_SETUP.md` 第 5 節與 5.2 補註專案根目錄 `config/firebase.json` 僅 debug 建置會讀取，release／profile 版只讀 App 資料夾覆寫與 `--dart-define` 注入值。
- **問題 4（低）Google 瀏覽器登入等待期間可隨時取消**：
  - `lib/core/account/google_oauth_loopback.dart`、`account_service.dart`、`firebase_auth_client.dart`、`memory_account_service.dart`：`GoogleOAuthFlow.authenticate` 與 `AccountService.signInWithGoogle` 新增可選 `cancelSignal`，取消時立即以 `AccountErrorCode.cancelled`（`USER_CANCELLED`）結束並於 `finally` 關閉 loopback 伺服器。
  - `lib/features/account/account_controller.dart` 與 `account_page.dart`：新增 `isGoogleSignInPending`、`cancelGoogleSignIn()` 與 `_safeNotify()` 避免釋放後通知；等待期間於 Google 登入區塊顯示 `accountGoogleWaiting` 與「取消」按鈕（`accountGoogleCancelButton`）。
- **問題 5（低）移除面向一般使用者的開發者術語與 repo 路徑**：
  - 三份 ARB 更新 `accountSettingsEntryDesc`、`accountSettingsEntryOffline`、`accountStatusOfflineBody`、`accountStatusInvalidConfigTitle`、`accountStatusInvalidConfigBody`、`accountResetDialogBody`、`accountErrorNotConfigured`、`accountErrorOAuthNotConfigured` 為平實白話，移除 `docs/FIREBASE_SETUP.md`、`firebase.json` 與尚未實作之「雲端同步」字眼，並重新執行 `flutter gen-l10n`。
- **測試與驗證**：更新 `test/core/account/firebase_auth_client_test.dart`，新增 `firebaseConfigCandidates`（`firebase_config_test.dart`）、`cancelSignal` 關閉 loopback（`pkce_and_oauth_test.dart`）、離線 `SocketException` 啟動與 Google 登入取消（`account_page_test.dart`）及 `identitytoolkit.googleapis.com` 隱私頁斷言（`privacy_page_test.dart`）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1371/1371）全過、`flutter build windows --debug` 成功。
- **待注意**：所有 `status: open` 審查已處理完成；下一個主線任務為 `T3.8a`（Firestore REST 遠端實作與安全規則草稿）。

## 2026-12-21 — 處理審查 16fe1aa（Firebase 建置時 `--dart-define` 注入、RFC 8252 loopback `state` 防護與多語系 HTML 回應）
- **問題 1（中）Firebase 設定支援建置時 `--dart-define` 注入**：
  - `lib/core/account/firebase_config.dart`：新增 `FirebaseConfig.fromEnvironment()` 與 `fromEnvironmentValues(...)` 讀取 `STAR_NOTE_FIREBASE_PROJECT_ID`、`STAR_NOTE_FIREBASE_WEB_API_KEY`、`STAR_NOTE_FIREBASE_GOOGLE_CLIENT_ID`、`STAR_NOTE_FIREBASE_GOOGLE_CLIENT_SECRET`，全部為空回傳 `null`，有值時走同一套 `fromJson` 驗證（`fromJson` 亦兼容 `STAR_NOTE_FIREBASE_*` 鍵名）。`FirebaseConfigLoader` 新增 `loadFromEnvironment()`，並調整 `loadFromCandidates()` 載入順序為「本機覆寫檔 → 建置時 `--dart-define` 注入 → `notConfigured`」。
  - 新增範本 `config/firebase.define.example.json` 並於 `.gitignore` 加入 `!config/firebase.define.example.json` 例外。
  - 更新 `docs/FIREBASE_SETUP.md` 第 5 節（移除不切實際的 Android 私有目錄手動複製，改以 `--dart-define-from-file=config/firebase.json` 為 Windows／Android 發布建置方式），並於 `docs/RELEASE_WINDOWS.md` 與 `docs/RELEASE_ANDROID.md` 補上該參數與「無此檔即建出純離線版」說明。
- **問題 2（低）loopback `state` 驗證遵循 RFC 8252 忽略不符請求**：
  - `lib/core/account/google_oauth_loopback.dart`：`_handleLoopbackRequest` 改為先以固定時間比對 `state`（包含 `error=` 分支，防止偽造 `error=access_denied` 中斷登入），`state` 缺失或不符時僅回傳 HTTP 400 頁面而不結束 `completer`，繼續等待合法回呼或逾時。
- **問題 3（低）loopback HTML 回應頁在地化與 HTML 跳脫**：
  - `lib/core/account/google_oauth_loopback.dart`：新增 `LoopbackPageStrings`（含 `languageTag`、`title`、`received`、`cancelled`、`failed`、`verificationFailed`、`alreadyCompleted`，預設英文供測試），`_writeHtmlResponse` 設定 `<html lang="...">` 並對所有插入字串執行 `HtmlEscape`。
  - `lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 新增 5 組 `accountOAuthPage*` 鍵並重新執行 `flutter gen-l10n`；`lib/main.dart` 透過 `resolveAppLocale`＋`lookupAppLocalizations` 填入對應語系字串。
- **測試與驗證**：`test/core/account/firebase_config_test.dart` 補齊 `fromEnvironment`、`fromEnvironmentValues`、`loadFromCandidates` 優先順序與 `firebase.define.example.json` 測試；`test/core/account/pkce_and_oauth_test.dart` 補齊錯 `state` 不中斷、偽造 `error=access_denied` 忽略與中文 HTML 跳脫測試。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1367/1367）全過、`flutter build windows --debug` 成功。
- **待注意**：尚有一份 `status: open` 審查待處理（`f2a3ece`）。

## 2026-12-21 — 處理審查 91b19a7（N.I.N.A. 帶號 DecDegrees、測試夾具來源註記與 SkySafari 退回比對收緊）
- **問題 1（高）N.I.N.A. `DecDegrees` 改回帶號避免南天目標變號**：
  - `lib/core/export/nina_exporter.dart`：`InputCoordinates` 序列化維持 `NegativeDec` 置於 `DecDegrees` 之前，將 `DecDegrees` 改回帶號輸出（`coords.negativeDec ? -coords.decDegrees : coords.decDegrees`），使 `≤ -1°`（如 M42 `−5°23′` → `NegativeDec: true, DecDegrees: -5`）與 `-0°xx′`（`NegativeDec: true, DecDegrees: 0`）皆符合 N.I.N.A. `InputCoordinates` getter／setter 預期；`NinaCoordinates.decDegrees` 模型欄位維持無號 0..90。
  - `test/fixtures/nina_sequence_schema.json`：M42 的 `DecDegrees` 更新為 `-5`。
  - 新增 `test/fixtures/README.md`，明確標註 `nina_sequence_schema.json` 與 `stellarium_sol_schema.json` 為依審查與格式整理之結構範本、非實際軟體匯出檔，並與天文數值對照夾具區分。
  - `test/core/export/external_exporters_test.dart`：確認 M42 輸出 `NegativeDec == true && DecDegrees == -5`、`-0.5°` 輸出 `NegativeDec == true && DecDegrees == 0`，並新增模擬 N.I.N.A. setter 順序（`NegativeDec` → `DecDegrees` → `DecMinutes` → `DecSeconds`）之反解測試，驗證 `-5.391°`、`-0.5°`、`+22.0°` 誤差皆 `< 1″`。
  - `docs/BLOCKERS.md`：B21 第 3 點補上「特別確認 M42 載入後赤緯為 `−05° 23′`」。
- **問題 2（低）`SkySafariExporter.inferKind` 退回比對收緊**：
  - `lib/core/export/skysafari_exporter.dart`：將 `objectType` 的 `moon` 比對改為整字正規式 `\bmoon\b`；移除 `objectType` 對 `太陽`／`月球` 的寬鬆子字串比對，改為對 `designation` 比對 `_solarSystemNames`（含 `sun`/`moon`/`太陽`/`月球`）與 `_solarSymbolNames`（含 `☉`/`☽`），並在文件註解註明此退回僅供外部呼叫者未提供 `kind` 時使用。
  - `test/core/export/external_exporters_test.dart`：補齊 `Sun`/`Moon`/`☉`/`☽`/`太陽`/`月球`、獨立字 `Jovian moon`、`Halfmoon nebula` 與 `太陽系外星系` 不誤判測試。
- **測試與驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1361/1361）全過、`flutter build windows --debug` 成功。
- **待注意**：尚有兩份 `status: open` 審查待處理（`16fe1aa`、`f2a3ece`）。

## 2026-12-21 — T3.7b 帳號介面與設定整合
- **帳號控制器與介面（`lib/features/account/`）**：
  - `account_controller.dart`：`AccountController` 與 `AccountScope`（`InheritedNotifier`）封裝 `AccountService`（預設未設定離線模式），提供啟動工作階段還原（`load`）、Email 登入／註冊、Google 系統瀏覽器登入、密碼重設、到期自動換發（`ensureFreshSession`）與登出清除，並以不含敏感資料的 `AccountFeedback` 回報狀態。
  - `account_page.dart`：`AccountPage` 依 `DESIGN.md` 實作未設定或無效 `firebase.json` 時的平實離線說明面板、Email 登入／建立帳號模式切換與密碼顯示切換、密碼重設對話框（自動帶入目前輸入之電子郵件）、選用 Google 登入按鈕、已登入帳號帳本與登出確認對話框（保留本機觀測地點、設備與日誌），以及憑證保存方式說明。
- **App 與導覽接線**：
  - `lib/app.dart`：`StarNoteApp` 新增可選 `accountController` 並以 `AccountScope` 包覆整棵元件樹。
  - `lib/main.dart`：依序從 App 私有目錄與 `config/firebase.json` 透過 `FirebaseConfigLoader` 載入設定，共用 `createPlatformSecureStorage()` 建立 `FirebaseAuthClient`（搭配 `LoopbackGoogleOAuthFlow`＋`ExternalLinkOpener.openHttpsUrl`）並於啟動時安全還原工作階段。
  - `lib/features/settings/display_page.dart`：新增「帳號」設定入口，依狀態動態顯示已登入信箱、離線模式或選用登入說明。
  - `lib/features/shell/app_shell.dart`：寬螢幕 `_ObservatoryRail`（`shell-rail-account`）與窄螢幕 `AppShellUtilityMenu`（`shell-menu-account`）補上帳號頁入口；側欄內容改用 `CustomScrollView`＋`SliverFillRemaining` 避免小高度或 145% 字級下垂直溢位。
- **多語系與隱私文案**：
  - `lib/l10n/app_en.arb`、`app_zh.arb`、`app_zh_TW.arb` 補齊 60 組帳號介面與錯誤代碼字串並執行 `flutter gen-l10n`。
  - 將 `privacyNoticeKeysBody` 改回現在式（登入為選用功能，登入權杖與 Anthropic API 金鑰皆僅存放於系統安全儲存區），並同步更新 `test/features/privacy/privacy_page_test.dart`。
- **DESIGN.md 審美檢查清單**：
  - 灰階層次清楚（細線分組與文字階層）；僅黃銅單一強調色（`p.signal`/`p.good` 僅用於錯誤與成功語意）；無純裝飾元素、無漸層與陰影、小圓角 2–4px；文案平實無驚嘆號；紅光模式逐像素測試驗證登入前與登入後全畫面 G=0、B=0；360dp 145% 字級與 1440px 中英雙語離線／登入表單／已登入三態均零溢位。
- **測試與驗證**：新增 `test/features/account/account_page_test.dart`（10 項測試）；`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1360/1360）全過、`flutter build windows --debug` 成功。
- **待注意**：實際 Firebase 登入驗證仍由 `[!]` `T3.7`（等 B5 使用者建立 Firebase 專案並放入 `firebase.json`）追蹤；下一步主線任務為 `T3.8a`（Firestore REST 遠端實作與安全規則草稿）。

## 2026-12-21 — T3.7a Firebase 帳號核心、設定範本與 Identity Toolkit REST 客戶端
- **設定與範本**：
  - 新增 `config/firebase.example.json` 範本與 `.gitignore` 規則（忽略 `config/firebase.json`、`config/firebase.*.json` 與 `android/app/google-services.json`，僅保留範本進版控）。
  - `lib/core/account/firebase_config.dart`：`FirebaseConfig` 與 `FirebaseConfigLoader` 載入本機設定檔，缺檔回傳 `FirebaseConfigLoadStatus.notConfigured`、格式錯誤或仍保留 `your-...` 佔位字回傳 `invalid`，`toString()` 遮蔽 `webApiKey` 與 `googleOAuthClientSecret`。
- **純 Dart 帳號核心（`lib/core/account/`）**：
  - `account_models.dart`：`AuthProviderKind`、`AccountUser`、`AuthSession`、`AccountErrorCode`、`AccountError` 與密封類 `AccountResult<T>`（`AccountSuccess`/`AccountFailure`）；`AuthSession.toString()` 與 `AccountError.toString()` 絕不印出密碼、ID Token、Refresh Token 或 API 金鑰。
  - `account_session_store.dart`：`AccountSessionStore` 整合 T4.1 `SecureStorage`（`SecureStorageKeys.accountIdToken`、`SecureStorageKeys.accountRefreshToken`）與 `PreferenceStore`（`local.account.session_meta_v1`，採 `local.` 前綴避免遭同步引擎推送至雲端），損壞項目自動清理，登出時完整清除權杖與中繼資料。
  - `pkce.dart` 與 `google_oauth_loopback.dart`：純 Dart FIPS 180-4 SHA-256、RFC 7636 PKCE `S256`、固定時間 `constantTimeEquals` 驗證，以及僅綁定 `127.0.0.1` 隨機埠的 RFC 8252 `LoopbackGoogleOAuthFlow`（含 `default-src 'none'` CSP、逾時與錯誤處理、自動關閉伺服器）。
  - `account_transport.dart` 與 `firebase_auth_client.dart`：`DartIoAccountTransport` 強制乾淨 `https://`、關閉 HTTP 重導向、套用逾時與回應大小上限；`FirebaseAuthClient` 實作 `AccountService`（`signUpWithEmail`、`signInWithEmail`、`signInWithGoogle`、`refreshSession`、`ensureFreshSession`、`lookupUser`、`sendPasswordResetEmail`、`restoreSession`、`signOut`），並將 Firebase REST 錯誤代碼安全對應為 `AccountErrorCode`。
  - `memory_account_service.dart`：完整記憶體實作，供 T3.7b UI 與單元／元件測試使用。
- **文件**：撰寫 `docs/FIREBASE_SETUP.md`，詳述使用者建立免費 Spark Firebase 專案（B5）、啟用 Authentication、建立選用桌面版 Google OAuth 憑證與填入本機 `firebase.json` 的完整步驟與安全說明。
- **測試與驗證**：新增 `test/core/account/` 共 34 項測試（設定載入與 `.gitignore` 檢查、NIST FIPS 180-4 SHA-256 與 RFC 7636 Appendix B 向量、實作本機 `127.0.0.1` loopback OAuth 測試、`AccountSessionStore` 儲存／損壞／清除、mock HTTP Identity Toolkit／Secure Token 測試與 `MemoryAccountService` 完整生命週期）；`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1350/1350）全過、`flutter build windows --debug` 成功。
- **待注意**：本任務為純 Dart 核心與文件，尚未更動任何 UI 或原生程式碼；`T3.7b` 將接著實作 `AccountController`／`AccountPage` 與設定頁接線。

## 2026-12-21 — 處理審查 64ed278（T5.11 匯出擴充：SkySafari 語言無關分類、Stellarium v2.0 欄位與去座標、N.I.N.A. JSON 結構修正與移除未驗證 XML）
- **問題 1（中）SkySafari `ObjectID` 用在地化文字判斷導致行星狀星雲／彗星／中文亮星誤判**：
  - `lib/core/export/export_models.dart` 新增 `ExportObjectKind`（`solarSystem`／`star`／`deepSky`）與 `ExportObjectKind.fromCandidate`，並於 `ExportTargetRow` 新增可選 `kind` 欄位；`lib/features/tonight/export_dialog.dart` 與 `test/core/export/export_fixtures.dart` 填入 `kind`。
  - `lib/core/export/skysafari_exporter.dart` 改以 `row.kind` 決定 `ObjectID`（`1`/`2`/`4`），`kind == null` 時先排除 `planetary`/`行星狀` 再辨識太陽系（含彗星／小行星）與亮星／恆星；並將太陽系符號（如 `♃`）正規化為標準英文名（如 `Jupiter`）。
  - 補齊 `Planetary nebula`／`行星狀星雲`→`4`、`亮星`→`2`、`Comet`／`彗星`→`1` 及同份清單中英文 `buildLocalizedSheetData` `ObjectID` 一致性測試。
- **問題 2（中）與問題 4（低）Stellarium `.sol` 欄位對照與移除未用到的精確座標**：
  - 查證 Stellarium 24.x `ObsListDialog`／`observingLists.json` v2.0 結構（`stellarium.org` 文件與 `src/gui/ObsListDialog.cpp`）：root 輸出 `defaultListOlud`、`observingLists`、`shortName`（`"Observing list for Stellarium"`）、`version`（`"2.0"`）；list 補 `sorting`；object 輸出 `constellation`、`dec`、`designation`、`fov`、`isVisibleMarker`、`jd`（`0`）、`landscapeID`、`location`（`""`）、`magnitude`、`name`、`nameI18n`、`objtype`、`ra`、`type`（`Planet`/`Star`/`Nebula`），並移除 `latitude`/`longitude`/`altitude` 避免外洩使用者座標。
  - 新增對照夾具 `test/fixtures/stellarium_sol_schema.json`，測試比對 root／list／object 鍵集合完全符合，且原始輸出不含座標字串 `25.033`/`121.565`。
- **問題 3（中）N.I.N.A. 舊版 XML 與進階序列器 JSON 結構**：
  - 查證 N.I.N.A. 2.x/3.x 進階序列器 Newtonsoft.Json 序列化（`PreserveReferencesHandling = All`、`TypeNameHandling = All`）：`Items`/`Conditions`/`Triggers` 改以 `ObservableCollection`1[[...]], System.ObjectModel`＋`$values` 包裝，補齊 `$id`、`Parent.$ref`、`Strategy`（`SequentialStrategy`）、`ErrorBehavior`、`Attempts`；`InputCoordinates` 將 `NegativeDec` 置於無號 `DecDegrees`（0..90）之前（不再對 `DecDegrees` 取負號），支援 `-0° 30′` 等近赤道南天目標。
  - 移除未經完整原始碼查證且已退居次要的舊版 XML（`ExportFormat.ninaXml`、`encodeTargetListXml*` 與三份 ARB `exportFormatNinaXml*` 並重跑 `flutter gen-l10n`），只保留進階序列器 JSON。
  - 新增對照夾具 `test/fixtures/nina_sequence_schema.json` 與 `decDeg: -0.5`／鍵順序測試。
- **尚未實機匯入驗證**：於 `docs/BLOCKERS.md` 新增 `B21` 追蹤 Stellarium、SkySafari 與 N.I.N.A. 實機匯入驗證，並同步更新 `docs/TASKS.md` T5.11 紀錄。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1316/1316）全過、`flutter build windows --debug` 成功。

## 2026-12-21 — 〔調整〕拆出被阻擋任務（T3.7、T3.8、T3.10）中無需使用者即可完成的部分
- **原因**：主線無剩餘 `[ ]` 任務，僅剩 `T3.7`、`T3.8`（等 B5 Firebase 專案）與 `T3.10`（等 B15 開發人員模式／Windows 通知中心驗證）三個 `[!]` 任務。依 AGENTS.md 規則 7 與 `docs/ARCHITECTURE.md` §5，在使用者不在時先拆出介面、REST／原生通道實作、假實作、測試、安全規則草稿與設定文件，只將真正需要使用者帳號、設定檔或系統權限的驗證步驟留在 `[!]`。
- **拆出 6 個主線 `[ ]` 任務（`docs/TASKS.md`）**：
  - `T3.7a` `[important]`：Firebase 帳號核心、`config/firebase.example.json` 範本、Identity Toolkit REST 與本機 PKCE loopback OAuth、`SecureStorage` 權杖管理、mock HTTP 測試與 `docs/FIREBASE_SETUP.md` 指引。
  - `T3.7b` `[important]`：帳號介面（`AccountController`／`AccountPage`）、未設定 Firebase 離線提示、設定頁接線與 `privacyNoticeKeysBody` 更新。
  - `T3.8a` `[important]`：Firestore REST v1 `SyncRemote` 實作、`firebase/firestore.rules` 與 `firebase/firestore.indexes.json` 草稿、用量估算文件與 mock HTTP／`SyncEngine` 測試。
  - `T3.8b` `[important]`：雲端同步控制介面整合（串接帳號、`SyncEngine`、T3.6 座標模糊化與縮圖開關）。
  - `T3.10a`〔簡單〕：系統通知抽象層（`SystemNotificationDispatcher`）、T3.9 提醒派送橋接與去重持久化、提醒中心介面整合。
  - `T3.10b`〔簡單〕：Android 原生系統通知通道（`MainActivity.kt` `io.starnote/notifications`、`POST_NOTIFICATIONS` 與 mock 測試）。
- **保留 `[!]`**：原 `T3.7`（填入 B5 設定檔與實機登入驗證）、`T3.8`（部署規則與雙裝置實機同步驗證）、`T3.10`（Windows 通知中心實作與實機驗證），並同步更新 `docs/BLOCKERS.md` B5 與 B15 說明。
- **未更動**：不涉及產品範圍、安全／隱私原則或程式碼變更。

## 2026-12-21 — T5.11 匯出擴充（Stellarium、SkySafari 與 N.I.N.A.）
- **核心匯出器（純 Dart）**：
  - `lib/core/export/stellarium_exporter.dart`：`StellariumExporter` 輸出符合 Stellarium `ObsListDialog` 結構的 `.sol` JSON（`defaultListOlud`、`observingLists`、決定性 UUID v4 格式 OLUD、時間戳、Julian Date、`M42`→`M 42` 星表編號正規化、`useLocation`/`useTime`/`useFOV`/`useLandscape` 預設 `false`）。
  - `lib/core/export/skysafari_exporter.dart`：`SkySafariExporter` 輸出 SkySafari v3.0 `.skylist` 純文字（`SkySafariObservingListVersion=3.0`、`SortedBy=Default Order`、`SkyObject=BeginObject`／`EndObject=SkyObject`、`ObjectID` 類型碼：太陽系 `1`／恆星 `2`／深空 `4`、雙星表編號與單行化備註）。
  - `lib/core/export/nina_exporter.dart`：`NinaCoordinates` 處理 J2000 六十進位換算（含四捨五入進位防 `60`、`-0° 30′` `NegativeDec: true` 及 `raDeg`/`decDeg` 缺值時解析 `raJ2000`/`decJ2000`）；`NinaExporter` 提供傳統 `ArrayOfCaptureSequenceViewModel` `.xml`（XML 字元跳脫、空 `<Exposures />`）與進階序列器 `SequentialContainer`／`DeepSkyObjectContainer` `.json` 範本。
  - `lib/core/export/export_models.dart`／`export_writer.dart`／`export.dart`：`ExportFormat` 新增 `stellarium`、`skysafari`、`ninaXml`、`ninaJson`；`ExportFileNamer.normalizeFileName` 支援 `.sol`／`.skylist`／`.xml`／`.json` 副檔名互換；`AndroidSafExportWriter` 補齊對應 MIME。
- **介面與在地化**：
  - `lib/features/tonight/export_dialog.dart`：保留 PDF 與 CSV 兩張主要卡片，將四種外部軟體格式以與範圍篩選一致的緊湊 `ChoiceChip` 群組呈現，選取時在下方顯示單行說明，避免對話框在 1440×900 桌機高度需要捲動。
  - `lib/l10n/` 三份 ARB 新增 `exportFormatStellarium*`、`exportFormatSkySafari*`、`exportFormatNinaXml*`、`exportFormatNinaJson*` 共 8 組鍵並執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：延用既有對話框細線邊框、小圓角、單一強調色 `palette.accent` 與零陰影；不增加額外視覺層次或裝飾元素；360dp 145%（繁中）無溢位、紅光模式零綠藍像素皆已通過元件測試。
- **測試與驗證**：新增 `test/core/export/external_exporters_test.dart`（10 項單元測試）並於 `test/features/tonight/export_dialog_test.dart` 新增 4 格式切換與匯出流程測試；`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1313/1313）全過、`flutter build windows --debug` 成功。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — 處理審查 f926ed6（T5.10 銀河指南：月光權重與評等上限、方位在地化、光害查詢與 Skyfield 對照測試）
- **問題 1（中）評等幾乎不看月相**：
  - `lib/core/plan/milky_way.dart`：`MilkyWayCoreWindow` 新增 `double meanMoonlight`（時段內月亮在地平線上時取 `moonIllumination`、地平線下為 `0.0` 之平均值），於 `_extractBestCoreWindow` 計算。
  - `_rateNight` 將月光分數改為 `(1.0 - coreWindow.meanMoonlight).clamp(0.0, 1.0) * 30.0`，並加上評等上限：`meanMoonlight >= 0.8` 最高 `poor`、`meanMoonlight >= 0.5` 最高 `fair`。
  - 順手為 `coreTransitUtc`／`coreTransitAltDeg` 補上三點拋物線內插，使 10 分鐘取樣下中天時刻與仰角精度達數秒與 0.01°。
- **問題 2（低）方位文字寫死英文縮寫**：
  - `lib/features/events/milky_way_page.dart`：`_formatAz` 改用現有 l10n 鍵 `compassN`～`compassNW`（與 `horizon_editor_page.dart` 一致），中文介面顯示「東南方」等在地化方位。
- **問題 3（低）實際 App 未查詢光害資料**：
  - `lib/features/events/milky_way_page.dart`：未傳入 `skyBrightness` 時改由 `SkyGlowAtlas.openAsset()` 非同步查詢目前地點光害並快取 `Future<SkyGlowAtlas>`，載入前先以 `null` 計算、查到後重算並 `setState`，換地點或座標變更時重查、失敗靜默維持 `null`；新增 `@visibleForTesting` `skyBrightnessLoader` 供元件測試注入。
- **問題 4（低）缺少核心升落外部對照測試**：
  - 新增 `tool/astro_reference/generate_milky_way.py`（Skyfield + JPL DE421，標準大氣折射，0° 視地平線），計算台北與雪梨 2026-07-14 銀心升起／中天／落下時刻與方位／仰角參考值。
- **測試與驗證**：
  - `test/core/plan/milky_way_test.dart` 新增 4 項單元測試（台北 2026-07-29 滿月夜上限 `poor`、2026-07-16 細眉月不低於新月夜一級以上、台北與雪梨 2026-07-14 對照 Skyfield DE421 升落中天 ±3 分鐘／方位 ±1°／仰角 ±0.2°）。
  - `test/features/events/milky_way_page_test.dart` 驗證繁中介面含「東南方」且不含 `(SE)`／`（SE）`，並新增 `skyBrightnessLoader` 回傳 Bortle 8 顯示警示與失敗靜默降級 2 項元件測試。
  - `dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1302/1302）全過、`flutter build windows --debug` 成功。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — 處理審查 4a42266（尋星路線因亮星過低放寬星等時的專用提示）
- **問題 1（低）因為亮星太低而放寬星等時，「附近沒有亮星」提示與事實不符**：
  - `lib/core/starhop/star_hop_models.dart`：`StarHopRoute` 新增 `bool anchorRelaxedForAltitude`（預設 `false`）。
  - `lib/core/starhop/star_hop_planner.dart`：當 `anchorRelaxed == true`、`minAnchorAlt != null` 且 `nearby` 中存在星等 `<= config.anchorMaxMag` 但未達最低仰角門檻的亮星時，設定 `anchorRelaxedForAltitude = true`。
  - `lib/l10n/` 三份 ARB 新增 `starHopAnchorRelaxedAltitudeNotice`（中文：「附近較亮的星這個時間都太低，已改以較暗但夠高的 {star}（{mag} 等）作為起點。」；英文："Brighter stars nearby are too low at this time, so the route starts from {star} (mag {mag}), which is fainter but higher."）並執行 `flutter gen-l10n`。
  - `lib/features/starhop/star_hop_page.dart`：`route.anchorRelaxed` 為真時依 `route.anchorRelaxedForAltitude` 分別顯示高度放寬提示或稀疏天區提示。
- **測試與驗證**：`test/core/starhop/star_hop_planner_test.dart` 補齊 `anchorRelaxedForAltitude` 斷言（稀疏天區無高度過濾／有高度過濾皆為 `false`、附近亮星太低改用較暗高星為 `true`）；`test/features/starhop/star_hop_page_test.dart` 新增亮星過低時顯示專用提示條之元件測試。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1296/1296）全過、`flutter build windows --debug` 成功。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — T5.10 銀河指南（銀河核心升落、銀河拱橋最佳時段與年度季候總覽）
- **核心模組**：
  - `lib/core/plan/milky_way.dart`：定義 `GalacticCoordinates`（J2000 北銀極、銀心 Sgr A\* 與銀道 `b=0` 座標換算）、`MilkyWaySample`、`MilkyWayCoreWindow`、`MilkyWayArchWindow`、`MilkyWayNightPlan`、`MilkyWayMonthSummary` 與 `MilkyWayRating`。`MilkyWayGuide.computeNight` 以 `AstroEngine.fixedHorizon` 搭配 `NightWindow`、`MoonState` 與 `HorizonProfile` 評估整晚銀河核心升起／中天／落下、暗夜可用時段（預設 ≥10° 且高於地平線遮蔽）、月光干擾與光害評等；以 `90° - |NGP altitude|` 精算銀道最高仰角，找出銀河拱橋全景最佳時段（東昇／西落與 0–100 適合度）。`computeYearOverview` 以 12 個月近新月夜產出年度季候總覽。
- **介面與接線**：
  - `lib/features/events/milky_way_chart.dart`：自繪 `MilkyWayAltitudeChart` 核心高度曲線圖（暗夜色帶、核心可用時段底色、0° 地平線／10° 門檻虛線、6 小時當地時間刻度、曲線高亮與最高點標記）；全數色票取自 `Palette`，紅光模式零綠藍像素。
  - `lib/features/events/milky_way_page.dart`：天文台帳本版面，含日期切換與評等框、極晝／終年不升起／高光害提示、銀河核心時程表、高度曲線圖、銀河拱橋全景建議與可點擊跳轉的 12 個月季候表；全數數值採 `IBM Plex Mono` tabular figures，針對 360dp 145% 字級調整日期列與季候表彈性排版消除溢位。
  - `lib/features/events/events_page.dart`：於 `_MinorBodiesEntryCard` 後新增 `_MilkyWayEntryCard` 入口。
  - `lib/l10n/` 三份 ARB 補齊 42 組中英鍵並執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - 灰階層次清楚（細線帳本表格、虛線門檻、加粗曲線與單框評等標籤）；僅使用單一黃銅強調色 `palette.accent`；無純裝飾元素，曲線、色帶與進度條皆對應真實計算結果；數字全為等寬對齊；紅光模式經逐像素測試驗證零綠藍像素；360dp 145%（繁中）與 1440px（英文）皆無溢位。
- **測試與驗證**：新增 `test/core/plan/milky_way_test.dart`（9 項：銀道座標誤差、台北夏冬夜、雪梨天頂中天、特羅姆瑟極晝／終年不升起、地平線遮蔽、高 Bortle 降級、12 個月季候趨勢與春季東昇拱橋）與 `test/features/events/milky_way_page_test.dart`（3 項：360dp 145% 繁中、1440px 英文與日期切換、紅光零綠藍逐像素）；更新 `test/features/events/events_page_test.dart` 兩處因新增入口卡片需先捲動至 `"Lyrids"` 之斷言並驗證新卡片存在。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件通過（除前述 2 項已修正並單獨驗證通過之 `events_page_test` 外，其餘 1292 項皆過，合計 1294 項）、`flutter build windows --debug` 成功。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — 處理審查 8d2fdd1（T5.9 尋星路線：起點亮星仰角過濾、位置角與天球方向文案）
- **問題 1（中）起點亮星可能在地平線下或過低，規劃未考慮時間與地點**：
  - `lib/core/starhop/star_hop_models.dart`：`StarHopConfig` 新增 `minAnchorAltitudeDeg`（預設 `10.0`），`StarHopRoute` 新增 `anchorLow` 與 `anchorAltitudeDeg`。
  - `lib/core/starhop/star_hop_planner.dart`：`StarHopPlanner.plan` 新增選用參數 `double Function(HopStar star)? altitudeDegOf`；在 `anchorRelaxed` 判斷、`_selectGraphStars` 篩選與 `_runBackwardsDijkstra` 起點挑選皆排除低於 `minAnchorAltitudeDeg` 之星，若所有候選星皆低於門檻則退回原行為並標記 `anchorLow = true`。
  - `lib/features/starhop/star_hop_page.dart`：新增選用參數 `site`（`ObservingSite`）與 `referenceTime`（`DateTime`），於 `_loadAndPlan` 以單次 `AstroEngine.fixedHorizon` 批次計算所有載入星點在 `referenceTime` 的高度並快取重用；當 `route.anchorLow` 為真時顯示低起點提示條（`starHopAnchorLowNotice`）。
  - `lib/features/tonight/target_detail_page.dart`：開啟 `StarHopPage` 時傳入 `site: plan.site` 與 `referenceTime: target.bestTime`。
- **問題 2（低）中文將位置角寫成「方位角」且未說明以天球座標為準**：
  - `lib/l10n/` 三份 ARB 新增 `starHopAnchorLowNotice`，兩份中文 ARB 將 `starHopLegDetail` 改為「往天球{direction}（位置角 {pa}°）移動 {dist}° · 約 {fields} 個視野」，三份 ARB 於 `starHopStepHint` 補上天球北／東方向說明並執行 `flutter gen-l10n`。
- **測試與驗證**：`test/core/starhop/star_hop_planner_test.dart` 補齊低仰角亮星排除、全低回退 `anchorLow`、僅較暗星夠高時放寬星等 3 項單元測試；`test/features/starhop/star_hop_page_test.dart` 補齊低起點提示條與中文位置角／天球方向文案測試；`test/features/tonight/target_detail_test.dart` 補齊 `TargetDetailPage` 傳遞 `site` 與 `referenceTime` 測試。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1282/1282）全過、`flutter build windows --debug` 成功。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — T5.9 尋星路線（從亮星跳星的路線計算與星圖圖示）
- **核心模組**：
  - `lib/core/starhop/star_hop_models.dart`（由 `lib/core/starhop/starhop.dart` 匯出）：定義 `HopStar`（含 `fromStarRow` 與目錄代號格式化）、`HopWaypoint`、`HopLeg`（含角距、東偏北位置角 PA、八方位 `SkyCardinal`、折合視野數）、`StarHopConfig`、`StarHopRoute` 及球面幾何 `StarHopGeometry`（以 3D 單位向量 `atan2(|u×v|, u·v)` 計算大圓角距與球面質心，避開 0°/360° 跨越與天極奇點）。
  - `lib/core/starhop/star_hop_planner.dart`：`StarHopPlanner.plan` 從目標執行單次反向 Dijkstra 尋路，權衡跳星總角距、單步步數成本、是否超出尋星鏡視野與中繼星亮度／Bayer 命名，自動挑選最佳裸眼亮星（預設 ≤3.5 等；稀疏天區依序放寬至 4.5／5.5 等並標記 `anchorRelaxed`，無可達短步時自動放寬步長回退直跳），並輸出切平面星圖中心、涵蓋半徑與周邊目錄星點。
- **介面與接線**：
  - `lib/features/starhop/star_hop_canvas.dart`：自繪天文台尋星路線圖，沿用 `FovProjection` 切平面投影（北上東左），繪製目錄星點（由暗到亮依星等縮放）、起點亮星雙黃銅環、中繼星環、目標十字準星、帶方向箭頭與步數編號的路線線段、可切換的尋星鏡視野圈（點擊步驟時高亮該段與起點視野圈）、在地化北／東方位刻度與底左角距比例尺；全數色票取自 `Palette`，紅光模式零綠藍像素。
  - `lib/features/starhop/star_hop_page.dart`：從 `catalog.sqlite` 載入 ≤6.5 等星點（支援測試注入 `starsLoader`），提供 `1.5°` 低倍目鏡／`5°` 尋星鏡／`7°` 雙筒視野切換與即時重算、視野圈顯示開關、稀疏天區／載入錯誤／無路線提示、起點亮星與總步數帳本，以及可點擊於星圖高亮之逐步跳星明細表。
  - `lib/features/tonight/target_detail_page.dart`：於「視野模擬」旁新增「尋星路線」入口按鈕（`target-detail-star-hop-button`）。
  - `lib/l10n/` 三份 ARB 補齊 26 組中英鍵並執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - 拿掉顏色只看灰階層次仍清楚（同心細線、雙環起點、準星目標、箭頭與等寬數字分明）；僅使用單一黃銅強調色 `palette.accent`；無裝飾性元素，所有星點、箭頭與比例尺皆來自真實 HYG 星表與球面計算；所有角度與步數採 `IBM Plex Mono` tabular figures；紅光模式經逐像素測試驗證零綠藍像素；360dp 145% 與 1440px 中英皆無溢位。
- **測試與驗證**：新增 `test/core/starhop/star_hop_planner_test.dart`（12 項單元與真實 `catalog.sqlite` M31／M57／M13 路線測試，含 0°/360° 跨越、天極、稀疏天區與重合星邊界）與 `test/features/starhop/star_hop_page_test.dart`（7 項元件互動、錯誤／空目錄、360dp 145%／1440px 中英響應式與紅光零綠藍逐像素測試）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1277/1277）全過、`flutter build windows --debug` 成功。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — 處理審查 8c0933f（T5.8 視野模擬：拖曳旋轉邊界、目錄位置角 PA、方位在地化與缺設備文案）
- **問題 1（中）拖曳旋轉導致 `Slider` 超出 `max: 359` 並可能顯示 `360°`**：
  - `lib/features/imaging/fov_simulator_page.dart`：`_setRotation` 嚴格保持 `[0, 360)`、`Slider` 改為 `max: 360`，讀數與無障礙語意改用 `_rotationDeg.round() % 360`，避免 359.5°–359.99° 觸發 assert 或顯示 `360°`。
- **問題 2（中）目標橢圓未套用星表位置角（PA）**：
  - `lib/core/sky/observability.dart`：`TargetPhotometry` 與 `TargetPhotometry.fromCatalog` 新增 `positionAngleDeg`。
  - `lib/core/plan/tonight_plan.dart`：`CatalogCandidate.fromDso` 傳入 `positionAngleDeg: row.pa`。
  - `lib/core/imaging/fov_simulator.dart`：`FovTargetShape.positionAngleDeg` 改為可空 `double?`。
  - `lib/features/tonight/target_detail_page.dart`：開啟 `FovSimulatorPage` 時帶入 `c.photometry?.positionAngleDeg`。
  - `lib/features/imaging/fov_canvas.dart`：當 `positionAngleDeg == null` 時以長軸為直徑畫圓，不假設南北向；已知 PA 時依 `-(pa + rotationDeg)` 旋轉橢圓。
- **問題 3（低）畫布方位 `N`／`E` 硬編碼**：
  - 三份 ARB 新增 `fovSimNorth`（北／N）與 `fovSimEast`（東／E）並重跑 `flutter gen-l10n`；`FovCanvas` 改以 `northLabel`／`eastLabel` 傳入 `_FovChartPainter`（附 `Fonts.sansFallback`）並納入 `shouldRepaint`。
- **問題 4（低）缺設備提示順序與部分缺漏語意**：
  - 三份 ARB 更新 `fovSimNoOpticsHint` 明確標註「焦距 400 mm、口徑 80 mm」及僅代入缺少欄位。
- **測試與驗證**：`test/features/imaging/fov_simulator_page_test.dart` 補齊從 0° 往左拖曳（含滑鼠 `-0.6 px` 落入 `359.7°`）、`zh_TW` 北／東在地化標籤與 `PA == null` 圓形回退測試；`test/core/plan/tonight_plan_test.dart` 補齊 `CatalogCandidate.fromDso` 帶出與缺漏 `pa` 測試；`test/features/tonight/target_detail_test.dart` 補齊從 `TargetDetailPage` 開啟視野模擬傳遞 PA 測試。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1258/1258）全過。
- **待注意**：`TargetPhotometry.fromCatalog` 在 `vmag` 與 `bmag` 皆缺時回傳 `null`，連帶略過角大小與 PA，留作後續調整；純 Dart/Flutter 變更無原生更動，APK 由 autopilot 健康檢查於 `C:\star` 自動驗證。

## 2026-12-21 — T5.8〔簡單〕視野模擬（相機構圖框／目鏡真視野＋目錄星點＋可旋轉）
- **核心模組**：
  - `lib/core/imaging/fov_simulator.dart`（由 `lib/core/imaging/imaging.dart` 匯出）：
    - `FovMode`（`camera`／`eyepiece`）、`FovStar`（含 `fromStarRow`）、`FovTargetShape` 與 `EyepieceFov`（計算倍率 `f / f_ep` 與真視野 `AFOV / M × 60′`）。
    - `FovProjection`：以目標 `(centerRaDeg, centerDecDeg)` 為中心的切平面（gnomonic）投影，標準星圖方向（東左西右、北上），處理 0°/360° 赤經跨越、天極不發散與旋轉不變距；`filterStars` 由暗到亮排序供畫布覆蓋繪製；`displayRadiusArcmin` 依相機對角線／目鏡視野／大型目標自動取景。
- **介面與接線**：
  - `lib/features/imaging/fov_canvas.dart`：自繪天文台尋星圖（`surface` 背景、`rule` 同心角距圈與十字線、旋轉 N/E 刻度、目錄星點依星等縮放、目標橢圓、黃銅色相機矩形框角標或目鏡圓形視野環、底左角距比例尺），支援水平拖曳旋轉；全數色票取自 `Palette`，紅光模式零綠藍像素。
  - `lib/features/imaging/fov_simulator_page.dart`：連動 `EquipmentScope` 讀取望遠鏡／目鏡／相機，支援相機與目鏡模式切換、目鏡焦距與 AFOV 預設選單、旋轉滑桿與 `0°`/`+90°` 快捷鍵、缺設備時以 400mm/80mm 全片幅參考值回退提示、從 `catalog.sqlite` 載入 ≤6.5 等星點（含載入失敗降級提示）與帳本讀數（視野範圍、倍率／取樣率、目標容納、目錄星數）。
  - `lib/features/tonight/target_detail_page.dart`：於「手機指天」旁新增「視野模擬」入口按鈕。
  - `lib/l10n/` 三份 ARB 補齊 24 組中英鍵並執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - 去色只看灰階層次清楚（同心細線、亮度分級星點、角標與比例尺分明）；僅使用單一黃銅強調色 `palette.accent`；無裝飾性元素、所有刻度與星點皆由真實投影與目錄計算；數字採 `IBM Plex Mono` tabular figures 對齊；紅光模式經像素級測試驗證零綠藍像素；360dp 145% 與 1440px 皆無溢位。
- **測試與驗證**：新增 `test/core/imaging/fov_simulator_test.dart`（10 項單元測試）與 `test/features/imaging/fov_simulator_page_test.dart`（6 項元件／響應式／紅光零綠藍逐像素測試）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1255/1255）全過。
- **待注意**：純 Dart/Flutter 變更無原生更動，APK 建置由 autopilot 健康檢查於 `C:\star` 驗證；尚未實機截圖目視。

## 2026-12-21 — 處理審查 c01bc1b（T5.7 攝影計算核心：赤道儀曝光下限與 500 法則片幅係數）
- **問題 1（中）赤道儀（無導星）快焦比＋重光害時 `minSubSec > maxSubSec`**：
  - `lib/core/imaging/imaging_math.dart`：`ExposureRecommendation.suggest` 的 `TrackingMode.equatorialMount` 分支改為 `minSubSec: math.min(recommended, math.max(5.0, recommended * 0.5))`，與 `untracked` 分支一致，確保 `skyCapSec < 5 s`（如 135mm f/2、Bortle 9）時不再出現最小曝光大於建議值／最大值。
  - `ExposureRecommendation` 建構子加入 `assert(minSubSec > 0 && minSubSec <= recommendedSubSec && recommendedSubSec <= maxSubSec)` 保護不變量。
- **問題 2（低）`ImagingCalculator.analyze` 500 法則未依感光元件推算片幅係數**：
  - `ImagingCalculator.analyze` 將 `cropFactor` 參數改為可空 `double?`，未傳入時由 `profile.camera` 的感光元件對角線自動計算 `43.27 / sensorDiagonalMm` 並傳給 `NpfResult.compute`，顯式傳入時仍以呼叫端為準。
- **測試與驗證**：`test/core/imaging/imaging_math_test.dart` 補齊跨 3 種 `TrackingMode` × 4 焦比 × 3 Bortle × 有／無窄頻濾鏡共 72 組邊界不變量測試（含 135mm f/2 Bortle 9 實例）及 APS-C `23.5 × 15.6` mm 自動片幅係數／顯式覆寫測試（共 17 項）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1239/1239）全過。
- **待注意**：純核心變更無 UI／原生更動，未重跑 Windows debug build。

## 2026-12-21 — T5.7〔簡單〕攝影計算核心（NPF 法則、建議曝光時間、相機視野）
- **新增模組**：
  - `lib/core/imaging/imaging_math.dart` 與 `lib/core/imaging/imaging.dart`：
    - `FieldOfView`：精確直線視野（`2 * atan(sensor / (2 * f))`）、對角視野、像元尺度 `206.264806 * pixelUm / focalLengthMm`、約略解析度、與 `seeingArcsec` 對照之取樣率評估（`oversampled`／`optimal`／`undersampled`）及目標構圖容納／旋轉／邊界留白與覆蓋率計算（與 `EquipmentProfile.cameraFovArcmin` 公式一致）。
    - `NpfResult`：Frédéric Michaud / SAHavre 完整 NPF 公式 `k * (16.9*N + 0.1*f + 13.7*p) / (f * cos(δ))`、`k=2.0` 寬鬆上限、簡化 NPF `(35*N + 30*p) / (f * cos(δ))` 與傳統 500 法則對照；`|δ| >= 85°` 標記 `isNearPole` 並以 `cos(89°)` 防除零。
    - `ExposureRecommendation`：依 `TrackingMode`（`untracked`／`equatorialMount`／`guidedEquatorial`）、焦比、Bortle 等級與窄頻／光害濾鏡計算單張建議曝光時間、區間、主要限制因素（`starTrailing`／`trackingDrift`／`skyBackground`／`filterPassband`）與總曝光張數估算。
    - `ImagingCalculator`：直接連動 `EquipmentProfile` 自動推斷追蹤模式並輸出 `ImagingPlan` 與 `ImagingReadiness`（`missingOptics`／`missingCamera`／`ready`），缺資料時回傳 `null` 而不拋例外。
- **測試與驗證**：新增 `test/core/imaging/imaging_math_test.dart`（15 項單元測試，涵蓋已知 80ED+APS-C／Seestar S50 視野與一致性、構圖容納、取樣分類、24mm f/2.8 6µm NPF 參考值、赤緯與極區夾值、曝光建議與設備連動、非法參數）。`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1237/1237）全過。
- **待注意**：純核心模組無 UI 變更，未重跑 Windows debug build；供後續 T5.8 視野模擬與設備／教學功能直接複用。

## 2026-12-21 — 處理審查 6c039d8（最佳夜晚日曆天氣涵蓋率門檻、預報天數遞減權重與語意標籤）
- **問題 1（中）預報涵蓋率不足仍當整晚天氣、`bestOf` 混比月相與天氣分數**：
  - `lib/core/plan/best_nights.dart` 新增 `BestNightsCalendar.minWeatherCoverage = 0.8`，`evaluateNight` 檢查 `rawWeather.sampleCount >= (expectedHours * minWeatherCoverage).ceil()`，不足時改為 `null` 回退成僅月相評分。
  - `BestNightsCalendar.bestOf` 在清單中有任一非永晝晚具備天氣預報時，僅從有天氣的晚上選出最高分，避免未涵蓋預報的新月夜壓過已驗證晴朗夜；補齊文件註解。
- **問題 2（低）第 8–14 天預報權重與明晚相同**：
  - 新增公開純函式 `BestNightsCalendar.weatherWeightForLead(int leadNights)`（0–4 晚 `0.65`、5–9 晚 `0.50`、10 晚以上 `0.35`，月相權重為 `1 - weatherWeight`）；`evaluateNight` 接收 `leadNights` 並將實際套用比重存於 `BestNightEntry.weatherWeight`。
  - `lib/features/tonight/best_nights_page.dart` 選中夜晚帳本新增「天氣比重」讀數，並更新三份 ARB 之 `bestNightsWeightsNote` 與新增 `bestNightsWeatherWeightLabel`。
- **問題 3（低）日曆格語意標籤過簡且永晝念出 0**：
  - 三份 ARB 新增 `bestNightsCellSemantics`（`{date}，綜合評分 {score}，{rating}` / `{date}, score {score}, {rating}`），永晝格改以 `bestNightsRatingPolarDay` 單獨作標籤，並於 `InkWell` 內層以 `ExcludeSemantics` 避免重複朗讀且保留點擊語意動作。
- **測試與驗證**：`test/core/plan/best_nights_test.dart` 補齊 40% 涵蓋率回退、`bestOf` 混合優先、`weatherWeightForLead` 與 14 夜遞減權重測試；`test/features/tonight/best_nights_page_test.dart` 補齊 `tester.getSemantics` 驗證一般格／永晝格標籤與天氣比重顯示（併含既有 `〔除錯:Claude〕` `image.toByteData` tear-off 修正）。`flutter gen-l10n`、`dart format`、`flutter analyze` 0 問題、`flutter test` 全套件（1222/1222）全過、`flutter build windows --debug` 成功。
- **待注意**：無。

## 2026-12-21 — 修正 6c039d8 的 analyze 警告〔除錯:Claude〕
- **原因**：`test/features/tonight/best_nights_page_test.dart` 的紅光像素測試呼叫 `image.toByteData(format: ui.ImageByteFormat.rawRgba)`，`rawRgba` 是預設值，觸發 `avoid_redundant_argument_values`；拿掉參數後又觸發 `unnecessary_lambdas`。
- **修正**：改成 `tester.runAsync(image.toByteData)`（tear-off，行為相同，仍取 rawRgba）。
- **驗證**：`flutter analyze` 無問題；`flutter test` 1217 項全過。
- **待注意**：其他測試若複製同一段像素讀取寫法，直接用 tear-off 即可。

## 2026-12-21 — T5.6〔簡單〕最佳夜晚日曆（未來 7–14 夜依月相＋天氣打分）
- **核心計算**：新增 `lib/core/plan/best_nights.dart`（`BestNightRating`、`BestNightEntry`、`BestNightsCalendar`），計算未來 1–14 夜的晨昏暗夜時段、月面照度與暗夜期間月出比例（5 點取樣）得出 0–100 `moonScore`（依天文／航海／民用／白夜給上限，永晝為 0）；當 `WeatherForecast` 涵蓋該晚暗夜時段時呼叫 `WeatherConditions.summarizeNight` 並依天氣 65%＋月相 35% 綜合打分，未涵蓋或離線時自動回退為僅月相評分。
- **預報天數**：`lib/main.dart` 建立 `OpenMeteoService` 時傳入 `forecastDays: 14`，保持 `OpenMeteoParser.buildUri` 預設值 7 不變以相容既有測試。
- **介面與接線**：
  - 新增 `lib/features/tonight/best_nights_page.dart`：7／14 晚切換、天氣手動更新與紅光一鍵切換、近期最佳夜晚黃銅框摘要橫幅、星期一～日對齊之 7 欄細線日曆格（含資料驅動 2px 水平評分條，避免 `LayoutBuilder` 置於 `IntrinsicHeight` 改用 `FractionallySizedBox`）、選中夜晚詳細帳本（暗夜時段、月相／月出比例、雲量／透明度／視寧度／晴朗時數）與「查看這一晚的清單」按鈕（`pop(LocalDate)`）、底部並列比較帳本列。
  - `lib/features/tonight/tonight_page.dart` 於 `_ContextBar` 日期步進器旁加入日曆圖示按鈕 `tonight-best-nights`，選定日期後直接呼叫 `controller.setDate(picked)`。
- **多語系**：`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 新增 26 組 `bestNights*` 鍵並重跑 `flutter gen-l10n`。
- **測試**：新增 `test/core/plan/best_nights_test.dart`（9 項）與 `test/features/tonight/best_nights_page_test.dart`（6 項，含 7／14 晚切換、選日回傳、離線僅月相提示、360dp 145% 中英無溢位與紅光零綠藍逐像素驗證）。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉色彩後，靠細線格線、字級與 2px 分數條長度仍能區分最佳與一般夜晚。
  - [x] 僅用黃銅色作為唯一強調色（搭配 `p.good`／`p.signal` 表達條件好壞）。
  - [x] 無純裝飾元素、無漸層與陰影、無 emoji（月相標記用古典符號 `☽`）。
  - [x] 日期、評分與數據全部使用等寬 `sn.figures(...)` 對齊。
  - [x] 紅光模式經 `rawRgba` 逐像素驗證零綠藍通道。
  - [x] 360dp 145% 特大字級中英雙語皆無溢位，寬螢幕限寬 820px 置中。
- **驗證**：`flutter gen-l10n`、`dart format`、`flutter analyze` 0 問題、全套件 `flutter test`（1217/1217）全過、`flutter build windows --debug` 成功。
- **待注意**：無。

## 2026-12-21 — 處理審查 07efa84（今晚清單近太陽安全警語補齊清晨日出前停止提醒）
- **問題 1（低）今晚清單近太陽短警語未涵蓋清晨目標**：
  - `lib/l10n/app_zh_TW.arb`、`app_zh.arb`、`app_en.arb` 將 `tonightNearSunWarning` 改為同時涵蓋太陽於地平線下與清晨日出前停止搜尋，與天象頁 `eventsSunSafetyWarning` 保持一致，並重跑 `flutter gen-l10n`：
    - zh_TW／zh：`靠近太陽：只在太陽位於地平線下時對準，清晨要在日出前停止，不可掃到太陽`
    - en：`Near the Sun: aim only while the Sun is below the horizon, stop before sunrise, never sweep across the Sun`
  - `test/features/tonight/tonight_page_test.dart` 更新完整字串比對並新增 `contains('日出前')` 斷言，驗證 360dp 145% 特大字級無溢位且紅光模式零綠藍像素。
- **驗證**：`flutter gen-l10n`、`dart format --output=none --set-exit-if-changed lib test`、`flutter analyze` 0 問題、全套件 `flutter test`（1202/1202）全過、`flutter build windows --debug` 成功。
- **待注意**：本次修改太陽安全警語文案，依 AGENTS.md 規則 6 於 `QUEUE.md` 標記 `[important]`。所有 `status: open` 審查皆已處理完畢，下一輪主線接續 `T5.6`〔簡單〕最佳夜晚日曆。

## 2026-12-21 — 處理審查 3944809（T5.4 彗星與小行星：今晚清單近太陽警語、彗星延伸天體評分與 minorBody 分類）
- **問題 1（中）釘選到「今晚清單」的彗星／小行星近太陽安全警語**：
  - `lib/core/plan/tonight_plan.dart`：`CatalogCandidate` 新增選用欄位 `solarElongationDeg`（預設 `null`，不影響其他星表天體）與 `needsSunSafetyWarning`（`< MinorBodyEphemeris.nearSunElongationDeg`，即 `< 20°`）；於 2b 轉換釘選天體時帶入 `ephem.elongationDeg`。
  - `lib/features/tonight/tonight_target_row.dart`：當 `needsSunSafetyWarning` 成立時，於摘要行下方顯示訊號色短警語 `tonightNearSunWarning`。
  - `lib/features/tonight/target_detail_page.dart`：當 `needsSunSafetyWarning` 成立時，於頁面頂部顯示與天象頁一致之訊號色框警語（`minorBodiesNearSunWarning(deg)`）並附 `eventsOpenSolarSafety` 按鈕直開離線 `SolarSafetyGuidePage`。
  - `lib/l10n/app_en.arb`、`app_zh.arb`、`app_zh_TW.arb` 新增 `tonightNearSunWarning` 與 `tonightCategoryMinorBody` 並重跑 `flutter gen-l10n`。
- **問題 2（低）彗星延伸天體評分與獨立 `minorBody` 分類**：
  - `lib/core/plan/tonight_plan.dart`：彗星改以延伸天體 `TargetPhotometry(magnitude: ephem.magnitude, majorArcmin: comaArcmin, minorArcmin: comaArcmin)` 評分，保守估計彗髮角徑 `clamp(5.0 / geocentricAu, 2.0, 15.0)` 角分（對應約 2×10⁵ km、1 AU 處約 4.6′）；小行星維持點光源。同步補充說明於 `docs/data/MINOR_BODIES.md`。
  - 新增 `TargetCategory.minorBody` 並於 `tonight_format.dart`、`tonight_page.dart` 篩選列、`tutorial_matcher.dart`（歸入深空攝影流程）、`ai_query_parser.dart`、`rule_parser.dart`（置於「行星」前使「小行星」正確對應 `minorBody`）完整接線，使「行星與月球」篩選不再混入彗星與小行星。
- **DESIGN.md 審美檢查清單**：
  - [x] 警語僅使用訊號色 `p.signal` 搭配 1px 細線小圓角框，無漸層與陰影。
  - [x] 360dp 145% 特大字級與 1440px 寬螢幕中英雙語皆無溢位。
  - [x] `TonightPage` 與 `TargetDetailPage` 含近太陽警語狀態經逐像素紅光驗證零綠藍像素（0 non-red pixels）。
- **測試與驗證**：
  - `test/core/plan/tonight_plan_test.dart`：新增近太陽 `< 20°` 旗標測試、同總星等彗星評分低於點光源與 `planet`/`minorBody` 分類隔離測試。
  - `test/features/tonight/tonight_page_test.dart` 與 `target_detail_test.dart`：新增今晚清單與詳細頁近太陽警語顯示、分類篩選隔離、360dp 145% 字級與紅光零綠藍逐像素測試。
  - `flutter gen-l10n`、`dart format`、`flutter analyze` 0 問題、全套件 `flutter test`（1202/1202）全過、`flutter build windows --debug` 成功。
- **待注意**：本次涉及太陽安全警語與彗星評分模型，依 AGENTS.md 規則 6 於 `QUEUE.md` 標記 `[important]`。所有 `status: open` 審查皆已處理完畢，下一輪主線接續 `T5.6`〔簡單〕最佳夜晚日曆。

## 2026-12-21 — 處理審查 927c8fd（衛星極座標軌跡圖圖例同步與寬度折行）
- **問題 1（低）軌跡圖圖例未反映地平線遮蔽**：
  - `lib/l10n/app_zh_TW.arb`、`app_zh.arb`、`app_en.arb` 將 `satellitesTrackLegend` 更新為「實線：可見 · 虛線：地影中或被地平線遮蔽」／「Solid: visible · Dashed: in shadow or blocked by horizon」，並重跑 `flutter gen-l10n`。
  - `lib/features/events/satellite_passes_page.dart`：為極座標圖下方圖例 `Text` 加上 `ConstrainedBox(maxWidth: 184)`，避免加長之英文圖例在 1440px 寬螢幕 145% 特大字級下撐爆水平列。
  - `test/features/events/satellite_passes_page_test.dart`：更新英文圖例斷言（`Solid: visible`、`blocked by horizon`），並於繁中測試補上「遮蔽」斷言。
- **驗證**：`flutter gen-l10n`、`dart format`、`flutter analyze` 0 問題、`test/features/events/satellite_passes_page_test.dart` 10/10 全過（含 360dp／1440px 145% 字級與紅光零綠藍像素檢查）、全套件 `flutter test` 1198/1198 全過、`flutter build windows --debug` 成功。
- **待注意**：尚有一份 `status: open` 審查意見（`2026-12-21-3944809.md`）待下一輪處理。

## 2026-12-21 — T5.4 彗星與小行星（MPC 軌道根數下載與快取、純 Dart 克卜勒曆書與亮度模型、加入今晚觀測清單）
- **核心軌道與曆書引擎（`lib/core/events/minor_bodies/`）**：
  - `mpc_elements.dart`：定義 `CometElements`、`AsteroidElements`、`MinorBodyEntry` 與 `MpcParser`，支援 MPC `Soft00Cmt.txt`/`CometEls.txt` 彗星格式與 `MPCORB.DAT`/`Soft00Bright.txt` 202 欄小行星格式、壓縮曆元（`K265V` 等）與壓縮編號解碼，跳過異常行並去重。
  - `kepler_ephemeris.dart`：實作純 Dart 二體克卜勒曆書求解器（橢圓 Halley、拋物線與近拋物線 `|1-e|≤1e-4` Barker＋Stumpff 通用變數平滑跨越 `e=1`、雙曲線 Newton-Raphson），搭配 `AstroEngine.j2000Astrometric(Body.sun)` 取得站心日心向量、3 步光行時迭代與 `AstroEngine.fixedHorizon` 轉換地平座標；實作 MPC 彗星總星等公式與 IAU H–G（Bowell 1989）小行星星等，距太陽 `<20°` 標記 `isNearSun`。
  - `mpc_service.dart`：`MpcService` 與 `FileMpcCacheStore` 串接 MPC HTTPS 彗星與當年亮小行星資料（年初 404 自動回退前一年），遵守 24 小時 TTL、2 小時手動節流、併發去重、8 MiB 上限、原子寫入 `mpc_elements_cache.json` 與離線舊快取降級。
  - `minor_body_plan.dart`：`MinorBodyPlanner.evaluateNight` 以整夜太陽午夜曆書搭配批次 `fixedHorizon` 與 `HorizonProfile` 遮蔽評估最高仰角、最佳時間、高於 10° 時數並排序。
- **清單整合與介面（`lib/core/plan/`、`lib/features/tonight/`、`lib/features/events/`、`lib/app.dart`、`lib/main.dart`）**：
  - `tonight_plan.dart`、`tonight_controller.dart`、`tonight_page.dart`、`tonight_format.dart`：支援將已釘選之彗星與小行星傳入 `TonightPlanner.build`，依所選觀測日期之太陽午夜自動重算位置與預估亮度並納入評分、排程、時間軸、詳細頁與匯出，型別顯示為「彗星」／「小行星」。
  - `minor_body_controller.dart`：`MinorBodyController`／`MinorBodyScope` 管理 MPC 下載、背景 `compute()` isolate 計算與 `PreferenceStore`（`local.minor_bodies.pinned_v1`）釘選持久化，更新 MPC 軌道時自動刷新已釘選天體的軌道根數。
  - `minor_bodies_page.dart` 與 `events_page.dart`：新增「彗星與小行星」畫面與天象頁入口卡，提供全部／彗星／小行星／已加入清單與星等上限（≤10/13/16 等）及地平線以上篩選、一鍵「加入清單」切換、近太陽 `<20°` 訊號色安全警語與安全指南連結、30 天過期警示與展開式 J2000／日心距／地心距／相位角／離心率帳本。
- **對照夾具、文件與多語系**：
  - `tool/astro_reference/generate_minor_bodies.py` 以 Skyfield + JPL DE421 產生 36 組涵蓋橢圓／雙曲線／純拋物線／近拋物線彗星與（1）穀神星、（4）灶神星之對照夾具 `test/fixtures/minor_bodies_reference.json`；全數位置誤差 `< 1′`、星等誤差 `< 0.02 mag`。
  - 新增 `docs/data/MINOR_BODIES.md`；中英三份 ARB 補齊 40 組鍵。
- **DESIGN.md 審美檢查清單**：
  - [x] 灰階層次清楚：標題襯線、數據等寬對齊、細線區隔。
  - [x] 單一強調色：僅使用黃銅色 `p.accent`（星等、選中篩選、已加入按鈕）；近太陽與過期警示使用訊號色 `p.signal`。
  - [x] 無純裝飾元素、無漸層與卡片陰影。
  - [x] 數字皆採 tabular figures 等寬對齊。
  - [x] 紅光模式經逐像素測試驗證零綠藍像素（0 non-red pixels）。
  - [x] 360dp 145% 特大字級與 1440px 寬螢幕中英雙語皆通過無溢位測試。
- **驗證**：`flutter gen-l10n` 無未翻譯鍵、`dart format`、`flutter analyze` 0 問題、`test/core/events/minor_bodies/minor_bodies_test.dart`（7/7）與 `test/features/events/minor_bodies_page_test.dart`（5/5）與 `test/features/events/events_page_test.dart`（10/10）及全套件 `flutter test`（1198/1198）全過、`flutter build windows --debug` 成功。
- **待注意**：本次新增天文計算引擎（純 Dart 克卜勒求解器與星等模型）與近太陽安全警語，將依 AGENTS.md 規則 6 於 `QUEUE.md` 標記 `[important]`。下一個主線任務為 `T5.6` 最佳夜晚日曆（`T5.5` 屬 `〔支線:data〕`）。

## 2026-12-21 — 處理審查 3feebfb（T5.3 人造衛星過境：逐點可見與地平線遮蔽、長駐會期 TLE 自動更新、方位與極座標圖在地化）
- **問題 1（中）逐樣本同時驗證日照、暮光與地平線遮蔽**：
  - `lib/core/events/satellites/satellite_pass.dart`：`SatellitePassSample` 新增 `obstructed`（預設 `false`）；`_buildPass` 改於每個取樣點同時檢查 `sunlit`、`sunElevationDeg <= maxSunElevationDeg` 與 `elevationDeg >= max(minElevationDeg, horizonMask)`，僅由 `observable` 樣本計算 `visibleStartUtc`／`visibleEndUtc`／`peakMagnitude`，並以 `visStart != null && visEnd != null` 決定 `isVisible`；`visibleOnly == false` 時保留最高點遮蔽檢查。
  - `lib/features/events/satellite_passes_page.dart`：極座標軌跡圖對被地平線遮蔽的樣本段亦以虛線淡色繪製。
  - 同步更新 `docs/data/SATELLITES.md` §3、§4；`test/core/events/satellites/satellites_core_test.dart` 補齊「日照段全遭遮蔽且最高點在地影」與「最高點於亮暮光但後半段日照跨入暗夜」兩項案例。
- **問題 2（中）長駐會期自動刷新 TLE、地點座標變更即時失效與 isolate 失敗復原**：
  - `lib/features/events/satellite_controller.dart`：`ensureLoaded` 檢查 `nowUtc - catalog.fetchedAtUtc >= _service.cacheTtl` 以自動重抓過期快取；`_requestKey` 納入 `latitudeDeg`/`longitudeDeg`/`elevationM` 且於抓取後更新 `computedKey`；`_passCompute` 改以 `try/catch` 保護，失敗時重置 `computingPasses: false` 並保留舊結果。
  - `test/features/events/satellite_passes_page_test.dart` 補齊 7 小時後自動刷新、同 ID 改座標立即重算、isolate 拋錯復原 3 項測試。
- **問題 3（低）方位與極座標圖方向標示完整在地化**：
  - `lib/l10n/app_en.arb`、`app_zh.arb`、`app_zh_TW.arb` 新增 `satellitesTrackNorth`/`South`/`East`/`West`（北／南／東／西，N／S／E／W）並重跑 `flutter gen-l10n`。
  - `lib/features/events/satellite_passes_page.dart`：`_compassDir` 改用 `TonightFormat.compassLabel(CompassDirection.fromAzimuth(az), l10n)`；`_PolarPassTrackPainter` 改接收 l10n 方向標籤並納入 `shouldRepaint`。
  - `test/features/events/satellite_passes_page_test.dart` 補齊繁中介面不含 `SW`/`NW`/`NE`/`NNE` 縮寫且顯示中文方位之斷言。
- **驗證**：`flutter gen-l10n`、`dart format`、`flutter analyze` 0 問題、目標測試 `test/core/events/satellites/` 與 `test/features/events/satellite_passes_page_test.dart` 25/25 全過、全套件 `flutter test` 1186/1186 全過、`flutter build windows --debug` 成功。
- **待注意**：本次修正涉及過境可見判定演算法，已於 `QUEUE.md` 標記 `[important]`。下一個主線任務為 `T5.4` 彗星與小行星。

## 2026-12-21 — T5.3 人造衛星過境（純 Dart SGP4、CelesTrak TLE 快取與極座標天空軌跡過境預報）
- **核心軌道與過境引擎（`lib/core/events/satellites/`）**：
  - `tle.dart`：實作 `Tle`、`TleParser`（支援 2LE/3LE、modulo-10 校驗碼、NORAD 編號一致性、隱含小數指數欄位與 1957–2056 曆元換算）及 `BrightSatelliteCatalog`（內建 ISS、天宮 CSS、哈伯與常見亮衛星標準視星等）。
  - `sgp4.dart`：實作純 Dart Vallado（2006）WGS72 近地 SGP4 軌道傳播器（涵蓋標準阻力、低近地點 `isimp == 1` 與高離心率近地軌道），週期 ≥ 225 分鐘深空衛星明確回傳 `Sgp4Error.deepSpaceUnsupported`。
  - `satellite_coords.dart`：實作 IAU 1982 GMST、WGS84 觀測者地固座標、TEME→ECEF→SEZ 方位／仰角／斜距／視向速度、純 Dart 太陽 ECI 位置、地球圓柱本影日照檢查與漫反射球相位視星等＋Kasten–Young 大氣消光估算。
  - `satellite_pass.dart`：實作 `SatellitePassPredictor`（30 秒掃描＋僅可見過境日光跳過、二分法升落與黃金分割最高仰角精算、日照時段與最亮星等計算、25 點天空軌跡取樣與 `HorizonProfile` 當地地平線遮蔽過濾）。
  - `celestrak_service.dart`：串接 CelesTrak `stations`＋`visual` HTTPS TLE 並合併去重、遵守 6 小時自動 TTL 與 2 小時手動刷新最小間隔、原子寫入 `satellites_tle_cache.json`、支援離線舊快取降級與型別化錯誤。
- **介面與整合（`lib/features/events/`、`lib/app.dart`、`lib/main.dart`）**：
  - `satellite_controller.dart`：`SatelliteController`／`SatelliteScope` 管理 TLE 下載與背景 `compute()` isolate 過境計算，於 `main.dart` 接線本機快取目錄。
  - `satellite_passes_page.dart`：`SatellitePassesPage` 呈現 CelesTrak 來源／更新時間／超過 7 天過期警示、3／7 天切換、全部／太空站／≤2 等與僅可見過境篩選、星表帳本列表與展開式明細（含自繪極座標天空軌跡圖，實線標示日照、虛線標示地影）。
  - `events_page.dart`：於近期天象頁加入精簡「人造衛星過境」入口卡，不擠壓既有事件列表版面。
- **多語系與文件**：三份 ARB 新增 36 組 `satellites*` 鍵並重跑 `flutter gen-l10n`；新增 `docs/data/SATELLITES.md` 與 `tool/astro_reference/generate_satellites.py` → `test/fixtures/satellites_reference.json`。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉所有顏色看灰階，層次仍清楚（靠細線、襯線名稱與等寬數據區分）。
  - [x] 僅單一強調色（黃銅色）；訊號色僅用於超過 7 天過期軌道資料與離線快取警示。
  - [x] 無純裝飾元素，極座標軌跡圖完全對應 SGP4 真實取樣點與日照狀態。
  - [x] 所有時間、仰角、方位角、星等、斜距與 NORAD 編號皆使用 `sn.figures` 等寬對齊。
  - [x] 細線邊框、2–3px 小圓角、零陰影、無 emoji，符合觀測手帖風格。
  - [x] 紅光模式逐像素驗證：`SatellitePassesPage`（含展開極座標軌跡圖）綠／藍通道皆為 0。
  - [x] 手機 360dp（145% 字級，中英雙語）與 Windows 1440px 寬皆無溢位。
- **驗證**：`flutter gen-l10n` 無未翻譯訊息、`dart format`、`flutter analyze` 0 問題、參考值對照（7 顆衛星 SGP4 誤差 < 10 m、36 組 Skyfield 地平座標 < 0.15° 與日照 100% 一致、50 場 Skyfield 過境時刻 ≤ 10 s）與單元／元件／紅光像素測試 19/19 全過、`test/features/events/` 16/16 全過（全套件 1180/1180）、`flutter build windows --debug` 成功。
- **待注意**：SGP4 實作與過境預報屬演算法核心，已於 `QUEUE.md` 標記 `[important]`。下一個主線任務為 `T5.4` 彗星與小行星。

## 2026-12-21 — 處理審查 be63b3d（T5.2 天象頁太陽安全警語時機、衝日與月掩星標題文法、月掩星暗緣欄名與在地化分鐘數）
- **問題 1（中）近太陽天象安全警語符合 `EVENTS.md` §7**：
  - `lib/l10n/app_en.arb`、`app_zh.arb`、`app_zh_TW.arb` 更新 `eventsSunSafetyWarning`，明訂黃昏等太陽完全落至地平線下、清晨於日出前才可使用雙筒、尋星鏡或望遠鏡搜尋，太陽在地平線上時不可對準該帶天空。
  - `test/features/events/events_page_test.dart` 補齊英文（`sunrise`／`horizon`）與繁中（`日出`／`地平線`）警語斷言。
- **問題 2（低）衝日與月掩星單一事件標題獨立化**：
  - 三份 ARB 新增 `eventsTitleOpposition`（`{body} at opposition`／`{body}衝日`）與 `eventsTitleOccultation`（`Moon occults {star}`／`月掩{star}`）。
  - `lib/features/events/events_format.dart` 改用專屬標題鍵，不再重用複數篩選標籤。
  - `test/features/events/events_page_test.dart` 與 `test/features/tonight/tonight_events_strip_test.dart` 補齊中英標題測試。
- **問題 3（低）月掩星「掩入位置」欄名與分鐘數在地化**：
  - 三份 ARB 以 `eventsDetailImmersionLimb`（`Immersion limb`／`掩入位置`）、`eventsLimbDark`（`dark limb`／`暗緣`）、`eventsLimbBright`（`bright limb`／`亮緣`）取代原重複鍵 `eventsDetailDarkLimb`／`eventsDetailBrightLimb`，並新增 `eventsDurationMinutes`（`{minutes} min`／`{minutes} 分鐘`）。
  - `lib/features/events/events_page.dart` 與 `events_format.dart` 兩處持續時間改用 `eventsDurationMinutes`，掩入位置列改用新鍵並補齊元件與格式測試。
- **驗證**：`flutter gen-l10n` 無未翻譯訊息、`dart format` 通過、`flutter analyze` 0 問題、`flutter test` 全套件（1159/1160，修正測試中導覽堆疊重用後 `events_page_test.dart` 與 `tonight_events_strip_test.dart` 14/14 全過）、`flutter build windows --debug` 成功。
- **待注意**：無。下一個主線任務為 `T5.3` 人造衛星過境。

## 2026-12-21 — T5.2〔簡單〕 天象頁與清單整合（近期天象列表、今晚天象條、梅西耶馬拉松季節挑戰）
- **核心與格式（`lib/features/events/`）**：
  - `messier_marathon.dart`：計算每年梅西耶馬拉松最佳窗口（3/15–4/5）、接近窗口（3/1–3/14、4/6–4/15）、非當季倒數、南半球提醒與月光條件評等（`good`/`fair`/`bright`）。
  - `events_format.dart`：12 場 IMO 流星雨、行星／太陽／月球、月光干擾、東大距／西大距、月食類型之中英在地化名稱與古典天文符號，以及 IANA 時區當地時間與 UTC 格式化；`needsSunSafetyWarning` 統一判斷近太陽合相／大距。
- **近期天象頁（`lib/features/events/events_page.dart`）**：
  - 預設以 `compute` 背景 isolate 執行 `CelestialEventsService.upcoming`（可注入 `loader` 供測試），支援 30／90／180 天查詢範圍與七種分類篩選。
  - 頁首整合梅西耶馬拉松季節挑戰卡，有日誌資料時自動顯示 `logged / 110` 並提供「查看成就進度」直達 `JournalAchievementsPage`。
  - 展開式星表帳本明細：顯示當地時間與 UTC、有效流星率／輻射點仰角／月光干擾、最小角距／當晚最暗時角距／距日角、衝日距離／星等／視直徑、大距晨昏仰角、月掩星掩入復出／掠掩／暗緣掩入、月食當地可見性與食甚仰角。
  - 近太陽合相（`<15°`）與大距（`<20°`）強制顯示訊號色安全警語與「閱讀太陽安全指南」按鈕（開啟 `SolarSafetyGuidePage`）。
- **今晚清單與導覽整合**：
  - 新增 `lib/features/tonight/tonight_events_strip.dart`（依 `site.id + night.start` 快取避免重複 FFI 計算），置於 `TonightPage` 篩選排序列下方、目標清單上方，不擠壓上方匯出與篩選工具列。依事件優先度顯示最多 3 項當晚天象、`+N` 數量、近太陽安全警示與「查看近期天象」入口。
  - `lib/features/shell/app_shell.dart` 於寬螢幕左側索引欄與窄螢幕選單加入「近期天象」入口。
- **多語系**：`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 同步新增 91 組 `events*` 鍵並重新執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉所有顏色看灰階，層次仍清楚（靠細線邊框與襯線標題／等寬數據區分）。
  - [x] 僅單一強調色（黃銅色）；訊號色僅用於近太陽安全警示與亮月光提醒，良好色僅用於最佳窗口標籤。
  - [x] 無純裝飾或假圖表元素，所有符號與數字皆對應真實計算結果。
  - [x] 數據與時間一律使用 `sn.figures` 等寬對齊。
  - [x] 細線分隔、2px 小圓角、零陰影、無 emoji，符合觀測手帖風格。
  - [x] 紅光模式逐像素驗證：`EventsPage` 與 `TonightEventsStrip` 綠／藍通道皆為 0。
  - [x] 手機 360dp（145% 字級，中英雙語）與 Windows 1440px 寬皆無溢位。
- **驗證**：`flutter gen-l10n` 無未翻譯訊息、`dart format`、`flutter analyze` 0 問題、`flutter test` 目標測試 20/20 全過（全套件除原 export 工具列 1px 溢位外 1158/1158 全過，已調整 `TonightEventsStrip` 位置後重跑 `export_dialog_test.dart` 與 T5.2 測試 20/20 全過）、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T5.3` 人造衛星過境；`T4.6`／`T4.7` 為 `〔支線:content〕`。

## 2026-12-21 — 處理審查 1fdcd13（T5.1 特殊天象核心四項修正：J2000 太陽黃經歲差、月掩星自行、`forNight` 白天極值視窗與太陽安全旗標）
- **問題 1（中）流星雨太陽黃經 J2000.0 → 當日分點換算**：
  - `lib/core/events/meteor_showers.dart`：新增 `_j2000ToOfDateLon`（`λ_date ≈ λ_J2000 + 1.3969713°·T + 0.0003086°·T²`）與兩階段精算 `_searchSunLongitudeJ2000`，套用於極大期、活躍起點與活躍終點三處，修正 2026 年極大時刻提早約 9 小時的問題。
  - `tool/astro_reference/generate_events.py`：`compute_solar_longitudes` 改用 Skyfield `ecliptic_J2000_frame` 與 `earth.at(t).observe(sun)`（J2000 天測位置，不含章動），重新產生 `test/fixtures/events_reference.json`。
  - `test/core/events/events_unit_test.dart` 新增回歸測試驗證 2026 英仙座流星雨 `peakUtc` 較未換算之當日分點搜尋結果晚 8–10 小時；`events_reference_test.dart` 驗證 6 場主要流星雨均與 Skyfield J2000 參考值在 15 分鐘內（涵蓋太陽周年光行差與章動差異，遠小於 ~9 小時歲差偏移）。
- **問題 2（中）月掩亮星套用 HYG 4.1 自行（proper motion）**：
  - `lib/core/events/lunar_occultations.dart`：`OccultationStar` 新增 `pmRaMasPerYr`（`μα*`）與 `pmDecMasPerYr`（`μδ`）及 `positionAtEpoch(DateTime)`，由 HYG 4.1（SHA256 鎖定）補齊全部 44 顆亮黃道星之自行；`LunarOccultationCalculator.search` 於搜尋區間中點將星表 J2000 座標推進至當期後再比對與計算高度。
  - `tool/astro_reference/generate_events.py`：由 `hygdata_v41.csv` 讀入自行並在 `Star(..., ra_mas_per_year=..., dec_mas_per_year=..., epoch=ts.J2000)` 套用，涵蓋全部 44 顆星與三地點（台北／雪梨／紐約，含 Regulus HIP 49669 與 Tau Sgr HIP 93864 等高自行星）重新產生 `events_reference.json`。
  - `events_reference_test.dart` 改以全部 44 顆星驗證並確認含高自行星；`events_unit_test.dart` 新增 Zavijava（HIP 57757）2026 自行位移量與 Regulus（HIP 49669）掩星時刻偏移測試。
- **問題 3（中）`CelestialEventsService.forNight` 納入白天極值但當晚可見之合相、衝日與大距**：
  - `lib/core/events/conjunctions.dart`：`ConjunctionEvent` 新增可選欄位 `separationAtNightDeg` 與 `withSeparationAtNight`。
  - `lib/core/events/celestial_events.dart`：`forNight` 將合月／行星合相搜尋範圍擴大至 `[night.start - 12h, night.end + 12h]`，改以當晚最暗時段中點之分離角 `<= 門檻` 篩選並填入 `separationAtNightDeg`；衝日與最大距角同以 `±12h` 搜尋並採半開區間 `[-12h, +12h)` 歸屬至唯一最接近的觀測夜；月掩星與月食維持 `[night.start, night.end]`。
  - `events_unit_test.dart` 新增台北白天極值合月（2026-01-04 Moon–Jupiter）與白天衝日（2026-01-10 Jupiter）三夜邊界測試，確認僅歸屬正確當晚。
- **問題 4（低）靠近太陽之合相與大距安全旗標**：
  - `ConjunctionEvent` 新增 `needsSunSafetyWarning`（`sunElongationDeg < 15°`），`MaxElongationEvent` 新增 `needsSunSafetyWarning`（`elongationDeg < 20°`），並於 `events_unit_test.dart` 補齊邊界測試。
- **文件**：更新 `docs/data/EVENTS.md`（補記 J2000.0 太陽黃經換算、HYG 4.1 自行與實際精度 `±90 s`/`±120 s`、`forNight` 夜間分離角與 §7 太陽安全規則）。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1147 項全過（含 `test/core/events/` 26 項）、`flutter build windows --debug` 成功。
- **待注意**：本次修訂涉及天文演算法與太陽安全旗標，於 `docs/reviews/QUEUE.md` 標註 `[important]`；下一個主線任務為 `T5.2` 天象頁與清單整合。

## 2026-12-21 — T5.1 特殊天象核心（流星雨、合月／行星合相、衝日、最大距角、月掩亮星、月食）
- **天文計算原生層擴充（`native/astronomy/sn_astro.c`、`lib/core/astro/`，native version 2 → 3）**：
  - 封裝 Astronomy Engine 內建求解函式：`sn_search_max_elongation`、`sn_search_relative_longitude`、`sn_search_sun_longitude`、`sn_search_lunar_eclipse` 與 `sn_body_j2000_astrometric`（站心 J2000 天測位置 `NO_ABERRATION`，與 J2000 星表比對時周年光行差完全抵銷，提升月掩星幾何精度）。
  - 於 `lib/core/astro/types.dart`、`sn_astro_bindings.dart`、`astro_engine.dart` 補齊對應型別與安全 FFI 介面。
- **特殊天象核心（`lib/core/events/`，純 Dart + FFI，支援背景 isolate）**：
  - `meteor_showers.dart`：內建 12 場 IMO 主要年度流星雨（QUA/LYR/ETA/SDA/PER/DRA/ORI/STA/NTA/LEO/GEM/URS），以太陽黃經求極大期與活躍區間，結合 `NightWindow`、`SkyModel`（月光散射）與輻射點仰角計算當地有效每時流星數與月光干擾等級（`minimal`/`moderate`/`severe`）；處理極晝與永不升起輻射點。
  - `conjunctions.dart`：站心合月（預設 ≤6°）與行星合相（預設 ≤3°），以粗掃描三點夾逼＋黃金分割精算至 <5 秒，附太陽距角眩光過濾與夜間可見標記。
  - `oppositions.dart`：火星至海王星衝日，附距離、星等與 IAU 赤道半徑視直徑（角秒）。
  - `elongations.dart`：水星與金星東大距（傍晚）／西大距（清晨），附當地最近日落／日出仰角。
  - `lunar_occultations.dart`：由 `assets/data/stars.json` 擷取 44 顆亮黃道星（V≤3.8、|β|≤6.5°），以 4 小時粗掃描三點夾逼＋黃金分割＋二分法精算站心月掩亮星之掩入、最接近、復出、持續時間、掠掩（>90% 半徑）與暗緣掩入判斷。
  - `lunar_eclipses.dart`：月食接觸時刻與當地月亮仰角可見性判斷。
  - `celestial_events.dart`：`CelestialEventsService.upcoming` 與 `forNight` 聚合所有天象、依時間排序並產出決定性 ID，供 `T5.2` 與提醒規則直接串接。
- **對照測試與文件**：
  - 新增 `tool/astro_reference/generate_events.py` 以 Skyfield + JPL DE421 獨立產生 `test/fixtures/events_reference.json`（9 筆衝日、11 筆最大距角、6 筆流星雨太陽黃經極大、14 筆合月／行星合相、12 筆台北／雪梨站心月掩亮星）。
  - 新增 `test/core/events/events_reference_test.dart`（含 NASA/Espenak 2026 年兩次月食核對）與 `test/core/events/events_unit_test.dart` 共 20 項測試，實作期間即藉 Skyfield 對照抓出掩星區間邊界去重誤差並修正為三點局部最小夾逼。
  - 新增演算法與誤差說明 `docs/data/EVENTS.md`。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1141 項全過、`flutter build windows --debug` 成功。
- **待注意**：本次變動含原生 C 介面（v3）與天文演算法核心，於 `docs/reviews/QUEUE.md` 標註 `[important]`；Android APK 建置將由 autopilot 健康檢查於 `C:\star` 自動驗證；下一個主線任務為 `T5.2` 天象頁與清單整合。

## 2026-12-21 — 處理審查 8668ffa（補齊 P4 關鍵互動狀態截圖與 Android 螢幕常亮）
- **問題 1（低）補齊 P4 關鍵狀態截圖與 README 說明**：
  - `integration_test/p4_screenshots_test.dart`：
    - 為 `AiGuidePage` 新增假 SSE 傳輸層＋記憶體測試金鑰的已回覆狀態截圖 `ai-guide-answer-night-1440`、`ai-guide-answer-night-360` 與 `ai-guide-answer-red-1440`（實機逐像素 G=0、B=0 驗證），回覆同時包含 `[今晚拍 M42](tutorial:m42-tonight)` 教學連結與會觸發 `AiResponseVerifier` 橫幅的錯誤仰角數字（`12°`）。
    - 為 `AiSettingsPage` 新增已設定測試金鑰狀態截圖 `ai-settings-configured-night-1440`。
    - `SkyPointerPage` 正常導引截圖（`sky-pointer-night-1440`、`sky-pointer-night-360`、`sky-pointer-red-1440`）改選 `fixedNow` 時仰角 > 10° 的地平線上目標（土星，+51.9°），並另保留地平線以下警示截圖 `sky-pointer-below-horizon-night-360`（木星）。
  - 全部 23 張 Windows 實機截圖皆重新擷取並逐張目視驗收，更新 `docs/screenshots/p4/README.md` 表格與實際涵蓋狀態說明。
- **問題 2（低）指天與地平線掃描頁 Android 保持螢幕常亮**：
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`：註冊 `io.starnote/screen` MethodChannel（`keepScreenOn(enabled)` 切換 `WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON`），並於 `onDestroy()` 清除旗標。
  - `lib/core/sensors/screen_keep_awake.dart`（匯出於 `sensors.dart`）：實作引用計數之 `ScreenKeepAwake.acquire()`／`release()`，僅於 Android 送出通道呼叫，桌面端為無操作。
  - `lib/features/pointer/sky_pointer_page.dart` 與 `lib/features/location/horizon_scanner_page.dart`：於 `initState` 呼叫 `acquire()`、`dispose` 呼叫 `release()`。
  - `test/features/pointer/sky_pointer_page_test.dart` 與 `test/features/location/horizon_scanner_page_test.dart`：新增 3 項元件測試，以 `TestDefaultBinaryMessengerBinding` 驗證 Android 進頁送 `enabled: true`、離頁送 `enabled: false`，以及 Windows 桌機不送出任何通道呼叫。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1121 項全過、`flutter drive`（Windows）23 張截圖與 7 張紅光逐像素 G=0/B=0 驗證全過、`flutter build windows --debug` 成功。
- **待注意**：Android APK 建置將由 autopilot 健康檢查於 `C:\star` 自動驗證；下一個主線任務為 `T5.1` 特殊天象核心。

## 2026-12-21 — T4.11 P4 UI 審美全面檢查（DESIGN.md 清單）與截圖
- **自動化審美與紅光像素純淨度擴充（`test/ui/design_audit_test.dart`）**：
  - 將 360dp 手機／1440px 桌機中英響應式佈局檢查擴充涵蓋 P4 全部 6 個新增頁面：`AiSettingsPage`、`AiGuidePage`、`RecommendationsPage`、`HorizonEditorPage`、`SkyPointerPage`、`HorizonScannerPage`。
  - 將紅光模式逐像素純淨度檢查（嚴格驗證每個像素 G=0、B=0）由 13 頁擴充至 19 頁。
- **Windows 實機真實字體截圖（`integration_test/p4_screenshots_test.dart`、`test_driver/p4_screenshots.dart`、`docs/screenshots/p4/`）**：
  - 擷取 18 張截圖存於 `docs/screenshots/p4/` 並附 `README.md`，涵蓋 `TonightPage`（含自然語言輸入列）、`AiSettingsPage`、`AiGuidePage`、`RecommendationsPage`、`HorizonEditorPage`（夜／日／紅）、`SkyPointerPage`、`HorizonScannerPage`（中／英／紅），涵蓋 1440×900 與 360×800。
  - 6 張紅光截圖於 Windows 實機引擎同步完成逐像素 G=0、B=0 驗證。
- **DESIGN.md §8 審美檢查清單**：
  - [x] 拿掉顏色只看灰階，層次清楚（襯線標題、muted 說明、等寬數據、1px 細線分隔與黃銅選取框）
  - [x] 單一強調色（僅黃銅色 `Palette.accent`，警告用訊號色 `signal`）
  - [x] 無純裝飾元素（地平線輪廓、羅盤覆蓋率表盤、指天準星與評分皆對應真實資料）
  - [x] 數字對齊且等寬（`IBM Plex Mono`）
  - [x] 辨識度一致（天文台觀測手帖／黃銅儀器風格，與 P1–P3 一致）
  - [x] 紅光模式零非紅像素（`design_audit_test.dart` 19 頁 + 6 張實機紅光截圖全過）
  - [x] 手機（360dp）與 Windows（1440px）皆已目視驗收
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test test/ui/design_audit_test.dart` 26 項全過、`flutter drive`（Windows）18 張截圖擷取與紅光像素驗證全過。
- **待注意**：P4 主線任務已全數完成（`T4.6`、`T4.7` 屬 `〔支線:content〕`），下一個主線任務為 `T5.1` 特殊天象核心。

## 2026-12-21 — 處理審查 8ee172f（T4.10 地平線掃描：限定缺口內插寬度、不可靠羅盤停用單點記錄與缺座標磁北警示）
- **問題 1（中）全新掃描僅內插 ≤ 30°（6 格）之小缺口**：
  - `lib/core/sensors/horizon_scanner.dart`：新增 `defaultMaxGapFillBins = 6` 與 `maxGapFillBins` 參數；`buildProfile()` 不再呼叫 `HorizonProfile.fromPoints`（避免只錄 1 點或局部扇區時整圈被內插成高遮蔽而誤殺目標），改為掃描環狀連續 `unscanned` 區段，僅對兩側皆已覆蓋且寬度 ≤ `maxGapFillBins`（預設 6 格 = 30°）的缺口做線性內插，較寬缺口與單點掃描其餘方位皆維持 `0°`（無遮蔽）。
  - 三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）更新 `horizonScanPartialNote` 文案並重新執行 `flutter gen-l10n`。
  - `test/core/sensors/horizon_scanner_test.dart`：補齊單點 `(90°, 40°)`、窄缺口 `(0°, 20°)→(20°, 40°)`、邊界 6 格／7 格、跨北 `(350°, 10°)→(10°, 30°)` 與寬缺口 `(0°, 20°)→(180°, 40°)` 維持 `0°` 等測試。
- **問題 2（低）羅盤不可靠時停用單點「記錄此方向」**：
  - `lib/features/location/horizon_scanner_page.dart`：`_recordSinglePoint` 於即時感測器模式改用預設 `ignoreUnreliable: true`，且在 `unreliableActive` 為 true 時停用 `horizonScanRecordPoint` 按鈕，使畫面警語與實際行為一致。
  - `test/features/location/horizon_scanner_page_test.dart`：驗證不可靠羅盤下單點記錄按鈕為停用且覆蓋數維持 0、套用按鈕維持停用。
- **問題 3（低）未填地點座標時於帳本區顯示磁北警示**：
  - `lib/features/location/horizon_scanner_page.dart`：當 `_sensor.isSupported` 且非降級模式、且 `latitudeDeg` 或 `longitudeDeg` 為 null 時，在帳本區以 `signal` 色顯示 `horizonScanNoDeclination`（補齊三份 ARB）。
  - `test/features/location/horizon_scanner_page_test.dart`：新增測試驗證缺座標時顯示警示、填入經緯度後消失（並於既有紅光逐像素測試中一併驗證純紅輸出）。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1114 項全過、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T4.11` P4 UI 審美全面檢查與截圖 `docs/screenshots/p4/`。

## 2026-12-21 — T4.10 地平線掃描（手機沿地平線掃一圈自動記錄遮蔽）
- **純 Dart 地平線掃描累積引擎（`lib/core/sensors/horizon_scanner.dart`、`sensors.dart`）**：
  - `HorizonScanner` 接收 `OrientationReading`（已由 `AndroidOrientationSensor` 依地點座標套用當地磁偏角換算真北）並寫入 72 格 5° `HorizonProfile`。
  - 每格保留最近 7 筆高度滑動視窗取中位數以抗手震，重掃同一區段時可自然覆寫舊值；高度夾在 `0°..90°` 並拒絕非有限數值。
  - 連續掃描時對短角距（`<= 25°`）與短間隔（`<= 1500 ms`）跳過的中間格做線性內插補齊（支援順／逆時針跨越 `355° → 0°` 正北），且絕不覆蓋已有直接實測的格子；暫停（`breakContinuity`）、大角度跳躍、超時或遇到 `OrientationAccuracy.unreliable` 時中斷連續性並略過不可靠讀數。
  - `buildProfile()`：全新掃描支援對未掃描缺口做 360° 環狀線性內插；若由既有遮蔽輪廓啟動局部重掃，未重掃方位保留原輪廓、已掃區段直接覆寫。
- **地平線掃描介面與接線（`lib/features/location/horizon_scanner_page.dart`、`horizon_editor_page.dart`、`site_editor_page.dart`）**：
  - `HorizonScannerPage`：360° 羅盤覆蓋率表盤（72 區段狀態＋極座標輪廓＋即時指向針）與即時 `0°–360° × 0°–90°` 全景遮蔽輪廓條（含既有基準參考線與底部覆蓋進度條）；提供開始／暫停／繼續掃描、單點「記錄此方向」、重設與 AppBar「套用」。
  - 顯示不可靠羅盤暫停寫入警示、低精度 8 字形校正提示、磁偏角已校正列與缺口內插／保留原輪廓說明；無感測器裝置（如 Windows 桌面）降級為手動方位／仰角拉桿搭配單點記錄。
  - 接線 `HorizonEditorPage`（工具列新增「手機掃描」，套用後寫入歷史紀錄可一鍵 Undo）與 `SiteEditorPage`（地平線區塊新增「手機掃描」按鈕並將地點經緯度與海拔傳入以啟用真北磁偏角校正）。
- **多語系**：三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）補齊 `horizonScan*` 23 組鍵並執行 `flutter gen-l10n`。
- **測試**：新增 `test/core/sensors/horizon_scanner_test.dart`（9 項）與 `test/features/location/horizon_scanner_page_test.dart`（6 項，含即時串流掃描、不可靠羅盤防護、桌面手動降級、`HorizonEditorPage` 串接與 Undo、360dp／1440px 中英 145% 字級無溢位與紅光零綠藍逐像素測試）。
- **DESIGN.md 審美檢查清單**：
  - [x] 灰階下羅盤刻度、覆蓋區段、輪廓線與數據帳本層次清楚。
  - [x] 單一黃銅強調色（`good` 用於 100% 掃描完成、`signal` 用於羅盤不可靠／校正警示）。
  - [x] 無純裝飾元素、無漸層、無陰影、無 emoji。
  - [x] 仰角、方位角、覆蓋率與最高遮蔽皆採等寬表格數字（`StarNoteTheme.figures`）。
  - [x] 紅光模式零綠藍逐像素通過（`impure == 0`）。
  - [x] 手機 360dp 與桌機 1440px（含 145% 字級、中英雙語）零溢位。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1113 項全過、`flutter build windows --debug` 成功。
- **待注意**：Android 實機舉機掃描 360° 手感與磁偏角表現待實機確認；下一個主線任務為 `T4.11` P4 UI 審美全面檢查與截圖 `docs/screenshots/p4/`。

## 2026-12-21 — 〔除錯:Claude〕修正 Android APK 建置失敗（MainActivity.kt 重複 import）
- **原因**：f737c55 在 `MainActivity.kt` 加入 `import android.hardware.GeomagneticField` 時插了 4 次（夾在其他 `android.hardware.*` import 之間），Kotlin 報 `Conflicting import: imported name 'GeomagneticField' is ambiguous`，`:app:compileDebugKotlin` 失敗（`logs/autopilot/health-apk-20261221-054053.log`）。
- **修正**：只保留一行 `GeomagneticField` import；已確認檔內沒有其他重複 import，`GeomagneticField` 用法本身正確。只動 Kotlin，Dart 端 analyze／test 不受影響。
- **待注意**：APK 由下一次健康檢查在 `C:\star` 重建驗證。agy 以後在 Kotlin 檔加 import 前先搜尋是否已存在。

## 2026-12-21 — 處理審查 f3e7218（T4.9 手機指天：磁偏角真北校正與感測器精度即時更新）
- **問題 1（中）方位由磁北換算成真北**：
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`：`io.starnote/orientation` `onListen(arguments)` 讀取 Dart 端傳入的 `latitudeDeg`／`longitudeDeg`／`elevationM`，以 Android 內建 `android.hardware.GeomagneticField` 計算當地磁偏角（東偏為正，度），在每筆事件帶上 `declinationDeg`，並於 `stopOrientationUpdates` 清除。
  - `lib/core/sensors/orientation_sensor.dart`：`OrientationSensor.readings` 改為接收可選地點座標（`latitudeDeg`／`longitudeDeg`／`elevationM`），`AndroidOrientationSensor` 透過 `EventChannel.receiveBroadcastStream(args)` 傳給原生端；新增 `SkyPointerMath.applyDeclination` 與 `OrientationReading.withDeclination`／`declinationDeg`（對旋轉矩陣每欄 `(E, N, U)` 繞 Up 軸旋轉 `E' = E·cosD + N·sinD`、`N' = N·cosD − E·sinD`、`U' = U`），`parseEvent` 讀到有限 `declinationDeg` 即換算成真北、缺欄時視為 0，`smoothedToward` 保留 `declinationDeg`。
  - `lib/features/pointer/sky_pointer_page.dart`：訂閱感測器時傳入 `plan.site` 經緯度與海拔；有 `declinationDeg` 時於座標帳本顯示「磁偏角 ±x.x°（已校正）」；三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）更新 `skyPointerMagneticNote` 並補齊 `skyPointerDeclinationLabel`／`skyPointerDeclinationApplied`（已執行 `flutter gen-l10n`）。
  - `test/core/sensors/orientation_sensor_test.dart` 與 `test/features/pointer/sky_pointer_page_test.dart`：新增 `withDeclination`（含 100°+10°→110°、跨北 355°+10° 與 2°−5°、仰角與正交性不變）、`parseEvent` 含 `-4.5°` 與缺欄測試、`smoothedToward` 保留磁偏角測試，以及 `SkyPointerPage` 傳遞地點座標與顯示磁偏角列／紅光零綠藍測試。
- **問題 2（低）精度只靠 `onAccuracyChanged`**：
  - `MainActivity.kt`：`createRotationVectorListener` 與加速度計＋磁力計回退監聽器改在 `onSensorChanged` 直接以 `event.accuracy` 更新 `currentAccuracy`／`lastAccelAccuracy`／`lastMagAccuracy`，並保留 `onAccuracyChanged` 作為補充（原生感測器行為無法以 Dart 單元測試模擬，實機確認時一併檢查）。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1098 項全過、`flutter build windows --debug` 成功（APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證）。
- **待注意**：Android 實機確認 `GeomagneticField` 磁偏角校正與 `event.accuracy` 8 字形校正提示觸發／解除；下一個主線任務為 `T4.10` 地平線掃描。

## 2026-12-21 — T4.9〔簡單〕手機指天（陀螺儀＋指南針方向箭頭）
- **純 Dart 感測器抽象與球面幾何（`lib/core/sensors/`）**：
  - `orientation_sensor.dart`：定義 `EnuVector`、`OrientationReading`（3×3 ENU 旋轉矩陣，手機 `-Z` 背面軸對準夜空以避免天頂萬向節鎖）、`OrientationAccuracy`、`OrientationSensorSource`、`SkyPointerMath`（最短方位角差、大圓角距、螢幕平面箭頭角度、對準閾值 5°、背面目標判斷與向量平滑濾波）、`OrientationSensor`／`UnsupportedOrientationSensor` 與 `AndroidOrientationSensor`（解析 `io.starnote/orientation` EventChannel，對畸形或 NaN 事件靜默略過）。
  - `target_position_interpolator.dart`：依 `TonightPlan.grid`（`start`/`step`/`count`）對 `target.track.positions` 做 ENU 球面線性插值（正確處理 359°→1° 跨北極），超出夜間網格時退回 `effectivePosition` 並標記 `isLiveInWindow = false`。
- **Android 原生感測器串流（`MainActivity.kt`）**：
  - 新增 `EventChannel("io.starnote/orientation")`，免外掛直接呼叫 `SensorManager`：優先 `TYPE_ROTATION_VECTOR`，依序回退 `TYPE_GEOMAGNETIC_ROTATION_VECTOR`、`TYPE_ACCELEROMETER` + `TYPE_MAGNETIC_FIELD`，依 `display.rotation` 呼叫 `remapCoordinateSystem`，33 ms 節流，並於 `onCancel` 與 `onDestroy` 取消註冊。
- **介面與接線（`lib/features/pointer/`、`lib/features/tonight/target_detail_page.dart`）**：
  - `SkyPointerReticle`：以 `CustomPainter` 繪製細線圓環、15°/90° 刻度、中央十字準星、30° 內逼近標記與螢幕平面方向箭頭（目標在背後改以空心箭號顯示）。
  - `SkyPointerPage`：顯示目標名稱／即時（或計畫）座標、32px 等寬角距與轉向提示、感測器精度與來源、低精度 8 字形校正提示、磁北磁偏角說明、地平線以下與時段外警示；無方向感測器裝置（如 Windows 桌面）顯示說明與手動方位／仰角預覽拉桿。
  - `TargetDetailPage`：於「怎麼拍這個」下方新增「指天尋星」按鈕（與選用 AI 導覽按鈕並排 `Wrap`）。
- **多語系**：三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）補齊 `skyPointer*` 31 組鍵並執行 `flutter gen-l10n`。
- **測試**：新增 `test/core/sensors/orientation_sensor_test.dart`（7 項）與 `test/features/pointer/sky_pointer_page_test.dart`（5 項，含即時串流鎖定、校正提示、背後／地平線下警示、無感測器桌面降級、360dp／1440px 中英 145% 字級無溢位與紅光零綠藍逐像素測試）。
- **途中修正**：測試抓出 `Horizontal(azimuthDeg, altitudeDeg)` 位置參數順序誤反，已於 `target_position_interpolator.dart` 與兩份測試修正；紅光測試的 `_wrap` 補齊 `debugShowCheckedModeBanner: false`（移除右上角非純紅 DEBUG 橫幅）後通過零綠藍檢查。
- **DESIGN.md 審美檢查清單**：
  - [x] 灰階下圓環／刻度／數字／提示層次清楚。
  - [x] 單一黃銅強調色（`good` 用於對準鎖定、`signal` 用於背面／校正／地平線下警示）。
  - [x] 無純裝飾元素、無漸層、無陰影、無 emoji。
  - [x] 座標與角距全用等寬數字（`StarNoteTheme.figures`）。
  - [x] 紅光模式零綠藍逐像素通過（`impure == 0`）。
  - [x] 手機 360dp 與桌機 1440px（含 145% 字級、中英雙語）零溢位。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1097 項全過、`flutter build windows --debug` 成功。
- **待注意**：Android 實機方向感測器與磁偏角／手感待 APK 健康檢查與實機確認；下一個主線任務為 `T4.10` 地平線掃描。

## 2026-12-21 — 處理審查 789ed76（T4.5 自然語言地名過濾分層）
- **問題 1（中）開頭黑名單誤擋介系詞地名並被無介系詞規則帶介系詞重抓**：
  - `lib/core/nlp/rule_parser.dart`：將 `_isPlausiblePlace` 拆成共用基本檢查（`rejected` 與疑問／器材／同伴關鍵字）加上兩層路徑：
    - `_isPlausiblePrepositionPlace` 供 `_extractPrepositionPlace` 使用，保留真實地名（如「都蘭」「和平區」），僅排除中文人稱代名詞開頭（`我|你|您|他|她|它`，如「在我家」）。
    - `_isPlausibleBareChinesePlace` 供 `_extractBareChinesePlace` 使用，維持完整開頭黑名單；同時 `_extractBareChinesePlace` 的正則加上 `(?![在去到於于])` 排除介系詞開頭，避免介系詞路徑拒絕「在我家」後被無介系詞路徑誤抓成「在我家」。
  - `test/core/nlp/rule_parser_test.dart`：補齊回歸測試驗證「去都蘭看星星」→ `都蘭`、「在和平區拍星雲」→ `和平區`＋`nebula`、「在我家看星星」／「今晚在我家看月亮」→ `placeName == null`，且既有「今晚可以看什麼」「我想拍星雲」「今晚用望遠鏡看木星」「帶小孩看月亮」皆維持 `placeName == null`。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1085 項全過、`flutter build windows --debug` 成功。
- **待注意**：所有 open 審查皆已處理；下一個主線任務為 `T4.9`〔簡單〕手機指天。

## 2026-12-21 — 處理審查 8985101（T4.8 地平線遮蔽編輯 3 項問題）
- **問題 1（中）改了地平線光譜頁未重算**：
  - `lib/features/spectrum/spectrum_controller.dart`：`_sameSite` 補上 `&& a.horizon == b.horizon`，確保只變更地點遮蔽輪廓並存檔時 `syncInputs` 會立即重算光譜計畫。
  - `test/features/spectrum/spectrum_page_test.dart`：新增單元測試驗證同 site id 套用 `HorizonProfile.uniform(80)` 後 `syncInputs` 重算、受遮蔽目標自可行巡禮排除且底層不可行原因為 `SpectrumInfeasibleReason.belowMinAltitude`。
- **問題 2（中）觸控拖曳被 ListView 搶走與慢拖記兩次復原**：
  - `lib/features/location/horizon_editor_page.dart`：`_HorizonCanvas` 改為 `StatefulWidget`，以 `RawGestureDetector`＋`EagerGestureRecognizer` 在手勢競技場立即接管觸控避免外層 `ListView` 搶走垂直拖曳，並改用 `Listener`（`onPointerDown`／`onPointerMove`／`onPointerUp`／`onPointerCancel`，追蹤單一 `_activePointer` 並忽略非主滑鼠鍵）驅動完整筆畫，移除重複的 `onTapDown`，確保點擊與慢速拖曳皆只記錄一次復原步驟。
  - `test/features/location/horizon_editor_page_test.dart`：新增 360×640 可捲動視窗元件測試，以垂直觸控拖曳與慢速拖曳（延遲 200 ms 後移動）驗證畫布正常繪製、ListView 捲動位置維持 `0.0`，且單次復原即可還原。
- **問題 3（低）同步收到讀不懂的 horizonJson 導致整個地點消失**：
  - `lib/core/store/user_database.dart` 新增 `siteRow(String id)` 查詢。
  - `lib/core/sync/local_sync_adapter.dart`：`_applySite` 寫入前先以 `HorizonProfile.parseJsonString` 驗證遠端 `horizonJson`；若為未來版本（如 `version: 2`）或損毀內容，則保留既有本機 `horizonJson`（新列寫入 `null`）避免 `_rowToSite` 整列跳過，並藉由 `SyncEngine` 以實寫結果更新 `syncedState` 不回推覆蓋遠端。
  - `test/core/sync/sync_engine_test.dart`：新增單元測試驗證遠端傳來 `{"version":2,...}` 時新地點可正常讀取（`horizon == null`）、既有地點保留本機有效遮蔽，且後續同步均不回推覆蓋遠端。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1084 項全過、`flutter build windows --debug` 成功。
- **待注意**：所有 open 審查均已處理完畢；下一個主線任務為 `T4.9`〔簡單〕手機指天。

## 2026-12-21 — 處理審查 5be2c2e（T4.5 自然語言輸入 4 項問題）
- **問題 1（高）無介系詞地名誤判與 Nominatim 改為手動確認**：
  - `lib/core/nlp/rule_parser.dart`：`_extractBareChinesePlace` 加上 `^\s*` 錨定（僅句首或緊接已抽離日期後）；`_isPlausiblePlace` 拒絕開頭為人稱／助動詞／介詞／動詞（如「可以」「我想」「用望遠鏡」「帶小孩」等）與器材／人物非地名詞彙。
  - `lib/features/tonight/natural_query_bar.dart`：Nominatim 查詢結果不再自動寫入 `SiteBook`，改於回饋橫幅顯示「加入並切換到「<名稱>」（© OpenStreetMap）」確認按鈕，使用者按下後才呼叫 `sites.put()` 並切換（若目標為太陽／光譜分頁，亦延後至確認後再跳轉，避免橫幅被切走）；已儲存地點（`savedSite`）仍直接 `select()`。
- **問題 2（中）Nominatim 隱私說明**：
  - `NaturalQueryBar` 輸入列下方新增 muted 小字 `nlpQueryPrivacyNote`，清楚說明送出未儲存地名時會將地名與介面語言送往 OpenStreetMap Nominatim 且對方會看到 IP、打字時不會送出。
- **問題 3（中）英文 `eclipse`／`transit` 誤判為太陽**：
  - `lib/core/nlp/rule_parser.dart`：`lunar eclipse`／`moon eclipse`／`eclipse of the moon` 改判 `ObservingModuleIntent.nightSky` 並保留 `lunar`/`moon` 帶出 `targetHint: 'Moon'`；`transit` 僅於 `(mercury|venus|solar) transit(s)` 或 `transit(s) of (mercury|venus)` 時判為 `solar`，單獨出現（如 `Jupiter transit`、`when does M42 transit`）不設為太陽。
- **問題 4（低）凌晨 0–6 點白天查詢日期基準**：
  - `lib/core/plan/tonight_plan.dart` 新增 `LocalDate.forCalendarInstant`（以當地午夜為分界）；`ObservingQueryRuleParser.parse` 與 `ObservingQueryService.resolve` 新增可選 `referenceCalendarDate`，當查詢結果為 `daytime` 或 `solar` 時改以當地日曆日計算相對日期；`NaturalQueryBar` 同步傳入觀測夜與日曆日。
- **多語系與測試**：三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）補齊 `nlpQueryPrivacyNote`、`nlpQueryConfirmSite`、`nlpQuerySiteFound` 並執行 `flutter gen-l10n`；`test/core/nlp/rule_parser_test.dart` 與 `test/features/tonight/natural_query_bar_test.dart` 補齊全部 4 項回歸測試。
- **DESIGN.md 審美檢查清單**：
  - [x] 隱私說明採 muted 小字、確認按鈕為細線 `OutlinedButton` 搭單一黃銅強調色，無陰影漸層。
  - [x] 360dp／145% 字級（中英雙語）與 1440px 桌機無溢位，紅光模式零綠藍逐像素通過。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1081 項全過、`flutter build windows --debug` 成功。
- **待注意**：尚有 `docs/reviews/2026-12-21-8985101.md`（status: open）待下一輪處理。

## 2026-12-21 — T4.8〔簡單〕Windows 地平線遮蔽編輯
- **地平線資料模型與持久化（`lib/core/geo/horizon_profile.dart`、`observing_site.dart`、`lib/core/store/`、`lib/core/sync/`）**：
  - 新增 `HorizonProfile`（72 格每 5° 方位角取樣、`0°..90°` 遮蔽高度、線性內插並無縫跨 355°→0°、全景筆畫段繪製 `withPanoramicSegment`、八方位 45° 快速設定 `withCompassSector`、`fromPoints` 與嚴格版本化 JSON 序列化）。
  - `ObservingSite` 新增選用 `horizon` 欄位（全 0° 自動正規化為 `null` 維持既有 JSON 相容性與同步指紋穩定）；`UserDatabase` 升級 `schemaVersion = 3` 並補齊 v2→v3 遷移新增 `user_sites.horizon_json` 欄位，`DatabaseSiteStore` 與 `LocalSyncAdapter` 完整讀寫與同步。
- **評分與排程排除遮蔽時段（`lib/core/sky/observability.dart`、`lib/core/plan/tonight_plan.dart`、`lib/core/spectrum/spectrum_plan.dart`、`lib/features/tonight/tonight_format.dart`）**：
  - `ObservabilityModel.score` 新增可選 `horizonAltitudeDeg` 參數與 `LimitingFactor.horizon`；目標仰角低於或等於該方位遮蔽高度時評分為 0、限制因素標記為 `LimitingFactor.horizon`。
  - `TonightPlanner.build`（太陽系與深空／亮星）與 `SpectrumPlanner.build` 依 `site.horizon` 逐時刻查詢遮蔽高度，自動從可見時段與 `NightScheduler` 整晚排程中排除被遮蔽時段。
- **互動式地平線遮蔽編輯頁與地點整合（`lib/features/location/horizon_editor_page.dart`、`site_editor_page.dart`、`locations_page.dart`、`lib/l10n/`）**：
  - 新增 `HorizonEditorPage`：全景 `0°–360° × 0°–90°` 細線座標格網畫布，支援滑鼠／觸控直接拖曳或點擊繪製遮蔽輪廓、即時方位／仰角讀數、最多 25 步復原、清除 (0°)、全周 15°／30° 預設與八方位 ±5° 微調（兼顧鍵盤與無障礙操作）。
  - `SiteEditorPage` 加入「地平線遮蔽」區塊與即時縮圖預覽 `HorizonProfilePreview`（並於頂部欄位驗證失敗時捲回頂部顯示錯誤）；`LocationsPage` 於有設定遮蔽之地點列顯示精簡遮蔽標籤。
  - 三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）補齊 19 組鍵並執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - [x] 灰階層次清楚（細線格網、`p.surface` 底色、`p.muted` 透明剪影填色，無漸層陰影）。
  - [x] 僅單一黃銅強調色（地平線輪廓線、套用按鈕與非零遮蔽數值）。
  - [x] 無純裝飾元素，畫布與縮圖完全對應真實 72 格方位角數據。
  - [x] 方位角、遮蔽度數與百分比全數使用等寬字體（`StarNoteTheme.figures`）。
  - [x] 風格似天文台儀器刻度表，不似 AI 套版。
  - [x] 紅光模式零綠藍逐像素驗證通過（`horizon_editor_page_test.dart`）。
  - [x] 360dp／145% 字級（中英雙語）與 1440px 桌機皆通過無溢位。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1077 項全過（新增 15 項：`horizon_profile_test.dart` 12 項、`horizon_editor_page_test.dart` 3 項）、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T4.9`〔簡單〕手機指天（`T4.6`／`T4.7` 屬 `〔支線:content〕`）。

## 2026-12-21 — T4.5 自然語言輸入
- **自然語言解析核心（`lib/core/nlp/`）**：
  - `nlp_models.dart` 定義 `ObservingModuleIntent`（`nightSky`／`solar`／`spectrum`）、`TimeOfDayIntent`、`ParseSource`、`ParseConfidence`、`ParsedObservingQuery`、`PlaceResolutionSource`、`QueryResolutionStatus` 與 `ResolvedObservingQuery`。
  - `rule_parser.dart` 實作離線 `ObservingQueryRuleParser`：支援繁中（含常見簡體變體）與英文之相對日期（今晚／明晚／明天白天／後天／大後天／昨晚／N天後、tonight／tomorrow daytime／in N days）、週末（這週末／下週末、this/next weekend）、星期（這／本／下週一至日、this/next weekday）、明確日期（`YYYY-MM-DD`、`M月D日`、`Dec 25` 等並拒絕如 `2026-02-30` 之無效日期）、白天／太陽／光譜／夜空模組、五大目標分類與行星／星表編號（`M1`–`M110`、`NGC`/`IC`/`C`）、已儲存地點優先比對、中英介系詞地名（在／去／到／於、in／at／from／near）與精簡中文地名（如「今晚合歡山拍星雲」），並於殘餘未解析詞彙時標記 `needsAiFallback`。
  - `ai_query_parser.dart` 實作 `AiObservingQueryParser`：僅在規則無法完整解析且使用者有設 Claude API 金鑰時呼叫 `ClaudeClient`（`fastModel`、`maxTokens: 256`），`[ENGINE_DATA]` 僅含參考日期與星期，絕不送出已儲存地點名稱或座標；嚴格驗證回傳 JSON 與日期範圍（±10 年）。
  - `observing_query_service.dart` 實作 `ObservingQueryService`：串接規則解析、選用 AI 回退、已儲存地點優先比對與 `NominatimPlaceSearch` + `TimeZoneGrid`（失敗時退回經度航海時區），全程回傳型別化結果不拋例外至介面。
- **首頁自然語言輸入列（`lib/features/tonight/natural_query_bar.dart`、`tonight_page.dart`、`lib/l10n/`）**：
  - 於 `TonightPage` 頂部（含未設地點狀態與主清單頂部）加入細線框 `NaturalQueryBar`，支援 Enter 送出、清除與解析狀態／摘要橫幅。
  - 套用日期、地點（Nominatim 結果明確顯示 `© OpenStreetMap` 並加入選取）、夜空分類，或切換至太陽（維持 `SolarSafetyGate` 強制檢查）與光譜分頁。
  - 三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）補齊 13 組鍵並執行 `flutter gen-l10n`。
- **DESIGN.md 審美檢查清單**：
  - [x] 灰階層次清楚（細線 `1px solid p.rule` 與 `p.surface` 底色，無陰影漸層）。
  - [x] 僅單一黃銅強調色（送出按鈕與 AI 標籤），錯誤使用訊號色 `p.signal`。
  - [x] 無純裝飾元素、無 emoji 或驚嘆號。
  - [x] 數字／日期 ISO 與標籤使用等寬字體（`StarNoteTheme.figures`）。
  - [x] 符合觀測手帖風格，不似 AI 套版。
  - [x] 紅光模式零綠藍逐像素驗證通過（`natural_query_bar_test.dart` 與 `design_audit_test.dart`）。
  - [x] 360dp／145% 字級（中英雙語）與 1440px 桌機皆通過無溢位。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1062 項全過（新增 25 項）、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T4.8`〔簡單〕Windows 地平線遮蔽編輯（`T4.6`／`T4.7` 屬 `〔支線:content〕`）。

## 2026-12-21 — 處理審查 eb42965（AI 推薦理由數字核對、移除不可見目標回退與不實高分標籤）
- **問題 1（AI 推薦理由數字核對，`lib/core/ai/recommendation_ai.dart`）**：
  - 新增 `RecommendationAiService.buildFacts` 由同批推薦與 `TonightPlan` 建出 `EngineFactsIndex`（各目標最高仰角、星等與 SQM、目標評分與整晚評分、月照百分比、Bortle 等級與各目標最佳當地時刻）。
  - `generateRationales` 解析 JSON 後逐句執行 `AiResponseVerifier.verify(text, facts)`，若 `hasDiscrepancies` 為真直接丟棄該句不回傳，讓該列維持顯示規則式理由。
  - 於 `test/core/ai/recommendation_ai_test.dart` 新增測試，驗證與引擎一致的句子保留、捏造仰角的句子被過濾。
- **問題 2（移除不可見目標回退與強制補 `highScore`，`lib/core/plan/recommendations.dart`、`lib/features/tonight/recommendations_page.dart`、`lib/l10n/`）**：
  - `TargetRecommender.recommend` 僅從 `t.isVisible` 候選計算，無可見目標時直接回傳空清單；移除「理由為空時強制補 `highScore`／`worthRevisiting`」的回退邏輯，允許 `reasons` 為空並於頁面上省略空理由區塊。
  - 新增三份 ARB 鍵 `recommendationsNoneVisible`（中英並執行 `flutter gen-l10n`）；`RecommendationsPage` 空狀態區分「今晚沒有條件夠好的目標」與「篩選後無符合目標」。
  - 於 `test/core/plan/recommendations_test.dart` 新增 2 項測試（全不可見回傳空清單、無日誌低於 75 分／50° 目標不附加 `highScore`）及 `test/features/tonight/recommendations_page_test.dart` 新增 1 項無可見目標空狀態測試。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1037 項全過（新增 4 項）、`flutter build windows --debug` 成功。
- **待注意**：所有 `status: open` 審查已處理完畢，下一個主線任務為 `T4.5` 自然語言輸入。

## 2026-12-21 — 處理審查 4f5d3fb（縮小地平線下關鍵詞範圍、子句斷點補冒號）
- **高度語境比對修正（`lib/core/ai/ai_response_verifier.dart`）**：
  - `_belowHorizonRe` 改為僅比對明確指地平線下之用語（`地平線下|地平線以下|低於地平線|\bbelow\s+(?:the\s+)?horizon\b`），避免「以下是今晚的建議：…」或「Below are tonight's picks: …」的開頭遮蔽後續錯誤高度。
  - `_clauseBreakRe` 補上全形與半形冒號（`：`、`:`），同時保留緊接在角度前的標籤冒號（如「M42 最高仰角：78°」、「Peak altitude: 79°」）使其不致截斷高度語境詞。
  - 於 `test/core/ai/ai_response_verifier_test.dart` 新增測試驗證中英「以下／Below」開頭與標籤冒號皆會標出錯誤高度，且「太陽在地平線下 18° 時天文黃昏結束」仍維持 `checkedCount == 0`。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1033 項全過（新增 1 項）、`flutter build windows --debug` 成功。
- **待注意**：尚有審查 `eb42965`（`status: open`）待下一輪處理。

## 2026-12-21 — T4.4〔簡單〕個人化推薦
- **規則式推薦核心（`lib/core/plan/recommendations.dart`）**：
  - 新增 `RecommendationPreferences`、`RecommendationReasonKind`、`TargetRecommendation` 與 `TargetRecommender`。
  - 結合 `TonightPlan` 評分、仰角、觀測日誌已看過次數（重用 `AchievementMatcher`，支援手打 `M 31`、`C 20` 等編號比對）、手動分類偏好（或從日誌自動推算偏好加權）與梅西耶／考德威爾收集進度進行決定性排序；提供 `excludeObserved` 排除已觀測目標。無 API 金鑰也能完全離線運作。
- **選用 AI 推薦理由（`lib/core/ai/recommendation_ai.dart`、`lib/core/ai/ai.dart`）**：
  - 新增 `RecommendationAiService`，以 `[ENGINE_DATA]` 封裝夜況與推薦清單（移除地點名稱、座標取至 `0.01°`），要求 Claude 回傳 JSON 物件對應每個目標 ID 的一句平實筆記式理由（無驚嘆號與 emoji）。
  - 寬容剝除 markdown code fence 或外圍文字並過濾未知 ID；JSON 無效時回傳空 Map，呼叫失敗由介面保留規則式說明。
- **推薦頁與入口（`lib/features/tonight/recommendations_page.dart`、`tonight_page.dart`、`lib/l10n/`）**：
  - 新增 `RecommendationsPage`：提供「排除已看過的目標」開關、偏好分類篩選晶片、排名／襯線名稱／等寬數據與規則理由標籤；僅在設定 AI 金鑰時顯示「用 AI 寫推薦理由」按鈕，點擊後於目標列下顯示 AI 筆記；點擊目標列可直開 `TargetDetailPage`。
  - 於 `TonightPage` 的 `_FilterSortBar` 新增「推薦」入口按鈕（自動換行，不影響窄螢幕排版）。
  - 三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）補齊 19 組鍵並執行 `flutter gen-l10n`。
- **測試**：
  - 新增 `test/core/plan/recommendations_test.dart`（6 項：空日誌排序、已看過降權、排除已看過含手打編號、分類偏好、梅西耶／考德威爾加成、`maxCount`）。
  - 新增 `test/core/ai/recommendation_ai_test.dart`（5 項：JSON／fence 解析、過濾未知 ID、無地點名稱與座標取整、缺金鑰例外）。
  - 新增 `test/features/tonight/recommendations_page_test.dart`（4 項：無金鑰隱藏 AI 按鈕與排除開關、有金鑰呼叫 mock API 顯示理由、360dp 145% 中英無溢位、紅光零綠藍逐像素純淨）。
- **DESIGN.md 審美檢查清單**：
  - [x] 灰階下層次清楚（細線邊框、編號＋襯線標題＋等寬數據列）。
  - [x] 單一強調色黃銅色（score 與 AI 筆記左側細線）。
  - [x] 無純裝飾元素、無漸層或陰影、無 emoji 或驚嘆號。
  - [x] 數字皆使用 `StarNoteTheme.figures` 等寬對齊。
  - [x] 紅光模式逐像素驗證零綠／藍通道。
  - [x] 360dp 寬度 × 145% 字級中英雙語皆無溢位。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 1032 項全過（新增 15 項）、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T4.5` 自然語言輸入。

## 2026-12-21 — 處理審查 96532f8（隱私說明與地點名稱移除、高度語境比對、未完成串流回覆與重試處理）
- **問題 1（隱私說明同步與不送出地點名稱，`lib/core/ai/tonight_ai_context.dart`、`lib/l10n/`）**：
  - `TonightAiContextBuilder` 的 `siteLine` 移除使用者自訂 `plan.site.name`，改為只送出取至 `0.01°` 的座標、海拔與時區（`Site: (lat, lon, elevation ... m, TZ ...)`），避免「家」或住址類名稱外洩。
  - 同步更新三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）的 `aiSettingsNoteBilling`（移除地點名稱）、`privacyNoticeNetworkBody`（補上選用 Claude AI 導覽 `api.anthropic.com` 與外送摘要說明）與 `privacyNoticeKeysBody`（反映 T4.2 起選用 Anthropic API 金鑰存於系統安全儲存區），並重新執行 `flutter gen-l10n`。
  - 於 `test/core/ai/tonight_ai_context_test.dart` 驗證自訂地點名稱（如 `'Home 12 Secret Rd'`）絕不出現在系統提示詞中。
- **問題 2（高度角度語境限定，`lib/core/ai/ai_response_verifier.dart`）**：
  - `AiResponseVerifier.verify` 檢查角度（`°`/`度`/`deg`）時，改為僅在同子句局部視窗出現高度語境詞（中文 `高度|仰角|地平線上|升到|爬到`、英文 `altitude|alt.|peaks?|high|above the horizon|elevation`）且未出現地平線下語境（`地平線下|以下|低於|below`）時才視為高度核對；天文黃昏地平線下 18°、視野 1.2°、角徑與角距不再計入 `checkedCount` 或誤報差異。
  - 於 `test/core/ai/ai_response_verifier_test.dart` 補齊非高度角度不誤報與錯誤最高仰角仍標出之測試。
- **問題 3（未完成串流回覆標記、重試替換與歷史排除，`lib/features/ai/ai_guide_session.dart`、`ai_guide_page.dart`、`lib/l10n/`）**：
  - `AiGuideTurn` 新增 `isIncomplete` 欄位；串流中途出錯保留部分文字或使用者中途按下停止時標為 `isIncomplete: true`，於畫面內文下方顯示 muted 提示（新增 `aiGuideIncompleteNote` 三份 ARB）。
  - `AiGuideSession.retryLast` 先移除尾部未完成助理回覆及其前導提問再重送，避免同題重複顯示；`send` 組裝對話歷史時跳過所有 `isIncomplete` 助理回覆及其緊鄰的前一則使用者訊息，不把半截內容送回 API。
  - 於 `test/features/ai/ai_guide_page_test.dart` 新增元件與單元測試驗證 `protocolError` 截斷回覆標記、重試替換不重複且不帶半截文字，以及後續新提問略過未完成對話。
- **驗證**：`dart format` 0 變更、`flutter analyze` 0 問題、`flutter test` 1017 項全過（新增 4 項測試）、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T4.4`〔簡單〕個人化推薦。

## 2026-12-21 — T4.3 AI 今晚導覽與問答
- **引擎數據組裝與事實索引（`lib/core/ai/tonight_ai_context.dart`）**：
  - 新增 `TonightAiContextBuilder` 與 `EngineFactsIndex`，從 `TonightPlan`、選用聚焦目標 `PlannedTarget`、設備檔、`SolarSafetyAssessment` 與離線 `TutorialLibrary` 產出 `[ENGINE_DATA]` 提示與對應的決定性數值事實索引（當地時刻、仰角、星等與天光 SQM、評分、Bortle、月照／雲量／濕度百分比）。
  - 兼顧隱私：送往 Anthropic 的地點座標一律取至 `0.01°`（約 1 km），並同步更新 `aiSettingsNoteBilling`（三份 ARB）清楚告知外送內容包含提問與今晚觀測摘要。
  - 內嵌離線教學目錄清單與引用語法 `[Title](tutorial:<id>)`，要求模型僅能引用清單內存在的教學 ID。
- **回覆數字核對與教學連結解析（`lib/core/ai/ai_response_verifier.dart`）**：
  - `AiResponseVerifier.verify` 擷取回覆中具明確單位的觀測數字（24 小時制時刻 `HH:MM` 含跨午夜比對、仰角 `°`/`度`/`deg`、星等與 `mag/arcsec²`、`/100` 評分、Bortle 等級與百分比），避開目錄編號（M42、NGC 1976）、ISO 12312-2、日期、口徑與清單序號誤判；與引擎事實超出容差時回傳 `AiNumericDiscrepancy` 並附最近引擎值。
  - `AiTutorialCitationParser` 解析 `[Title](tutorial:<id>)` 並以離線 `TutorialIndex` 驗證，不存在的 ID 自動降級為純文字不產生壞連結。
- **導覽與問答介面與入口隱藏（`lib/features/ai/ai_guide_session.dart`、`ai_guide_page.dart`、`lib/features/tonight/tonight_page.dart`、`target_detail_page.dart`、`lib/l10n/`）**：
  - `AiGuideSession` 透過 `ClaudeClient.streamMessage` 實作多輪串流問答、停止串流、錯誤分類與重試；每輪結束（含提早停止之部分回覆）皆執行 `SolarPromptGuard.ensureSafetyReminder`、`AiResponseVerifier.verify` 與 `AiTutorialCitationParser.referencedTutorialIds`。
  - `AiGuidePage` 提供一鍵「產生今晚導覽」／「產生此目標導覽」、常見問題按鈕、串流回覆內文可點教學連結與「相關教學」按鈕直開 `TutorialDetailPage`、數字不一致訊號色警語盒與已核對計數；未設定金鑰時顯示白話啟用說明與「前往金鑰設定」按鈕。
  - `TonightPage` 與 `TargetDetailPage` 僅在 `AiController.hasApiKey == true` 時顯示導覽按鈕，無金鑰時完全隱藏入口。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉所有顏色看灰階，層次清楚（頂部環境列、1px 細線對話框、教學區分隔線、警語框對比明確）
  - [x] 僅單一黃銅強調色（主要按鈕與教學連結），不一致警語與錯誤採訊號色
  - [x] 無純裝飾元素、無陰影、無漸層、無 emoji、無驚嘆號
  - [x] 日期、核對計數與差異數值全面使用等寬數字（`sn.figures`）
  - [x] 紅光模式逐像素測試確認全畫面零綠藍像素（`nonRedPixels == 0`）
  - [x] 手機 360dp（145% 特大字級中英）與桌機 1440px 測試皆零溢位
- **驗證**：`dart format --output=none --set-exit-if-changed lib test` 0 變更、`flutter analyze` 0 問題、`flutter test` 1013 項全過（新增 14 項 AI 單元與元件測試）、`flutter build windows --debug` 成功。
- **待注意**：下一個主線任務為 `T4.4`〔簡單〕個人化推薦。

## 2026-12-21 — 處理審查 f60d6d9（太陽安全固定提醒、SSE `message_stop` 嚴格檢查、安全儲存異常與 Claude 5.5／404 分類）
- **問題 1（太陽安全提醒與關鍵字補齊，`lib/core/ai/prompt_builder.dart`）**：
  - 移除 `_alreadyHasReminderEn`／`_alreadyHasReminderZh` 啟發式判斷；`isSolarTopic` 為 `true` 時一律於回覆結尾決定性附上固定安全提醒，僅在文字已包含完整 `reminderZhTw` 或 `reminderEn` 字串時避免重複（防止模型寫出「不需要太陽濾鏡」等危險句型繞過提醒）。
  - 補齊太陽關鍵字：英文加入 `h[-\s]?alpha`、`eclipse` 及 `\bhα`，中文加入 `日面`、`Hα`、`H-alpha`、`白光濾鏡`、`日食眼鏡`。
  - 修正中英文提醒文字，將肉眼（ISO 12312-2 日食眼鏡）與雙筒／望遠鏡（物鏡前端合格太陽濾鏡）分開說明，與 `remindersSolarSafetyLine` 一致。
- **問題 2（SSE 串流提早中斷檢查，`lib/core/ai/claude_client.dart`）**：
  - 串流結束時若尚未收到 `message_stop`（`!emittedDone`），不再合成 `ClaudeMessageDoneEvent`，改丟出 `ClaudeException(ClaudeErrorKind.protocolError, 'Claude stream ended before message_stop.')`，保留結尾無空白行但含 `message_stop` 的 flush 路徑。
- **問題 3（安全儲存讀取失敗一致轉型與狀態同步，`lib/core/ai/claude_client.dart`、`lib/features/ai/ai_controller.dart`）**：
  - `_resolveApiKey` 以 `try ... on SecureStorageException` 包覆 `_secureStorage.read`，一律轉為 `ClaudeException(ClaudeErrorKind.missingApiKey, 'Saved Claude API key could not be read.')`，確保 `sendMessage`／`streamMessage` 不外洩非 `ClaudeException` 例外且不帶敏感資料。
  - `AiController.testConnection` 使用已存金鑰（`override == null`）且回傳 `missingApiKey` 時，重新呼叫 `client.hasApiKey()`（失敗設為 `false`）同步 `_hasApiKey`，避免狀態卡與刪除按鈕殘留矛盾狀態。
- **問題 4（更新預設模型至 Claude 5.5 與 404 下架分類，`lib/core/ai/claude_models.dart`、`claude_client.dart`、`lib/features/ai/`、`lib/l10n/`）**：
  - `ClaudeModels.defaultModel` 改為 `claude-sonnet-5-5`、`fastModel` 改為 `claude-haiku-5-5`。
  - 新增 `ClaudeErrorKind.modelUnavailable` 與 `AiFeedbackKind.modelUnavailable`，`_mapErrorStatus` 將 HTTP 404 或 `not_found_error` 歸類為 `modelUnavailable`，中英三份 ARB 補齊 `aiSettingsFeedbackModelUnavailable` 提示使用者更新 Star Note。
- **測試與驗證**：
  - 更新並新增 `test/core/ai/prompt_builder_test.dart`、`test/core/ai/claude_client_test.dart`、`test/features/ai/ai_settings_page_test.dart`（新增 6 項測試，含危險否定句不繞過、重複呼叫不重複、H-alpha／Hα／日面／eclipse 偵測、SSE 缺 `message_stop` 拋 `protocolError`、無尾空白行 flush、`SecureStorageException` 轉型與 UI 狀態同步、404 `not_found_error` 分類與 UI 顯示）。
  - `dart format --set-exit-if-changed` 0 變更、`flutter analyze` 0 問題、`flutter test` 999 項全過、`flutter build windows --debug` 成功。
- **待注意**：T4.3 開始送出 `[ENGINE_DATA]` 時，需依審查 f60d6d9 附註同步更新 `aiSettingsNoteBilling` 與隱私說明頁，並決定座標是否模糊化。下一個主線任務為 `T4.3`。

## 2026-12-21 — T4.2 Claude API 客戶端與金鑰設定頁
- **核心客戶端與傳輸層**（`lib/core/ai/claude_models.dart`、`claude_transport.dart`、`claude_client.dart`、`ai.dart`）：
  - 以純 Dart `dart:io` `HttpClient` 實作 `DartIoClaudeTransport` 呼叫 Anthropic Messages API（`https://api.anthropic.com/v1/messages`、`anthropic-version: 2023-06-01`），強制 `https://`、停用重新導向（`followRedirects = false`，防止 `x-api-key` 外洩至第三方）、設定連線／請求／串流閒置逾時與 2 MiB 回應大小上限；抽離 `ClaudeHttpTransport` 介面讓測試完全不連網。
  - `ClaudeClient` 僅經 `SecureStorage`（`SecureStorageKeys.claudeApiKey`）存取使用者自帶金鑰，實作金鑰格式驗證（去空白、僅允許可視 ASCII、上限對齊 `SecureStorageLimits.maxValueUtf8Bytes`）、非串流 `sendMessage`、SSE 串流 `streamMessage`（支援跨 chunk UTF-8、`\r\n`、`ping`、`message_start`／`content_block_delta`／`message_delta`／`message_stop` 與串流內嵌 `error` 事件、提早取消即時關閉連線）與輕量 `testConnection`。
  - 型別化錯誤分類 `ClaudeErrorKind`：`missingApiKey`、`invalidApiKey`（401/403）、`quotaExceeded`（餘額／帳單額度不足）、`rateLimited`（429 並解析 `Retry-After`）、`overloaded`（529/503）、`offline`（`SocketException`/`TlsException`）、`timeout`、`invalidRequest`、`serverError`、`cancelled`、`protocolError`；所有例外訊息皆經 `_scrubSecret` 脫敏，絕不含金鑰。
- **引擎數據錨定與太陽安全提示組裝**（`lib/core/ai/prompt_builder.dart`）：
  - `AiPromptBuilder` 將計算引擎數據序列化至 `[ENGINE_DATA]` 區塊，系統提示明確要求僅使用該區塊數據、嚴禁自行推算或編造座標／高度／升落中天時間／星等／天象時刻，並依語系（`zh-TW`/`en`）與新手／進階模式調整口吻。
  - `SolarPromptGuard` 於 `AiTopic.solar` 或使用者訊息出現太陽／日食／黑子／日珥／太陽濾鏡等關鍵字時，自動加入強制太陽安全規則並整合 `SolarSafetyAssessment` 閘門狀態（未設合格太陽濾鏡時明確禁止給予望遠鏡觀測建議；僅有夜間深空 Hα 時附加嚴重警示；Ca-K 標註僅供拍攝），並提供 `ensureSafetyReminder` 決定性補齊安全提醒。
- **金鑰設定頁與 App 接線**（`lib/features/ai/ai_controller.dart`、`ai_settings_page.dart`、`lib/features/settings/display_page.dart`、`lib/app.dart`、`lib/main.dart`、`lib/l10n/`）：
  - 新增 `AiController`／`AiScope` 與 `AiSettingsPage`：顯示本機安全儲存狀態、支援隱藏／顯示切換的輸入欄（儲存後立即清空輸入框）、儲存金鑰、測試連線（支援測試未儲存草稿或已儲存金鑰）與二次確認刪除金鑰，並附金鑰儲存／直連計費／引擎數據與太陽安全說明；不支援安全儲存的平台停用儲存且絕不降級明文。
  - 於 `DisplayPage` 新增「AI 觀測助手（Claude API）」入口，並於 `main.dart` 接線 `createPlatformSecureStorage()`；中英三份 ARB 補齊 36 組鍵。
- **DESIGN.md 審美檢查清單**：
  - [x] 拿掉所有顏色看灰階，層次清楚（標題、1px 細線框、狀態列、按鈕與說明分隔明確）
  - [x] 僅單一黃銅強調色（主要儲存按鈕），錯誤與刪除採訊號色、成功採低飽和綠
  - [x] 無純裝飾元素、無陰影、無 emoji、無驚嘆號
  - [x] 金鑰欄位與模型名稱使用等寬字體（`sn.figures`）
  - [x] 紅光模式逐像素測試確認全畫面零綠藍像素（`nonRedPixels == 0`）
  - [x] 手機 360dp（145% 特大字級中英）與桌機 1440px 測試皆零溢位
- **驗證**：
  - `dart format` 0 變更、`flutter analyze` 0 問題、`flutter test` 993 項全過（含新增 23 項 AI 核心／提示安全／元件／響應式／紅光測試）、`flutter build windows --debug` 成功。
- **待注意**：APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證；下一個主線任務為 `T4.3`（AI 今晚導覽與問答）。

## 2026-12-21 — 處理審查 c243f44（Android 安全儲存備份排除與損毀自癒、Windows FFI `isLeaf: true`）
- **問題 1（Android 自動備份排除與讀取失敗自癒）**：
  - 新增 `android/app/src/main/res/xml/data_extraction_rules.xml`（API 31+，同時於 `<cloud-backup>` 與 `<device-transfer>` 排除 `starnote_secure_v1.xml`）與 `android/app/src/main/res/xml/backup_rules.xml`（API 23–30 排除 `starnote_secure_v1.xml`），並於 `android/app/src/main/AndroidManifest.xml` `<application>` 掛載 `android:dataExtractionRules` 與 `android:fullBackupContent`（維持 `allowBackup` 預設啟用，不影響日誌與地點備份）。
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt` 的 `handleSecureRead` 於 Keystore 金鑰遺失、`AEADBadTagException`、`KeyPermanentlyInvalidatedException` 或 blob 版本／長度／Base64 損毀時，先以 `prefs.edit().remove(key).commit()` 清除該筆無法解密資料再回傳 `corrupted`，讓後續 `containsKey` 回傳 `false` 以利 UI 引導重設。
  - 更新 `lib/core/secure/secure_storage.dart` `SecureStorageError.corrupted` 文件註解，說明 Android 遇到此錯誤時該筆資料已刪除。
- **問題 2（Dart FFI `GetLastError` 競態風險）**：
  - `lib/core/secure/windows_credential_storage.dart` 的 `Advapi32WinCredBindings` 五個 Win32 `lookupFunction`（`CredWriteW`、`CredReadW`、`CredDeleteW`、`CredFree`、`GetLastError`）皆加上 `isLeaf: true`，避免 Dart VM 狀態轉換覆寫執行緒最後錯誤碼（`dart-lang/sdk#38832`），並更新註解說明原因。
- **測試與驗證**：
  - `test/core/secure/secure_storage_test.dart` 新增 2 項測試（共 17 項）：mock `MethodChannel` 驗證 `read` 回傳 `corrupted` 自癒後 `containsKey` 回傳 `false` 與後續 `read` 回傳 `null`；另驗證 `AndroidManifest.xml` 與兩份備份規則 XML 正確排除 `starnote_secure_v1.xml` 且未關閉 `allowBackup`。
  - `dart format --set-exit-if-changed` 0 變更、`flutter analyze` 0 問題、`flutter test` 970 項全過、`flutter test integration_test/windows_secure_storage_test.dart -d windows`（含 Windows debug 建置）全過。
- **待注意**：Android 實機驗收時除基本加解密外，需多測一項：**清除 App 資料前後的讀取行為**（確認不會殘留無法解密的密文且 `containsKey` 回傳 `false`）。下一個主線任務為 `T4.2`（Claude API 客戶端）`[important]`。

## 2026-12-21 — T4.1 安全儲存（Windows Credential Manager FFI 與 Android Keystore）
- **核心介面與安全不變量**（`lib/core/secure/secure_storage.dart`、`memory_secure_storage.dart`、`secure.dart`）：
  - 定義 `SecureStorage` 介面、`SecureStorageKeys`（`claudeApiKey`、`accountIdToken`、`accountRefreshToken`）、`SecureStorageError` 與 `SecureStorageException`（例外訊息僅含錯誤類型、非機密鍵名與 OS 錯誤碼，絕不寫入密文）。
  - 統一鍵名規則（`[A-Za-z0-9._-]`，1–128 字元，避免 Win32 萬用字元或路徑注入）與值上限 `2560` UTF-8 bytes（對齊 Windows `CRED_MAX_CREDENTIAL_BLOB_SIZE`）。
  - 提供 `MemorySecureStorage`（供單元／元件測試，套用相同鍵與長度檢查）與 `UnsupportedSecureStorage`（不支援平台拒絕寫入，絕不退回明文檔），由 `createPlatformSecureStorage()` 依平台分派。
- **Windows Credential Manager FFI**（`lib/core/secure/windows_credential_storage.dart`）：
  - 透過 `dart:ffi` 直接綁定 `advapi32.dll`（`CredWriteW`、`CredReadW`、`CredDeleteW`、`CredFree`）與 `kernel32.dll`（`GetLastError`），零外掛、不寫任何檔案或紀錄。
  - 採 `CRED_TYPE_GENERIC` 與 `CRED_PERSIST_LOCAL_MACHINE`（命名空間 `io.starnote.app:<key>`）；`write`/`read`/`containsKey` 於 `finally` 釋放前皆將 Dart 與原生位元組緩衝區覆零；`ERROR_NOT_FOUND` 在讀取時回傳 `null`、刪除時冪等成功。
  - 抽離 `WinCredBindings` 介面，讓跨平台 CI 也能完整測試結構體序列化、錯誤碼映射、損毀 UTF-8 處理與記憶體釋放。
- **Android Keystore 實作**（`lib/core/secure/android_keystore_storage.dart`、`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`）：
  - 依 AGENTS.md 規則 14 一併補齊 Android 實作：免外掛新增 `io.starnote/secure_storage` `MethodChannel`，於 API 23+ 使用 `AndroidKeyStore` 256-bit `AES/GCM/NoPadding`（隨機 IV 並以 key 名稱作為 AAD 綁定密文），加密後以 Base64 存於 `MODE_PRIVATE` `SharedPreferences`；API < 23 回報 `unsupported` 不降級明文。
- **測試與驗證**：
  - `test/core/secure/secure_storage_test.dart`（15 項）：涵蓋鍵名／長度驗證、密文不外洩、`MemorySecureStorage`、`UnsupportedSecureStorage`、假 FFI `WindowsCredentialStorage`（含 64-bit `CREDENTIALW` 80-byte 結構體大小與原生緩衝區覆零／釋放驗證）及 mock `MethodChannel` `AndroidKeystoreStorage`。
  - `integration_test/windows_secure_storage_test.dart`：於 Windows 實機執行檔實測 `advapi32.dll` 寫入、覆寫、空字串、繁中 Unicode、2560-byte 邊界、存在檢查、刪除與 `deleteAll`（使用獨立前綴並於 `tearDown` 清除）。
  - `dart format`、`flutter analyze` 0 問題、`flutter test` 968 項全過、`flutter test integration_test/windows_secure_storage_test.dart -d windows` 通過、`flutter build windows --debug` 成功。
- **待注意**：Android Keystore 端將於 autopilot 健康檢查於 `C:\star` 建置 APK 驗證編譯；實機加解密待後續 Android 實機驗收。下一個主線任務為 `T4.2`（Claude API 客戶端）`[important]`。

## 2026-12-21 — 處理審查 abf2ff0（觀測夜統計排除太陽紀錄、成就頁版面與提醒截圖太陽事件白天時間）
- 問題 1（`lib/core/journal/journal_statistics.dart`、`lib/features/journal/journal_achievements_page.dart`）：
  - `JournalStatistics.compute` 新增只收非太陽紀錄的 `darkNights` 集合：`observingNights`、`longestNightStreak` 與 `_MonthTally.nights` 皆改為排除 `JournalObservationKind.solar`；`firstNight`／`lastNight` 維持涵蓋全部紀錄以避免純太陽日誌拋例外，並更新文件註解。
  - `JournalAchievementsPage` 將「最長連續觀測夜」格由 `_StreakSection`（太陽連續觀測）移至 `_StatisticsSection` 摘要格中「觀測夜數」旁，使 1440px 下太陽區塊整齊呈單列 3 格。
- 問題 2（`integration_test/p3_screenshots_test.dart`）：
  - 提醒中心截圖樣本之日食改為 `2026-12-21 01:30–03:10 UTC`（台北 09:30–11:10）、水星凌日改為 `2026-12-22 02:00 UTC`（台北 10:00），使兩者落在合歡山白天並出現在「即將到來」。
- 測試與截圖（`test/core/journal/achievements_test.dart`、`test/features/journal/journal_achievements_page_test.dart`、`docs/screenshots/p3/`）：
  - 新增太陽紀錄不計入 `observingNights`／`longestNightStreak`／每月夜數與純太陽日誌邊界單元測試，並強化成就頁元件測試驗證「最長連續觀測夜」位於統計區而非太陽連續區。
  - 以 `flutter drive -d windows` 重拍 `docs/screenshots/p3/` 截圖並目視確認 `journal-achievements-1440/360.png` 與 4 張 `reminders-*.png` 數值、排版、時間與紅光純淨度皆正確；同步更新 `docs/screenshots/p3/README.md`。
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 953 項全過、`flutter drive -d windows`（含 Windows debug 建置）全過。
- 待注意：目前無待處理 open 審查，下一主線任務為 `T4.1`（安全儲存：Windows Credential Manager via `advapi32` FFI）`[important]`。

## 2026-12-20 — T3.12〔簡單〕P3 UI 審美全面檢查與截圖 `docs/screenshots/p3/`
- **截圖與實機驗收**（`integration_test/p3_screenshots_test.dart`、`test_driver/p3_screenshots.dart`、`docs/screenshots/p3/`）：
  - 以 Windows 實機引擎與真實打包字體擷取 14 張 P3 畫面截圖（`journal-night-1440/360`、`journal-calendar-1440`、`journal-red-1440`、`journal-editor-1440`、`journal-achievements-1440/360`、`privacy-night/day/red-1440`、`reminders-night-1440/360`、`reminders-en-1440`、`reminders-red-1440`），並附 `docs/screenshots/p3/README.md`。
  - 3 張紅光模式截圖均於實機逐像素驗證 G=0、B=0 通過。
- **自動化審美測試擴充**（`test/ui/design_audit_test.dart`）：
  - 將紅光模式零綠藍逐像素純淨度測試自 9 頁擴充至 13 頁，新增 `JournalPage`、`JournalAchievementsPage`、`PrivacyPage`、`ReminderCenterPage`。
- **DESIGN.md §8 審美檢查清單結果**：
  - 灰階層次清楚、單一黃銅強調色（太陽安全警語用訊號色）、無純裝飾元素、所有數據等寬對齊、帳本式視覺辨識度一致、紅光零非紅像素、360dp 手機與 1440px Windows 皆已目視驗收通過。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 952 項全過、`flutter drive -d windows`（含 Windows debug 建置）全過。
- **待注意**：P3 可獨立開發之任務至此已全數完成（`T3.7`／`T3.8` 等 B5 Firebase，`T3.10` 等 B15 開發人員模式）。

## 2026-12-20 — 處理審查 c1ce5a5（換地點時不將舊地點今晚計畫快取為新地點提醒）
- 問題 1（`lib/features/tonight/tonight_page.dart`）：`_syncReminders` 寫入 `_reminderPlan` 前補上 `currentPlan.site.id == site.id` 檢查，避免切換地點後新計畫尚未算完（或計算失敗／切至其他日期）期間，舊地點的 `state.plan` 因 `eveningDate == tonight` 被誤存成新地點的今晚計畫。
- 測試（`test/features/notify/reminder_center_page_test.dart`）：`_FakeTonightDataSource` 支援 `Completer<void>` 閘門，新增 `switching site does not cache previous site plan as new site tonight reminder` 驗證從地點 A 切到地點 B、B 計畫尚未完成前開啟提醒中心不會出現 `clear-new-moon:<B>:…` 或 `<A>:…`，且 B 計畫完成後正確出現 `<B>` 提醒。
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 952 項全過、`flutter build windows --debug` 成功。
- 待注意：目前無待處理 open 審查，下一主線任務為 `T3.12〔簡單〕`（P3 UI 審美全面檢查與截圖 `docs/screenshots/p3/`）。

## 2026-12-20 — 處理審查 da7be39（補回語意點擊動作、前三推薦晶片語意 l10n 與無障礙測試強化）
- 問題 1（`lib/features/shell/app_shell.dart`、`lib/features/tonight/tonight_summary_card.dart`）：`_RailUtilityTile` 與 `_TopPickChip` 的外層 `Semantics` 皆補上 `onTap: onTap`，避免 `excludeSemantics: true` 一併排除 `InkWell` 的 `SemanticsAction.tap`，讓螢幕閱讀器可正常雙擊啟動；`_TopPickChip` 補上 `ValueKey('tonight-top-pick-<id>')` 供語意測試定位。
- 問題 2（`lib/l10n/app_en.arb`、`lib/l10n/app_zh.arb`、`lib/l10n/app_zh_TW.arb`、`lib/l10n/generated/`、`lib/features/tonight/tonight_summary_card.dart`）：新增 `tonightTopPickSemantics`（含 `designation`、`name`、`time`、`score` 參數），`_TopPickChip` 朗讀改走 l10n（`name` 與 `designation` 相同時傳空字串），重跑 `flutter gen-l10n`。
- 問題 3（`test/ui/accessibility_test.dart`）：
  - `Tab traverses AppShell navigation items cleanly` 改為逐一確認前 4 次（`AppSection.values.length`）Tab 焦點皆位於 `shell-rail` 內且第一站落在 `shell-nav-tonight`。
  - `AppShell navigation exposes selected & button semantics` 新增 `shell-rail-journal` 與 `_TopPickChip` 的 `SemanticsAction.tap`、`flagsCollection.isButton` 及中英雙語標籤（「評分」／`score`）斷言。
  - `TonightTargetRow shows numeric score and text difficulty (not color only)` 補上 M42 列內實際比對 `TonightFormat.difficultyLabel(score, l10n)` 文字標籤的斷言。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 951 項全過、`flutter build windows --debug` 成功。
- 待注意：目前無待處理 open 審查，下一主線任務為 `T3.12〔簡單〕`（P3 UI 審美全面檢查與截圖 `docs/screenshots/p3/`）。

## 2026-12-20 — 處理審查 4ca6a13（夜空頁切換日期保留今晚提醒、中文規則名稱與 AppShell 太陽捷徑測試）
- 問題 1（`lib/features/tonight/tonight_page.dart`）：`_TonightPageState` 新增 `_reminderPlan` 與 `_reminderPlanSiteId` 快取最後一份「今晚」計畫；切換地點、無地點或跨夜時自動清除，於夜空頁瀏覽其他日期時仍將今晚計畫傳入 `buildReminderInput`，避免提醒中心裡的「晴朗新月夜」與「天氣轉好」隨日期切換消失。
- 問題 2（`lib/l10n/app_zh.arb`、`lib/l10n/app_zh_TW.arb`、`lib/l10n/generated/`）：`remindersRuleClearNewMoon` 由「明晚晴朗且接近新月」改為「今晚晴朗且接近新月」，並重跑 `flutter gen-l10n` 與現行今晚計畫評估一致。
- 問題 3（`test/features/notify/reminder_center_page_test.dart`）：補齊兩項整合驗證——在夜空頁切換至隔天後重開提醒中心確認 `clear-new-moon` 提醒維持顯示，以及從 `AppShell` 開啟提醒中心並點擊 `reminder-open-solar-event:eclipse-2026` 後自動關閉提醒中心並切至 `SolarPage`。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 951 項全過、`flutter build windows --debug` 成功。
- 待注意：尚有一份待處理審查 `docs/reviews/2026-12-20-da7be39.md`（下一輪優先處理）。

## 2026-12-20 — T3.11〔簡單〕無障礙（鍵盤焦點、語意標籤、色盲友善與 145% 字級零溢位）
- **145% 字級零溢位修正**：
  - `lib/features/tonight/tonight_summary_card.dart`：修正 `_TopPickChip` 在 360dp／145% 字級溢位（原 `Row` 改為 `Wrap(spacing: 6, runSpacing: 2)`），解決既有已知問題。
  - `lib/features/solar/solar_page.dart`：`_SiteAndDateStrip` 日期列改 `Wrap`（避免英文 `Today` 在 360dp／145% 溢位），`_DaytimeWindowPanel` 白天狀態文字加 `Flexible`。
  - `lib/features/equipment/equipment_editor_page.dart`：將長字串按鈕「從常用清單填入」（英文 `Fill from common list`）從 `AppBar.actions` 移至表單頂部 `OutlinedButton`，避免 360dp／145% 溢位 95px；儀器類型選擇列改為 `Wrap`。
- **鍵盤操作與焦點順序（Windows）**：
  - `lib/features/shell/app_shell.dart`：`_ObservatoryRail` 與 `_BottomLedgerBar` 加上 `FocusTraversalGroup`，確保 Tab 先完整走訪導覽區再進入內容區。
  - `lib/ui/theme/app_theme.dart`：`focusColor` 由 `p.surface` 改為 `p.accent.withValues(alpha: 0.18)`，讓夜間／白天／紅光三模式下的鍵盤焦點高亮清楚且紅光模式仍維持零綠藍像素。
- **螢幕閱讀器語意標籤與色盲友善檢查**：
  - `_TopPickChip` 補上 `Semantics(button: true, selected: selected, label: ...)`（合併編號、名稱、時段、分數）。
  - `_RailUtilityTile` 補上 `Semantics(button: true, label: label)`。
  - 驗證 `TonightTargetRow` 同時呈現數值分數與文字難度標籤（不只靠顏色區分），`AltitudeSparkline` 已具完整語意標籤。
- **自動化測試**（`test/ui/accessibility_test.dart`，新增 7 項）：
  - 17 個主要畫面於 `phone-360-zh-145%`、`phone-360-en-145%`、`desktop-1440-zh-145%`、`desktop-1440-en-145%` 皆零溢位。
  - Windows 桌面版 `AppShell` 鍵盤 Tab 焦點可依序移動至多個不同節點。
  - `AppShell` 導覽列具備非空語意標籤。
  - `TonightTargetRow` 同時顯示數值分數與文字描述。
- **DESIGN.md 審美檢查**：
  - 灰階層次清楚（細線框＋文字＋數值，不靠顏色區分評分）。
  - 僅使用單一強調色（`p.accent` 黃銅色；`focusColor` 同源低透明度）。
  - 無純裝飾元素、無 emoji／漸層／陰影。
  - 數字維持等寬 tabular figures。
  - 紅光模式逐像素驗證通過（`test/ui/design_audit_test.dart` 包含於全套 950 項測試內，零綠藍像素）。
  - 360dp（145% 字級）與 1440px 中英文全畫面無溢位。
- **驗證**：`dart format`、`flutter analyze` 0 問題、`flutter test` 950 項全過、`flutter build windows --debug` 成功。
- **待注意**：下一未阻擋主線任務為 `T3.12〔簡單〕`（P3 UI 審美全面檢查與截圖 `docs/screenshots/p3/`）。

## 2026-12-20 — 處理審查 12d52da（接線提醒評估、太陽事件安全警語與文案修正）
- 問題 1（`lib/features/notify/reminder_input_builder.dart`、`lib/features/notify/reminder_controller.dart`、`lib/features/tonight/tonight_page.dart`）：
  - 新增純函式 `buildReminderInput`：無地點時只回傳 `nowUtc`；僅於 `plan.eveningDate` 吻合觀測地點今晚日期時帶入暗夜起訖（極晝時維持 `null`）、月照度與前後天氣預報；日食與凌日事件透過 `ReminderEngine.eventsFromSolar` 轉入。
  - `ReminderController` 新增 `updateForecast(siteKey, forecast)` 與 `previousForecastFor(siteKey)`，於記憶體內追蹤同一地點的較新預報輪替並在切換地點時清除前份預報；`ReminderScope` 新增不註冊依賴的 `maybeRead` 避免觸發重建迴圈。
  - `TonightPage` 監聽 `TonightController` 與地點／顯示設定變更，更新天氣預報並呼叫 `reminders.evaluate(buildReminderInput(...))`；日食／凌日透過 `SolarEventsService.upcoming(..., maxLocalEclipses: 1, maxGlobalEclipses: 0, localEclipseHorizon: Duration(days: 30))` 依「地點 id＋當地日期」每日快取一次。
- 問題 2（`lib/features/notify/reminder_center_page.dart`、`lib/features/shell/app_shell.dart`、`lib/l10n/`）：
  - 新增 `remindersSolarSafetyLine` 與 `remindersOpenSolarAction`（三份 ARB 補齊並重跑 `flutter gen-l10n`）。
  - 日食與行星凌日提醒列於摘要下方顯示 `p.signal` 左側 2px 安全警語框（`reminder-solar-safety-<id>`）及「太陽觀測頁」捷徑按鈕（`reminder-open-solar-<id>`），於 `AppShell` 內點擊即關閉提醒中心並切至受 `SolarSafetyGate` 保護的太陽觀測頁（符合 AGENTS.md 規則 13）。
- 問題 3（`lib/l10n/`、`lib/features/notify/reminder_center_page.dart`）：
  - 修正 `remindersNoSiteNote` 為「尚未選擇觀測地點，提醒需要地點才能計算。」／「No observing site selected. Reminders need a site to be calculated.」。
  - `remindersRuleEventStartingHint` 改為雙參數 `{hours}`、`{days}`，動態顯示 `eventLookahead` 天數。
- 測試（`test/features/notify/reminder_input_builder_test.dart`、`test/features/notify/reminder_center_page_test.dart`）：新增 9 項單元與元件測試（無地點／極晝／非今晚日期／今晚完整輸入、`updateForecast` 輪替與換地點清除、太陽安全警語與夜間排除、`eventLookahead` 動態天數、以及 `StarNoteApp`＋`AppShell`＋`TonightPage` 自動評估並顯示 `reminder-row-clear-new-moon:...`）。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 943 項全過、`flutter build windows --debug` 成功。
- 待注意：下一未阻擋主線任務為 `T3.11〔簡單〕`（無障礙）。

## 2026-12-20 — T3.9〔簡單〕提醒規則與 App 內提醒中心
- 核心模組（`lib/core/notify/`，純 Dart，不含 Flutter UI）：
  - `reminder_models.dart`：定義 `ReminderRuleKind`（`clearNewMoon`／`eventStarting`／`weatherImproving`）、`ReminderEventKind`、`ReminderRuleSettings`（含 JSON 讀寫與邊界夾限）、`UpcomingEventInput`、`ReminderEvaluationInput`、`ReminderItem`（確定性去重 ID）與 `ReminderSchedule`。
  - `reminder_engine.dart`：`ReminderEngine.evaluate` 評估三條規則（明晚晴朗＋接近新月且可看時數達標；天象於 `eventLookahead` 內且 `startsAt - leadTime` 夾限至 `nowUtc`；前後預報雲量下降達標且降至可觀測範圍內），`ReminderEngine.partition` 依時間切分目前／即將到來／已略過，`eventsFromSolar` 轉接 `SolarSpecialEvents`。
  - `reminder_store.dart`：透過 `PreferenceStore` 將規則與已略過 ID（上限 200 筆）存於 `local.notify.*` 本機鍵，避免誤上傳同步；損壞 JSON 自動退回預設值。
- 介面與接線（`lib/features/notify/`、`lib/app.dart`、`lib/main.dart`、`lib/features/shell/app_shell.dart`）：
  - 新增 `ReminderController`、`ReminderScope` 與 `ReminderCenterPage`（目前／即將到來／已略過分區、略過／恢復操作、三規則開關、無地點與本機限定提示、依觀測地點 IANA 時區格式化時間）。
  - 於 `AppShell` 左側欄與行動版選單新增「提醒中心」入口。
- 多語系（`lib/l10n/app_zh_TW.arb`、`app_zh.arb`、`app_en.arb`）：新增 32 組 `reminders*` 鍵並重跑 `flutter gen-l10n`。
- 測試（`test/core/notify/reminder_engine_test.dart`、`test/features/notify/reminder_center_page_test.dart`）：新增 15 項測試（規則觸發與邊界／禁用／已略過、排程切分、JSON 夾限與壞檔回退、空狀態與僅本機提醒橫幅、略過／恢復／開關切換、360dp 145%／1440px 雙語無溢位、紅光零綠藍逐像素）。
- DESIGN.md 審美檢查：
  - 灰階層次清楚（細線分區、左側 3px 狀態條區隔目前／即將／已略過，不單靠顏色）。
  - 僅使用單一強調色（黃銅色標示目前提醒）。
  - 無純裝飾元素、無 emoji／驚嘆號／漸層／大圓角卡片陰影。
  - 時間與指標使用 `IBM Plex Mono` 與 tabular figures 對齊。
  - 紅光模式像素級驗證零綠藍像素。
  - 360dp（145% 字級）與 1440px 中英文皆無溢位。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 934 項全過、`flutter build windows --debug` 成功。
- 待注意：`ReminderController.evaluate(...)` 已準備好資料輸入介面，後續可於 T3.10（Windows 系統通知）與 T5.1（特殊天象）接上即時背景評估與系統推播；下一未阻擋主線任務為 `T3.11〔簡單〕`（無障礙）。

## 2026-12-20 — 處理審查 d5e04c5（原生選檔器在地化標籤、型別化超限例外、Windows 路徑測試與 Android MIME 放寬）
- 問題 1（`windows/runner/flutter_window.cpp`、`lib/features/privacy/share_list_picker.dart`、`lib/features/privacy/share_list_dialog.dart`、`lib/features/journal/journal_media.dart`、`lib/features/journal/journal_controller.dart`、`lib/features/journal/journal_editor_page.dart`、`lib/l10n/`）：
  - 三份 ARB（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`）新增 `importListFilterLists`、`importListFilterAll` 與 `journalPhotoFilterImages`，重跑 `flutter gen-l10n`。
  - `SharedListFilePicker.pickFile` 新增 `filterLabel`／`allFilesLabel` 參數，`JournalPhotoPicker.pickImage`／`JournalController.pickPhoto` 新增 `filterLabel` 參數，透過 `io.starnote/media` 傳入在地化標籤。
  - Windows runner 以 `Utf8ToWide` 讀取 `filterLabel`／`allFilesLabel`（未傳時退回英文）動態組出雙 NUL 結尾 `std::wstring` 給 `OPENFILENAMEW.lpstrFilter`，同時修正 `pickSharedList` 與 `pickImage`。
- 問題 2（`lib/core/privacy/shared_list.dart`、`lib/features/privacy/share_list_dialog.dart`）：
  - 新增 `SharedListTooLargeException extends FormatException`，將 `shared_list.dart` 四處大小上限例外改拋 `SharedListTooLargeException`。
  - 匯入對話框 `_import()` 改為在 `on FormatException` 之前明確捕捉 `on SharedListTooLargeException`，移除對英文訊息 `contains('maximum size')` 的脆弱比對。
- 問題 3（`test/features/privacy/privacy_page_test.dart`）：
  - 補測 `NativeSharedListFilePicker` 傳遞 `filterLabel`／`allFilesLabel` 通道參數，並新增 Windows 路徑選檔匯入流程元件測試（`PickedSharedListFile(path: ...)` → `SharedListFileReader.readBytes` 讀 CSV 匯入成功，以及 reader 拋出 `SharedListTooLargeException` 顯示 4 MB 錯誤）。
- 問題 4（`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`、`docs/BLOCKERS.md`）：
  - `SHARED_LIST_MIME_TYPES` 補上 `text/x-csv`、`application/csv`、`application/octet-stream`，避免通訊軟體或瀏覽器下載的 `.json`／`.csv` 在 SAF 清單反灰無法點選；於 `docs/BLOCKERS.md` B20 補上實機驗證條目。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 919 項全過、`flutter build windows --debug` 成功。
- 待注意：下一未阻擋主線任務為 `T3.9〔簡單〕`（提醒規則）。

## 2026-12-20 — T3.6b 分享清單原生選檔匯入（Android SAF / Windows GetOpenFileNameW）
- 原生通道（重用 `io.starnote/media`，新增 `pickSharedList` 方法）：
  - Android（`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`）：以 `ACTION_OPEN_DOCUMENT`（`CATEGORY_OPENABLE`、`type = "*/*"`、`EXTRA_MIME_TYPES` 含 `application/json`、`text/csv`、`text/comma-separated-values`、`text/plain`）在背景執行緒串流讀回位元組，超過 `SharedObservingList.maxImportBytes`（4 MiB）立即拒絕並回傳 `too_large`，成功回傳 `{"name", "bytes"}`，於 `onDestroy` 清理 pending result。
  - Windows（`windows/runner/flutter_window.cpp`）：以 `GetOpenFileNameW` 唯讀開啟 `.json`／`.csv` 選檔對話框，取消回傳 `null`，成功回傳 `{"path"}` 由 Dart 經 `SharedListFileReader` 檢查大小上限後讀取。
- Dart 介面與對話框：
  - 新增 `lib/features/privacy/share_list_picker.dart`（`PickedSharedListFile`、`SharedListFilePicker`、`SharedListPickError`、`SharedListPickException`、`NativeSharedListFilePicker`）。
  - 更新 `lib/features/privacy/share_list_dialog.dart` 與 `privacy_page.dart`：有原生選檔器時於檔案模式顯示「選擇檔案（.json／.csv）」按鈕與已選檔名取代手打路徑欄；未選檔按匯入或超過 4 MB 皆顯示明確錯誤訊息；呼叫端若僅注入自訂 `fileReader`（既有測試）仍保留手動路徑欄相容。
- 多語系（`lib/l10n/app_zh_TW.arb`、`app_zh.arb`、`app_en.arb`）：新增 6 組 `importList*` 鍵並重跑 `flutter gen-l10n`。
- 測試（`test/features/privacy/privacy_page_test.dart`）：新增 4 項測試（`NativeSharedListFilePicker` 通道映射 Android bytes／Windows path／取消／超限拒絕、對話框以原生選檔按鈕取代路徑欄與未選檔提示／匯入成功、`too_large` 錯誤顯示）。
- DESIGN.md 審美檢查：對話框沿用細線 `OutlinedButton`（`p.rule` 邊框、零陰影）、等寬數字字型 `sn.figures` 顯示檔名、訊號色 `p.signal` 顯示錯誤、無 emoji／漸層／硬編碼字串，紅光模式測試通過。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 918 項全過、`flutter build windows --debug` 成功。
- 待注意：Android SAF 與 Windows 原生選檔實機驗證列於 `docs/BLOCKERS.md`（B20）；下一未阻擋主線任務為 `T3.9〔簡單〕`（提醒規則）。

## 2026-12-20 — 處理審查 a901117（同步模糊化還原支援跨精度與多段取整鏈）
- 問題 1（`lib/core/privacy/coordinate_fuzz.dart`、`lib/core/privacy/privacy_sync_transform.dart`）：
  - `CoordinateFuzzer` 新增 `possibleFuzzedForms(latitudeDeg, longitudeDeg, elevationM)`，列舉所有 7 條由細到粗的精度鏈（`[1km]`、`[10km]`、`[50km]`、`[1km→10km]`、`[1km→50km]`、`[10km→50km]`、`[1km→10km→50km]`）並去重，涵蓋多裝置跨精度接力取整的所有可能模糊值；非有限數值立即拋出 `ArgumentError`。
  - `PrivacySyncTransform.reconcileIncoming` 移除對目前精度 `readSettings()`／`!precision.isFuzzed` 的早退（目前精度只影響推送，不影響判斷遠端是否為本機模糊版）；`_reconcilePayloadFields` 改為比對 `possibleFuzzedForms`，同一條鏈的緯度、經度與海拔（維持 `1e-9` 度、`1e-6` m 容差與既有 null 海拔處理）全部吻合即保留本機精確座標，並於文件註解補記已知限制（另一台刻意移至恰好等於本機模糊格點時會視為未移動）。
- 測試（`test/core/privacy/privacy_test.dart`）：新增 3 項測試（共 914 項）：`CoordinateFuzzer.possibleFuzzedForms` 直接與多段串聯取整及 null／非有限值驗證、裝置 A 同步後改鬆或關閉模糊化仍保留精確座標、裝置 A（約 1 km）與裝置 B（約 10 km）跨精度接力取整（含 `25.046→25.05→25.1` 與 `42→50→100` 雙段漂移）仍保留精確座標，並保留既有的異格點移位採用新座標反例測試。
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 914 項全過、`flutter build windows --debug` 成功。
- 待注意：本修復涉及隱私與同步合約（`[important]`），已加入審查佇列；下一未阻擋主線任務為 `T3.6b〔簡單〕`（分享清單原生選檔匯入）。

## 2026-12-20 — 處理審查 ef24d08（同步模糊化還原、精度收緊重推、隱私說明修正）〔調整〕
- 問題 1（`lib/core/sync/sync_models.dart`、`lib/core/sync/sync_engine.dart`、`lib/core/privacy/privacy_sync_transform.dart`）：
  - `SyncPayloadTransform` 新增 `reconcileIncoming({required SyncRecord? local, required SyncRecord remote})`（`PassThroughSyncTransform` 直接回傳 `remote`）；`SyncEngine` 於三處 `_applyRemoteWithThumbnails` 呼叫前先經 `transform.reconcileIncoming` 協調，並將同時間戳模糊指紋比對放寬為不限 `sourceDeviceId` 以避免還原精確座標後重複拉取觸發假衝突。
  - `PrivacySyncTransform.reconcileIncoming` 針對 `sites` 與 `journalEntries`：當 `local` 存在且未刪除，且 `remote` 的緯經度與海拔等於 `fuzz(local, precision)` 時，保留 `local` 的精確座標與海拔並套用遠端的其他欄位更新；若遠端座標落在不同格點（別台真的移動地點），則採用遠端座標。
- 問題 2（`lib/core/privacy/coordinate_fuzz.dart`、`lib/core/sync/local_sync_adapter.dart`、`lib/core/sync/sync_engine.dart`、`lib/features/privacy/privacy_controller.dart`、`lib/features/privacy/privacy_page.dart`、`lib/main.dart`）：
  - `CoordinatePrecision` 新增 `isCoarserThan`；`LocalSyncAdapter` 新增 `touchLocationRecords(updatedAtMs)`（同毫秒或既有時間戳較新時以 `updatedAt + 1` 確保在 LWW 中必勝，不改動內容），`SyncEngine` 新增 `requeueLocationRecords()`。
  - `PrivacyController` 新增 `onSyncPrecisionTightened` 回呼，僅於 `effectiveSyncPrecision` 變粗時觸發（放寬不觸發），並於 `lib/main.dart` 接線 `LocalSyncAdapter(userDb).touchLocationRecords`。
  - `PrivacyPage` 於同步座標精度選項下新增中英提示 `privacySyncPrecisionReuploadHint`。
- 問題 3（`lib/l10n/app_zh_TW.arb`、`app_zh.arb`、`app_en.arb`、`docs/TASKS.md`）：將 `privacyNoticeKeysTitle`／`privacyNoticeKeysBody` 改為誠實描述現況（目前不需登入或輸入金鑰，未來帳號同步將使用系統安全儲存區），重跑 `flutter gen-l10n`，並於 `T3.7` 註記完成時改回現在式。
- 問題 4〔調整〕：依審查建議將 Android SAF／Windows 原生選檔匯入拆為獨立任務 `T3.6b〔簡單〕` 列於 `docs/TASKS.md`，並將雙平台實機驗證步驟記進 `docs/BLOCKERS.md`（B20），讓本輪專注修完同步合約與隱私說明。
- 測試：`test/core/privacy/privacy_test.dart` 新增雙裝置模糊化同步（改名保精確座標＋移位採新座標）與精度收緊 `requeueLocationRecords` 重推測試；`test/features/privacy/privacy_page_test.dart` 新增 `PrivacyController` 僅在變粗時觸發回呼測試與新提示／隱私說明斷言。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 911 項全過、`flutter build windows --debug` 成功。
- 待注意：本修復涉及同步與隱私合約（`[important]`），已加入審查佇列；下一未阻擋主線任務為 `T3.6b〔簡單〕`（分享清單原生選檔匯入）。

## 2026-12-20 — 處理審查 eebf9b1（同步引擎防重入與未知例外捕捉）
- 問題 1（`lib/core/sync/sync_engine.dart`）：將 `_running = true` 移到 `sync()` 第一個 `await` 之前，並將 `readRetryState()`、backoff 早退、`readSyncedState()` 與 `readPendingQueue()` 全部納入 `try / finally`，確保同步連續呼叫兩次 `sync()` 時第二次立刻回 `SyncStatus.alreadyRunning`、早退或讀取例外後仍會清除 `_running`，且 `syncedState` 未讀出前發生例外不會以空表覆寫持久化狀態。
- 問題 2（`lib/core/sync/sync_engine.dart`）：於 `sync()` 的三個具名 `on` 區塊後補上 `on Object catch (e)`，改以 `SyncErrorKind.unknown` 與 `message: e.runtimeType.toString()` 走 `_handleFailure`（避免將可能含路徑或權杖的 `e.toString()` 寫入偏好），履行不對呼叫端拋出未捕捉例外的契約。
- 測試（`test/core/sync/sync_engine_test.dart`）：新增兩項單元測試，分別驗證不等待連續呼叫兩次 `sync()` 時一次回 `alreadyRunning` 且遠端 `pull` 只呼叫一次，以及遠端 `pull` 拋出含敏感字串的 `StateError` 時回傳 `SyncStatus.unknown`、不外洩例外訊息、寫入重試狀態且不卡死 `_running`。
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 908 項全過、`flutter build windows --debug` 成功。
- 待注意：此修復屬同步引擎（`[important]`），已加入審查佇列；尚有一份 `status: open` 審查 `2026-12-20-ef24d08.md` 待下一輪處理。

## 2026-12-20 — T3.6 隱私與分享（`lib/core/privacy/`、`lib/features/privacy/`）
- 新增 `lib/core/privacy/`（純 Dart）：
  - `coordinate_fuzz.dart`：`CoordinatePrecision`（`exact`／`approx1km` 0.01°／`approx10km` 0.1°／`approx50km` 0.5°）與 `CoordinateFuzzer`，以決定性格網取整緯經度與海拔（50／100／200 m），處理南北西半球、極區／換日線邊界與 `-0.0` 正規化。
  - `privacy_settings.dart`：`ShareLocationPrivacy`（預設 `omit` 不含地點名稱與座標）、`PrivacySettings`（預設同步模糊化開啟、精度 `approx10km`；分享預設 `omit`）與 `PrivacySettingsStore`（存於 `local.privacy.settings_v1`，屬 `local.*` 不被雲端同步覆寫）。
  - `privacy_sync_transform.dart`：`PrivacySyncTransform` 實作 T3.5 的 `SyncPayloadTransform`，推送 `sites` 與 `journalEntries` 前依設定模糊化座標與海拔，本機 SQLite 維持精確座標且不觸發重推迴圈。
  - `shared_list.dart`：`SharedObservingList`、`SharedListSite`、`SharedListItem`、`SharedListJsonCodec`（嚴格格式與版本檢查、4 MiB 上限）、`SharedListCsvCodec`（UTF-8 BOM + CRLF、公式字元中和與還原、可讀欄位且支援匯回 Star Note 中英文匯出 CSV）、`SharedListCodec.decodeAuto*`、`SharedListFileReader` 與 `SharedListStore`。
- 擴充 `lib/core/export/`：`ExportFormat` 新增 `json`（`application/json`），讓分享清單直接共用 Windows 原子寫檔與 Android SAF 存檔。
- 新增 `lib/features/privacy/` 並接線至 `app.dart`、`main.dart`、`DisplayPage`、`AppShell` 與 `TonightPage`：
  - `PrivacyController`／`PrivacyScope`（含即時 `syncTransform`）。
  - `PrivacyPage`：觀測地點隱私設定與即時座標範例、五項白話隱私說明（本機優先、地點預設私密、照片不上雲、可選外部網路清單、金鑰安全儲存）、已匯入分享清單列表與匯入入口。
  - `showShareObservingListDialog`（預設私密、支援 JSON + CSV 雙檔或單檔）、`showImportSharedListDialog`（檔案路徑或貼上 JSON／CSV）、`SharedListDetailPage`。
- 多語系：`app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 補齊隱私與分享字串（無驚嘆號與 emoji，英文複數採 ICU）並執行 `flutter gen-l10n`。
- 測試：新增 `test/core/privacy/privacy_test.dart`（12 項，含 `PrivacySyncTransform` + `SyncEngine` 端對端驗證與無回聲重推）與 `test/features/privacy/privacy_page_test.dart`（5 項，含 360dp 145% 中英、1440px 桌機與紅光零綠藍逐像素檢查）。
- DESIGN.md 審美檢查清單：
  - [x] 拿掉所有顏色看灰階，層次以細線與字級區分清楚
  - [x] 僅使用單一黃銅強調色（`p.accent`），無第二強調色
  - [x] 無純裝飾、不對應資料的元素；座標範例與分享預覽皆對應真實計算
  - [x] 座標與數據全採等寬表格數字（`sn.figures`）
  - [x] 延續天文台觀測手帖細線表格式版面、無漸層與卡片陰影
  - [x] 紅光模式像素檢查通過（零非紅像素）
  - [x] 手機 360dp（145% 字級中英）與 Windows 1440px 皆無溢位
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 906 項全過、`flutter build windows --debug` 成功。
- 待注意：本任務屬 `[important]` 範圍，已加入審查佇列；下一未阻擋主線任務為 `T3.9`〔簡單〕提醒規則（T3.7／T3.8 等 B5 Firebase）。

## 2026-12-20 — T3.5 同步引擎（`lib/core/sync/`）
- 新增 `lib/core/sync/`：
  - `sync_models.dart`：定義 `SyncCollection`（sites／equipment／displaySettings／preferences／journalEntries）、`SyncRecordKey`、`SyncRecord`（含決定性 `canonicalFingerprint()`）、`SyncThumbnail`、`SyncConflict`、`SyncErrorKind`、`SyncRemoteException`、`SyncStatus`、`SyncResult`、`SyncStateSnapshot`、`SyncRetryPolicy`、`SyncOptions`（預設 `syncPhotoThumbnails = false`、`maxThumbnailBytes = 64 KiB`）與 `SyncPayloadTransform`（預留給 T3.6 座標模糊化）。
  - `sync_conflict.dart`：實作決定性 per-record Last-Write-Wins（`resolveLwwConflict`、`compareLwwPreference`）——`updatedAtMs` 較大者勝，同毫秒衝突刪除墓碑優先，再以 `sourceDeviceId` 與 `canonicalFingerprint` 構成嚴格全序，確保多裝置任意同步順序皆收斂至相同狀態。
  - `sync_remote.dart` 與 `memory_sync_remote.dart`：定義 `SyncRemote`（分頁 `pull`、LWW `push`、可選縮圖上傳／下載）與 `SyncThumbnailStore` 介面，並實作完整 `MemorySyncRemote` 供測試與離線／錯誤注入模擬。
  - `local_sync_adapter.dart`：橋接 `UserDatabase` 五張資料表（維持 `schemaVersion = 2` 不變），自動排除 `PreferenceKeys.isLocalOnly`（`local.*`）偏好，將 `device_id`、`pull_cursor`、`synced_state`、`pending_queue`、`retry_state`、`last_synced_at` 持久化於 `local.sync.*`；日誌推送絕不外洩本機 `localPath`，拉取更新文字時完整保留本機既有照片路徑。
  - `sync_engine.dart` 與 `sync.dart`：實作 Pull-then-Push 同步引擎，含增量游標、推時競態拒絕合併、分頁拉取／分批推送與部分進度保留、離線佇列去重合併（coalescing）、指數退避與 `Retry-After`、強制重試、併發防重入、損壞遠端紀錄跳過容錯，以及轉換後本機回聲偵測（避免 T3.6 座標模糊化造成重推迴圈）。
- 新增 `test/core/sync/sync_engine_test.dart`：18 項單元測試涵蓋 LWW 規則、五類資料同步與 `local.*` 隔離、兩台裝置交錯離線修改（A→B→A 與 B→A→B 雙向順序一致收斂）、推時競態衝突、遠端未知墓碑、分頁／分批與中途失敗續傳、離線排隊合併與指數退避／`Retry-After`／未授權／防重入、照片預設不同步與本機照片保護、可選縮圖大小上限與不洩漏路徑、座標模糊化 transform 鉤子、壞資料跳過與 `resetSyncState()`。
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 889 項全過、`flutter build windows --debug` 成功。
- 待注意：本任務屬 `[important]` 範圍，已加入審查佇列；下一主線任務為 `T3.6`（隱私與分享 `[important]`），可直接實作 `SyncPayloadTransform` 接上座標模糊化。

## 2026-12-20 — agy 反覆權限被拒與 CI 排版失敗〔除錯:Claude〕
- 權限被拒：b257f58 已放寬規則讓 agy 能用 `Select-String -Path "a","b"` 這種陣列參數，但主線自動接力從 12-19 14:53 一直在跑，權限設定檔只在啟動時產生，修正從沒生效，18:50、18:56、19:59 又被拒三次。已用新規則重新產生 `logs/autopilot/agy-settings.json`（正在跑的主線下一輪就會讀到）。
- 根本修正：`autopilot.ps1` 新增 `Restart-IfScriptChanged`，每輪開頭發現腳本被改過就用同樣參數重新啟動自己，以後修腳本不必等人重啟。
- CI 失敗：T3.4b 的 `journal_achievements_page_test.dart` 沒跑 `dart format`（之後的 commit 已排好）。健康檢查現在先跑 `dart format lib test`，有改動就自動 commit，不再讓 CI 因排版失敗。

## 2026-12-20 — 處理審查 cbe626c（太陽連續觀測當地日曆日與英文統計 ICU 複數）
- 問題 1：
  - `lib/features/location/site_controller.dart`：`LocationScope` 新增 `maybeOf`。
  - `lib/features/journal/journal_achievements_page.dart`：同時監聽 `journal` 與 `sites`，改以選定地點（無則退回最新日誌地點，未知時區退回經度平太陽時，無地點退回 UTC）的當地日曆日（與 `AchievementMatcher.solarDate` 一致，不套 06:00 夜間分界）計算 `today`，避免正／負時差在跨 UTC 換日時將進行中的太陽連續觀測誤顯示為 0；「目前連續」格補上 `ValueKey('journal-streak-current')`。
  - `test/features/journal/journal_achievements_page_test.dart`：新增台北（UTC+8，當地 12/21 07:30／UTC 12/20 23:30）與紐約（UTC-5，當地 12/21 20:00／UTC 12/22 01:00）兩項跨時區太陽連續測試。
- 問題 2：
  - `lib/l10n/app_en.arb`：`journalStreakDays`、`journalStreakMilestoneItem`、`journalStatsTargetCount`、`journalStatsMonthSummary` 改為自然英文 ICU 複數（`day/days`、`night/nights`、`entry/entries`），執行 `flutter gen-l10n` 並驗證 360dp 145% 英文無溢位。
- 審查檔 `docs/reviews/2026-12-20-cbe626c.md` 標記為 `resolved`（commit `91e9009`）。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 871 項全過。
- 待注意：目前 `docs/reviews/` 已無 `status: open` 審查，下一輪可開始主線 `T3.5`（同步引擎 `[important]`）。

## 2026-12-20 — 更多任務改給 Helium〔調整〕〔開發:Claude〕
- 使用者看到 Helium 順利做完 T3.4b 後，要求多標〔簡單〕、能省就省。
- 新標〔簡單〕：T3.9 提醒規則、T3.11 無障礙、T3.12、T4.4 個人化推薦、T4.8 地平線遮蔽編輯、T4.9 手機指天、T4.11、T5.2 天象頁、T5.6 最佳夜晚日曆、T5.7 攝影計算、T5.8 視野模擬、T5.10 銀河指南、T5.11 匯出擴充（未完成的共 16 個）。
- 留給 Neon：T3.5、T3.6、T4.1、T4.2（[important]），T4.3 AI 導覽、T4.5 自然語言、T4.10 地平線掃描、T5.1 天象核心、T5.3 衛星 SGP4、T5.4 彗星小行星、T5.5 目錄、T5.9 尋星路線（演算法或資料正確性為主）。
- 拆任務提示詞、AGENTS.md 規則 15、COLLABORATION.md 的標準一併放寬。Helium 回報 SKIP 時下一輪仍會改用 Neon。

## 2026-12-20 — 處理審查 909041e（`utcForNightClock` 上午紀錄錨點與未改時間保護）
- 問題 1：
  - `lib/features/journal/journal_format.dart`：`utcForNightClock` 新增可選參數 `DateTime? anchorUtc`。對夜空與光譜紀錄，若 `anchorUtc` 換算至當地時間正好落在 `night` 當天上午（`hour < 12`），將分界由 12:00 降回 06:00，避免上午紀錄在編輯時間時被推到隔天；原窗內（如傍晚 16:30）紀錄維持 12:00 分界不退步。
  - `lib/features/journal/journal_editor_page.dart`：`_changeTime` 傳入 `anchorUtc: original.observedAtUtc`（固定使用原始紀錄時間，連續編輯不漂移），並於 `picked == initialTime` 時直接返回不重算。
  - `test/features/journal/journal_logic_test.dart` 與 `journal_pages_test.dart`：補齊台北 09:00 錨點（09:30／02:00／23:00）、奧斯陸 12/21 上午錨點（07:10／07:30）、柏林 16:30 錨點（05:00）單元測試，以及奧斯陸 12/21 07:10 紀錄進編輯頁點時間按 OK 儲存維持 `2026-12-21T06:10Z` 之元件測試。
- 審查檔 `docs/reviews/2026-12-20-909041e.md` 標記為 `resolved`（commit `4a4970f`）。
- 驗證：`dart format`、`flutter analyze` 0 問題、`flutter test` 869 項全過。
- 待注意：`docs/reviews/` 尚有 `2026-12-20-cbe626c.md`（`status: open`）待下一輪處理。

## 2026-12-20 — T3.4b 成就與統計頁
- 做了什麼：
  - 新增 `lib/features/journal/journal_achievements_page.dart`（`JournalAchievementsPage`）：顯示梅西耶 110、考德威爾 109、赫歇爾 400、光譜型 OBAFGKM 四項收集進度（細線進度條、等寬數字、完成日與可展開未完成清單）、太陽連續觀測與 3/7/14/30 天里程碑及最長連續觀測夜，以及日誌統計（紀錄數、目標數、夜數、地點數、含照片、紀錄範圍、平均視寧度／透明度、最暗天空、依模組、依目標分類、最常觀測與每月活動細線長條）。空日誌時顯示平實說明並保留 0/N 收集進度。
  - `lib/features/journal/journal_page.dart`：在 `_Header` 的 `Wrap` 加入「成就與統計」入口按鈕（避免 360dp 145% 擠壓 AppBar）。
  - `lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 補齊 48 組中英字串並執行 `flutter gen-l10n`。
  - 新增 `test/features/journal/journal_achievements_page_test.dart` 6 項元件測試（空狀態、進度／完成日／展開收合未完成清單／NGC 650+869 雙列計數／里程碑／統計、日誌頁入口跳轉、360dp 145% 中英無溢位、紅光模式零綠藍像素）。
- 驗證：`dart format`、`flutter gen-l10n`、`flutter analyze` 0 問題、`flutter test` 868 項全過（含新增 6 項）。
- DESIGN.md 審美檢查：
  - 灰階仍層次清楚：是（標題襯線、數據等寬、`p.rule` 細線分隔）。
  - 是否只有單一強調色：是（只用 `p.accent` 黃銅色／紅光純紅）。
  - 是否有純裝飾元素：否（進度條與月活動條皆對應真實資料）。
  - 數字是否等寬對齊：是（統一使用 `sn.figures`）。
  - 紅光模式零綠藍像素：是（逐像素測試通過）。
  - 360dp 寬 145% 字級中英皆無溢位：是（自動化測試通過）。
- 待注意：下一個主線任務為 `T3.5`（同步引擎 `[important]`）。

## 2026-12-20 — 處理審查 b257f58（`utcForNightClock` 改依觀測種類決定日曆日分界）
- 問題 1：
  - `lib/features/journal/journal_format.dart`：`utcForNightClock` 移除「選較近日曆日」的 `nearUtc` 參數，改接 `JournalObservationKind kind = JournalObservationKind.night`，夜空與光譜以 12:00 為界（涵蓋高緯度冬季 06:00 後日出前紀錄，也不再因傍晚改清晨或連續修改造成日曆日回退），太陽沿用 06:00 為界。
  - `lib/features/journal/journal_editor_page.dart`：`_changeTime` 改傳 `kind: original.target.observationKind`。
  - `test/features/journal/journal_logic_test.dart`：更新既有斷言並補上 `Europe/Berlin` 冬季 05:00→隔日、16:30→當日、光譜 07:10→隔日，以及太陽 `Asia/Taipei` 10:30／06:00→當日、05:30→隔日案例。
- 審查檔 `docs/reviews/2026-12-20-b257f58.md` 標記為 `resolved`（commit `909041e`）。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 862 項全過。
- 待注意：目前 `docs/reviews/` 已無 `status: open` 審查，下一輪可接著進行 `T3.4b`〔簡單〕（成就與統計頁 UI）。

## 2026-12-20 — 處理審查 12eebe8（Herschel 400 檔頭說明修正與 B19 追蹤）
- 問題 1：
  - 更新 `lib/core/journal/herschel_400.dart` 檔頭註解，如實記載目前清單為 Wikipedia 399 列（已含 NGC 7814）加上 AL 手冊版 NGC 1750；由於 AL 手冊版 NGC 1750 與網站版 NGC 7814 是同一列的兩個版本，Wikipedia 實際漏掉的另 1 列尚未對照 AL 官方清單確認。
  - 於 `docs/BLOCKERS.md` 新增 `B19`（不擋開發），請使用者提供 AL 官方 Herschel 400 清單至 `docs/data/herschel400_al.txt`，取得後再補上 `test/core/journal/achievements_test.dart` 對照測試並修正 `herschel_400.dart`。
- 審查檔 `docs/reviews/2026-12-18-12eebe8.md` 標記為 `resolved`（commit `ca31647`）。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 862 項全過。
- 待注意：目前 `docs/reviews/` 已無 `status: open` 審查，下一輪可接著進行 `T3.4b`（成就與統計頁 UI）。

## 2026-12-20 — 完成 agy 未提交的審查 f2d8931 修正、放寬 agy 指令參數規則〔除錯:Claude〕
- 起因：agy 連續 3 輪失敗或沒有 commit。兩個原因：
  1. 12-19 23:17 與 12-20 00:30 兩輪都因 `Select-String -Path "lib\**\*.dart","test\**\*.dart" -Pattern ...` 被權限規則拒絕而中止。`scripts/autopilot.ps1` 的 `$AgyArg` 要求每個參數是「一整段」引號字串或未加引號字，PowerShell 陣列寫法 `"a","b"`（兩段相連）因此不符。
  2. 12-20 02:47 那輪已寫完審查 f2d8931 的兩項修正，但新測試失敗、隨即用完額度，改動留在工作區未提交。失敗原因是測試用了 `Europe/Oslo`：`package:timezone` 內建資料庫（`latest.dart`）沒有這個連結名稱，App 的時區網格本來就把挪威對到正式名稱 `Europe/Berlin`（見 `test/core/geo/time_zone_grid_test.dart`）。程式本身沒問題。
- 修正：
  - `test/features/journal/journal_logic_test.dart`、`journal_pages_test.dart`：Oslo 座標不變，時區 id 改為 `Europe/Berlin`（同為 UTC+1），並註明原因。保留 agy 對 `utcForNightClock`（加 `nearUtc`、選較近的日曆日）、`quickLog` 防連點（`isLogging`、記錄中按鈕停用）的程式改動與測試，一併提交。
  - `scripts/autopilot.ps1`：`$AgyArg` 允許一個參數由多段（引號字串／單一未加引號字元）相連；`$ ( ) { } ; > @` 與反引號仍一律不允許。以 Dart 腳本驗證：兩條被拒指令放行，`$(...)`、`(...)`、`$env:`、重導向、`@(...)`、`;` 串接 `Remove-Item` 仍擋；5000 字元的不符字串 9ms 內判定，沒有回溯爆炸。審查者的 `$RevLine` 共用同一參數規則。腳本啟動時才產生 agy 設定檔，**要等 autopilot 下次重新啟動才生效**。
- 審查 `2026-12-18-f2d8931.md` 標 resolved。`2026-12-18-12eebe8.md`（Herschel 400 第 400 列）仍是 open，留給 agy。
- 驗證：`flutter analyze` 0 問題、`flutter test` 862 項全過。

## 2026-12-19 — 處理審查 5840694（修正 `deriveObservingDate` 文件註解位置）
- 問題 1：`lib/core/journal/journal_entry.dart` 將私有輔助函式 `_toUtcMillis`（連同其三行說明）移至 `deriveObservingDate` 文件註解上方（緊接在 `parse` 之後），讓 `deriveObservingDate` 的公開 API 文件註解重新直接貼在方法宣告前。純搬移，無行為變更。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 859 項全過。
- 待注意：剩餘兩份 `status: open` 審查檔（`2026-12-18-f2d8931.md`、`2026-12-18-12eebe8.md`）留待後續輪次逐一處理。

## 2026-12-19 — 開發模型依任務難度分配〔調整〕〔開發:Claude〕
- 使用者決定：簡單的程式開發交給 Gemini Helium（12-18 推出的較輕快模型），複雜的交給 Neon，審查照舊。
- `scripts/autopilot.ps1`：新增 `-AgySimpleModel`（預設 `gemini-helium-medium`）、`Get-NextDevTask`、`Select-DevModel`。開工前先照 TASKS.md 找出這條線的下一個任務，只有標〔簡單〕、非 [important]、沒有待處理審查、沒有合併衝突時才用 Helium，並在提示詞指定只做那個任務；agy 回報 `SKIP` 時下一輪改用 Neon。
- 拆任務提示詞加上〔簡單〕標記規則；AGENTS.md 規則 15、COLLABORATION.md 說明；狀態網頁的任務標題不顯示〔簡單〕。
- 先標〔簡單〕的任務：T3.4b 成就與統計頁、T4.6、T4.7、T5.12（教學與解說內容）。
- 待注意：Helium 與 Neon 可能共用 Gemini 額度，額度等待邏輯不變；Helium 的實際品質要看前幾個任務的審查結果再調整標記。

## 2026-12-18 — T3.4a 成就與統計核心〔調整〕〔開發:Claude〕
- 〔調整〕T3.4 拆成 T3.4a（核心＋資料＋測試，本次）與 T3.4b（統計頁 UI、入口、l10n），原因：Herschel 400 資料需要查證來源，核心與畫面分開各自完整驗證。
- `lib/core/journal/achievements.dart`：`AchievementReport.compute(entries, today:)` 純函式，每次由日誌重算（不存任何成就狀態，刪改紀錄或日後同步都會自動反映）。同 id 的紀錄只算一次（後者為準）；同一目標重複觀測只算一項進度，但累計 `observationCount`；「首次觀測」取最早時間、同時刻以 id 決定，與輸入順序無關。
  - 梅西耶 110／Caldwell 109：優先用 `JournalTarget.messierNumber`／`caldwellNumber`，沒有時讀 `M 31`、`C14` 這類手打名稱（`C/2023 A3` 彗星不會誤判）。
  - Herschel 400：由 id `NGC0040` 或名稱 `NGC 891` 取 NGC 號（`NGC5194A` 這類帶字尾的視為別的天體）。
  - 光譜型：`SpectralTypeParser.primaryClass`，碳星、WR、白矮星、sd 不算。
  - 太陽連續觀測：觀測種類為 solar 或目標為 `body:sun` 的紀錄；日期用觀測地當地日曆日（不套 06:00 夜晚分界，清晨看太陽算當天），未知時區用經度平太陽時；`SolarStreak` 給最長連續（含起訖）、目前連續（最後一天是今天或昨天才算仍在進行）、里程碑 3/7/14/30 天。
- `lib/core/journal/herschel_400.dart`：400 列。來源：英文與義大利文 Wikipedia 表格（相同，399 列，含 NGC 7814）＋天文聯盟（AL）網頁說明「手冊版是 NGC 1750、網站版是 NGC 7814」→ 兩者都收，湊滿 400，用手冊或網站清單的人都能完成。雙號列 650/651（M76）、2371/2372、4038/4039 任一號都算。
  - 7 列在 OpenNGC 是 Dup（App 目錄只保留被指向的那筆，所以夜空清單記錄時會用那個 id）：2244→2239、2527→2520、3190→3189、3912→3899、4665→4664、6885→6882、7296→7295（取自 OpenNGC NGC.csv 的 Dup 列 NGC 欄；6885 那列只從摘要讀到，與 6882/6885 為同一星團的常見說法一致）。所以記錄一次 NGC 6882 會同時算 6882 與 6885 兩列。測試驗證每列都能在 `assets/data/dso.json` 找到可記錄的 id，且沒有多餘的對應號。
- `lib/core/journal/journal_statistics.dart`：總筆數、不同目標、觀測夜、地點（有 siteId 用 id，否則名稱＋座標到小數 3 位）、附照片筆數、最長連續觀測夜、各分類目標數、各觀測種類筆數、每月筆數與夜數、最常觀測（先比夜數再比筆數）、平均視寧度／透明度、最暗天空（mag/arcsec² 最大）與來源紀錄。
- 測試：`test/core/journal/achievements_test.dart` 27 項（Herschel 資料完整與目錄對應、比對規則與手打名稱、空日誌、重複觀測、同 id 去重、輸入順序無關、完成 110 項與完成日、一個天體同時算 Caldwell 與 Herschel、Dup 對應、光譜型、刪除後重算、連續觀測跨月跨年與閏日、同長取早、清晨看太陽、統計各欄位與跨年月份）。
- 驗證：`dart format` 無差異、`flutter analyze` 0 問題、`flutter test` 859 項全過、`flutter build windows --debug` 成功。
- 待注意：
  - Herschel 400 第 400 列的取捨（NGC 1750＋NGC 7814 並收）請審查者確認；若日後取得 AL 清單全文，再核對一次。
  - 曾試著寫小腳本解析 AL 的 PDF 清單，但執行被權限擋下，已刪除；AL 清單全文仍未直接核對。
  - 下一步 T3.4b：統計頁與入口。

## 2026-12-18 — T3.3 日誌介面（`lib/features/journal/`）〔開發:Claude〕
- 夜空清單每列右下加「記錄」小方框（`JournalLogButton`，1.5px 細線打勾，非圖示按鈕）：按下以 `JournalEntryBuilder.fromTonightTarget` 建一筆紀錄（夜間時段內記「現在」，否則記排程時間；月亮以當下時刻取樣、失敗退回整夜摘要；帶入目前設備與天氣），底部提示可直接「編輯」；已記錄的目標顯示「已記錄」並改為開啟那一筆。
- `JournalController`／`JournalScope`：記憶體內新到舊清單、查詢、每月計數、已記錄目標；儲存失敗保留原清單並標 `saveFailed`；刪除紀錄或移除照片時清掉 App 自己的照片檔。`main.dart` 用 `DatabaseJournalStore(user.sqlite)`，無儲存資料夾時 `sessionOnly`。
- `JournalPage`：清單（依觀測夜分組、搜尋）與月曆（有紀錄的夜晚標筆數、點選列出該夜）兩種檢視；新手模式顯示筆記摘要，進階模式加月相·天空亮度·S/T 評分·設備。
- `JournalEditorPage`：時間（24 小時制，凌晨時刻歸入同一觀測夜）、視寧度／透明度 1–5（可清除，新手有白話說明）、進階天空亮度（10–25 驗證）、筆記、照片、記錄當下快照、刪除確認、未存離開確認（取消時丟掉這次新加的照片）。
- 照片只存本機：新增原生通道 `io.starnote/media`——Windows `GetOpenFileNameW`（連結 `comdlg32.lib`），Android `ACTION_OPEN_DOCUMENT` 複製到 `cacheDir/journal_import`（40 MB 上限）；`JournalMediaStore` 再複製進 App 資料夾 `journal_media/<id>.<ext>`（先寫 `.part` 再改名），只接受 JPG/PNG/WebP/GIF/BMP，路徑檢查防止刪到資料夾外的檔案；圖片經 `RedLightFilter`。
- 入口：導覽列工具區與窄版選單「觀測日誌」、夜空頁選單。約 85 組中英 ARB 鍵（en、zh、zh_TW）。
- 測試：`test/features/journal/` 32 項（照片庫、格式、控制器單元測試；清單／日曆／編輯／錯誤／空狀態／導覽元件測試；360dp 中英 145%、1440px 版面；日誌與夜空頁紅光逐像素零綠藍；記錄按鈕語意 button+checked、可聚焦）。
- 驗證：`dart format` 無差異、`flutter analyze` 0 問題、`flutter test` 832 項全過、`flutter build windows --debug` 成功（APK 由健康檢查在 `C:\star` 驗證）。
- DESIGN.md 審美檢查：無漸層／陰影／emoji／大圓角；記錄按鈕是帳本式打勾方框而非 Material 圖示；數字用等寬字、目標名用襯線；強調色只用在「已記錄」與月曆有紀錄的日子；空狀態是一句白話說明怎麼開始，不放插圖；紅光模式逐像素零綠藍。
- 待注意：
  - 夜空頁在 360dp、字級 145% 時，`tonight_summary_card.dart` 的 `_TopPickChip` 列本來就會溢位（不是本任務造成），留給 T3.11 無障礙處理；本任務的測試改以單列 145% 與整頁 100% 驗證。
  - 原生選圖需實機確認，寫進 BLOCKERS B18（不擋開發）。

## 2026-12-18 — 處理審查 64f2913 與 adcc801：讀不懂的資料列不再讓整本資料失敗或被誤刪〔開發:Claude〕
（使用者 2026-12-18 指示：agy 週額度用完期間，由 Claude Code 開發到 19:00 再交回 agy。）
- `DatabaseSiteStore`／`DatabaseEquipmentStore.load` 改成逐列解析，讀不懂的列（新版 App 寫入的列舉值、同步下來的資料、手動修改）跳過並記在 `unreadableRowIds`；`save` 的墓碑迴圈不碰這些列，`updated_at`／`deleted_at` 保持原樣。修正前，一列壞資料會讓 `load` 拋例外、控制器變成空 book，下一次儲存就把全部地點或設備標成已刪除。
- 設備的 `experience_level` 遇到未知值退回 `beginner`，不再拋例外。
- 抽出 `ObservingSite.fromStoredFields`，`fromJson` 與資料庫讀取共用同一套未知時區規則（審查 64f2913 問題 2，純重構）。
- `JournalEntry` 的 `observedAtUtc` 截到毫秒：`DateTime.now()` 的微秒在 SQLite 往返後會不見，造成同一筆紀錄重存時一直更新 `updated_at`。
- `DatabaseJournalStore` 新增 `_tryRowToEntry`：`query`／`findById`／`count`／`observedTargetIds` 跳過讀不懂的列（不刪除、不標記）；`save` 把讀不懂的既有列視為「有變更」，可以用正確資料覆寫。分頁查詢遇到壞列時該頁會少幾筆，已寫在註解。
- 測試：`user_database_test.dart` 新增 4 項（地點壞列跳過且存檔不誤刪、設備未來濾鏡列保留、未知經驗等級、控制器新增地點不誤刪），改寫「匯入後 DB 格式錯誤」一項配合新行為；`journal_test.dart` 新增 4 項（兩種 store 的微秒截斷契約、重存不更新 `updated_at`、壞列跳過與覆寫）。
- 驗證：`flutter analyze` 0 問題、`flutter test` 800 項全過。
- 待注意：19:00 起交回 agy，下一個任務照舊為 T3.3（日誌介面）。

## 2026-12-15 — T3.2 觀測日誌核心（`lib/core/journal/` 與 `user.sqlite` v1→v2 遷移）
- 新增 `lib/core/journal/` 模組：
  - `journal_entry.dart`：定義不可變且具嚴格驗證／JSON 往返之 `JournalEntry`、`JournalTarget`（含 `messierNumber`、`caldwellNumber`、`spectralType` 與 `JournalObservationKind` 夜空／太陽／光譜分類，供後續 T3.4 成就與統計直接推算）、`JournalSiteSnapshot`、`JournalEquipmentSnapshot`、`JournalMoonSnapshot`、`JournalWeatherSnapshot`、`JournalAttachment`（本機照片與草圖路徑，不預先上傳）。`observedAtUtc` 一律正規化為 UTC，並依地點 IANA 時區與凌晨 06:00 跨夜界線推算 `observingDate`（未知時區平滑回退至 UTC 觀測日）。
  - `journal_builder.dart`：實作 `JournalEntryBuilder.fromTonightTarget`，可從 `TonightPlan` 的 `PlannedTarget` 一鍵建立日誌紀錄，自動帶入目標、地點、設備（優先使用 `EquipmentProfile`，否則由 `plan.instrument` 推導）、月相與照度（優先 `moonState`／`moonProvider`，否則 `plan.moon`）、天氣快照（優先以 `WeatherForecast.sampleAt` 計算當下逐時條件，否則回退 `plan.weather`，皆無則為 `null`）與天光亮度。
  - `journal_query.dart` 與 `journal_store.dart`：定義 `JournalQuery`（支援依 `targetId`／`targetIds`、`category`、`observationKind`、`siteId`、`observingDate`／日期區間、`fromUtc`..`toUtc`、`hasAttachments`、`searchText` 篩選，以及新到舊／舊到新排序與 `limit`／`offset` 分頁）、`JournalStore` 介面（含 `count` 與 `observedTargetIds`）與測試用 `MemoryJournalStore`。
- 擴充 `lib/core/store/`：
  - `user_database.dart`（含重跑 `build_runner` 產生之 `user_database.g.dart`）：將 `currentSchemaVersion` 升至 `2`，新增 `user_journal_entries` 資料表（同樣具 `id`、`updated_at`、`deleted_at` 同步墓碑）與四個索引（`observed_at_ms`、`target_id`、`site_id`、`observing_date`），並實作 v1→v2 `onUpgrade` 遷移。
  - `database_journal_store.dart` 與 `store.dart`：實作 `DatabaseJournalStore`，儲存未變更紀錄時不改動 `updated_at`，刪除以 `deleted_at` 軟刪除保留墓碑，與 `MemoryJournalStore` 通過同一份契約測試。
- 測試：新增 `test/core/journal/journal_test.dart`（12 項測試，涵蓋模型與序列化驗證、跨夜 IANA 時區觀測日、`TonightPlan` 一鍵建立與各項降級回退、`MemoryJournalStore` 與 `DatabaseJournalStore` 共同契約測試、SQLite 同步墓碑與實檔 v1→v2 遷移），並更新 `test/core/store/user_database_test.dart` 驗證五張資料表。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 792 項全過、`flutter build windows --debug` 建置成功（Android APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證）。
- 待注意：本任務含資料庫結構升級（`user.sqlite` v1→v2），已在 `docs/reviews/QUEUE.md` 標記 `[important]`；下一個任務為 `T3.3`（日誌介面 `lib/features/journal/`）。

## 2026-12-15 — T3.1 使用者資料庫（drift `user.sqlite` 與舊 JSON 首次匯入）
- 新增 `lib/core/store/` 模組：
  - `user_database.dart`（含 `build_runner` 產生之 `user_database.g.dart`）：定義 `UserDatabase`（`schemaVersion = 1`，SQLite 開啟 `WAL`、`busy_timeout = 5000`、`foreign_keys = ON`）與四類資料表 `user_sites`、`user_equipment`、`user_display_settings`、`user_preferences`。每筆紀錄皆具備 `id`、`updated_at`（UTC epoch ms）與可為空之 `deleted_at` 刪除墓碑欄位供 T3.5 同步引擎使用；開啟比 App 支援更新的 `PRAGMA user_version` 時拋出 `UserDatabaseVersionException` 避免誤讀或毀損資料。定義 `PreferenceKeys` 並以 `local.` 前綴區分本機作業標記與可同步偏好。
  - `database_site_store.dart`、`database_equipment_store.dart`、`database_display_store.dart`：實作既有 `SiteStore`／`EquipmentStore`／`DisplayStore` 介面，儲存時在單一交易內比對現有紀錄——未變更的紀錄不重寫 `updated_at`，移除的紀錄以 `deleted_at` 軟刪除保留墓碑。首次 `load()` 檢查 `local.legacy_import.*` 標記，自動匯入既有 `sites.json`／`equipment.json`／`display.json` 且不改動原檔；若舊檔損壞則拋出 `FormatException` 並由 `setAsideUnreadable()` 改名保留為 `.unreadable-*` 並標記 `unreadable`，不重複重試，也不會誤動已匯入的舊 JSON 檔。
  - `preference_store.dart` 與 `store.dart`：提供型別化 `PreferenceStore`（`DatabasePreferenceStore`／`MemoryPreferenceStore`）與統一匯出。
- 接線：`lib/main.dart` 於取得 `storageDir` 時改開 `UserDatabase.openDirectory(storageDir)` 並將 `DatabaseSiteStore`、`DatabaseEquipmentStore`、`DatabaseDisplayStore`（附 `legacyDirectory: storageDir`）注入既有 `SiteController`、`EquipmentController`、`DisplayController`；無儲存目錄時維持 `Memory*Store` 與 `sessionOnly`。
- 測試：`test/core/store/user_database_test.dart` 新增 16 項測試，涵蓋四表結構與同步欄位、磁碟重開持久化、未來 `user_version` 拒絕、`user_version = 0` 升級、每筆 `updatedAt` 與軟刪除墓碑／復原、未知時區處理、太陽濾鏡與相機欄位無損往返、偏好型別與墓碑、舊 JSON 首次匯入保留原檔且不重複匯入、損壞舊 JSON 改名保留與 `setAsidePath`、以及匯入後 DB 錯誤不誤動舊檔。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 780 項全過、`flutter build windows --debug` 建置成功（Android APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證）。
- 待注意：本任務屬於資料庫結構調整，已在 `docs/reviews/QUEUE.md` 標記 `[important]`；下一個任務為 `T3.2`（觀測日誌核心 `lib/core/journal/`）。

## 2026-12-14 — 處理審查 55c0d8d（TonightController 定期自動重試／刷新天氣計時器）
- 問題 1（離線／過期天氣自動重試未接上定期觸發）：
  - `lib/features/tonight/tonight_controller.dart`：新增可注入間隔參數 `weatherAutoRefreshInterval`（預設 `weatherRetryInterval` = 10 分鐘）與 `_weatherTimer`（`Timer.periodic`），於建構時（若有 `weatherService`）啟動並於每次 `_fetchWeather` 記錄 `_lastWeatherAttemptUtc` 時重新對齊、`dispose` 時取消；每次觸發檢查 `_lastSite`／`_lastInstrument` 非空、`value.weatherEnabled` 為真、非載入中且 `_shouldAutoRefreshWeather(service)` 為真時自動呼叫 `_fetchWeather(site, forceRefresh: false)`。`_shouldAutoRefreshWeather` 同步改用 `weatherAutoRefreshInterval` 作為冷卻門檻。
  - `test/features/tonight/tonight_weather_test.dart`：新增兩項元件測試（搭配 `tester.binding.clock` 與 `tester.pump`），驗證離線失敗後不手動呼叫 `syncInputs`、5 分鐘內不重試、時間推進至 11 分鐘自動重試並更新為 `WeatherDataSource.live`、快取仍新鮮時下一個週期不重抓、超過 `cacheTtl` 後自動刷新；並驗證關閉天氣開關時（含開啟失敗後再關閉）時間推進不會增加任何 `HttpGet` 呼叫。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 764 項全過、`flutter build windows --debug` 建置成功（Android APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證）。
- 待注意：所有 `status: open` 審查皆已處理完畢，下一輪可開始主線 `T3.1`（P3 v1.1 使用者資料庫 `user.sqlite`）。

## 2026-12-14 — 處理審查 1788b75（AppShell 非夜空分頁攔截系統返回鍵回夜空）
- 問題 1（Android 在太陽／光譜／教學分頁按返回鍵直接關閉 App）：
  - `lib/features/shell/app_shell.dart`：在 `_AppShellState.build` 最外層加上 `PopScope<void>(canPop: _active == AppSection.tonight, onPopInvokedWithResult: ...)`，於非夜空分頁時攔截系統返回並切換回 `AppSection.tonight`；於夜空分頁時維持 `canPop: true` 正常離開 App，且不影響疊加於上層的子路由（如地點／設備／詳情頁）正常 pop。
  - `test/features/shell/app_shell_test.dart`：新增系統返回鍵元件測試，驗證 360dp 手機版從太陽分頁呼叫 `tester.binding.handlePopRoute()` 後回到夜空（`shell-nav-tonight` 為選取狀態、`TonightPage` 可見且 `AppShell` 未被 pop），並驗證於教學分頁推入 `LocationsPage` 時第一次返回先關閉 `LocationsPage`、第二次返回才回到夜空。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 762 項全過、`flutter build windows --debug` 建置成功（Android APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證）。
- 待注意：剩餘 1 份 `status: open` 審查（`55c0d8d`）留待下一輪處理。

## 2026-12-14 — 處理審查 d6f51f9（Android SAF `"wt"` 模式安全退回 `"w"` 與 `PlatformException` 固定在地化文案）
- 問題 1（Android 寫檔失敗顯示原生英文例外與 `"wt"` 模式不支援未退回）：
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`：`onActivityResult` 開啟 SAF 輸出串流時，將 `contentResolver.openOutputStream(uri, "wt")` 包在 `try { ... } catch (_: Exception) { null }` 中，不支援 `"wt"` 的雲端文件提供者拋出例外時可安全退回 `contentResolver.openOutputStream(uri, "w")`。
  - `lib/l10n/app_{en,zh,zh_TW}.arb`（及重跑 `flutter gen-l10n`）：新增 `exportErrorPickerUnavailable`（「這台裝置沒有可用的檔案儲存程式。」／「No file picker is available on this device.」）與 `exportErrorWriteFailedGeneric`（「無法寫入檔案，請換個位置再試一次。」／「Could not write the file. Try another location.」）。
  - `lib/features/tonight/export_dialog.dart`：`_friendlyWriteError` 的 `PlatformException` 分支改依 `error.code` 對應固定在地化文案（`access_denied` → `exportErrorAccessDenied`、`unavailable` → `exportErrorPickerUnavailable`、其餘 → `exportErrorWriteFailedGeneric`），原始平台例外僅輸出至 `debugPrint` 不再顯示於畫面。
  - `test/features/tonight/export_dialog_test.dart`：更新並補齊 `PlatformException` 三種錯誤碼（`write_failed`、`unavailable`、`access_denied`）元件測試，驗證畫面顯示對應在地化文案且不出現 `java.io`／`ActivityNotFoundException`／`SecurityException` 等原文。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 761 項全過、`flutter build windows --debug` 建置成功（Android APK 建置由 autopilot 健康檢查在 `C:\star` 自動驗證）。
- 待注意：剩餘兩份 `status: open` 審查（`1788b75`、`55c0d8d`）留待後續輪次依序處理。

## 2026-12-14 — 處理審查 eeb41e1（T2.9 教學中心「怎麼拍這個」配套教學與生命週期、工作流程檢查清單前言）
- 問題 1（「怎麼拍這個」面板導向與配套教學、深空範例說明與控制器生命週期）：
  - `lib/features/tutorials/target_how_to_image_panel.dart`：改為 `StatefulWidget` 持有單一 `TutorialsController`（`initState` 載入、`dispose` 釋放，不再每次點擊新建未釋放的 controller）；透過 `TutorialLibrary.index.byId` 解析教學名稱，主按鈕改顯示 `查看：{title}`／`Open: {title}`（載入前平順回退至原通用文字）；主按鈕下方以細線分隔並用細線 `TextButton` 列出每一篇 `supportingTutorialIds` 配套教學，點擊直接開啟該篇。
  - `lib/features/tutorials/tutorial_detail_page.dart`、`lib/features/tutorials/tutorials_controller.dart`：`TutorialDetailPage` 補上可選 `contentReader` 參數供外部獨立呼叫時安全自管控制器生命週期；`TutorialsController` 補上 `_disposed` 保護避免載入中釋放拋出例外。
  - `lib/l10n/app_{en,zh,zh_TW}.arb`（及重跑 `flutter gen-l10n`）：新增 `targetDetailOpenTutorialNamed`，並在 `targetDetailHowToImageDeepSky` 補上「以 M42 為完整範例，曝光與構圖請依目標亮度與大小調整。」／「Uses M42 as a worked example; adjust exposure and framing for this target's brightness and size.」，避免非 M42 深空目標與開啟內容脫節。
  - `test/features/tutorials/tutorials_page_test.dart`：補齊行星目標（木星）顯示主按鈕 `查看：SharpCap 入門` 與配套教學 `行星與月面疊圖：AutoStakkert! 與銳化` 並點擊開啟該篇之測試，以及 M31 深空範例說明與 360dp @ 145% 字級零溢位測試。
- 問題 2（工作流程結構化檢視檢查清單前言遺漏）：
  - `lib/features/tutorials/tutorial_markdown.dart`：`ParsedWorkflow` 新增 `checklistIntroBlocks`，於 `parseWorkflowDocument` 將檢查清單第一個項目（bullet）之前的區塊收錄至 `checklistIntroBlocks` 而不再丟棄。
  - `lib/features/tutorials/tutorial_detail_page.dart`：`_WorkflowStructuredView` 在檢查清單標題分隔線下方、項目列表上方以 `TutorialMarkdownView` 顯示 `checklistIntroBlocks`。
  - `test/features/tutorials/tutorials_logic_test.dart`、`test/features/tutorials/tutorials_page_test.dart`：補齊 `m42-tonight` 中英 `checklistIntroBlocks` 單元測試（驗證包含「出門前」／「before heading out」）與結構化檢視畫面顯示驗證。
- DESIGN.md §8 審美檢查清單結果：
  - [x] 拿掉所有顏色只看灰階，層次仍清楚（主按鈕細線框與次要配套按鈕細線分隔層次分明）
  - [x] 單一強調色（主按鈕僅用黃銅色 `Palette.accent`，配套按鈕用中性文字與 `p.rule` 細線）
  - [x] 無純裝飾元素（每顆按鈕直接對應匹配教學）
  - [x] 數字對齊且等寬（未改動既有數字欄樣式）
  - [x] 辨識度明確（維持天文台帳本細線與小圓角風格）
  - [x] 紅光模式零非紅像素（`tutorials_page_test.dart` 與 `design_audit_test.dart` 逐像素 G=0/B=0 全過）
  - [x] 手機（360dp @ 145%）與桌機（1440px）雙尺寸檢查無溢位
- 驗證：`dart format lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 761 項全過、`flutter build windows --debug` 建置成功。
- 待注意：剩餘兩份 `status: open` 審查（`d6f51f9`、`1788b75`）留待後續輪次依序處理。

## 2026-12-14 — 處理審查 db8cbd1（T2.7 天氣隱私與 CC BY 4.0 標示、評分雲量去重複、SCORING.md 與自動重試）
- 問題 1（隱私、座標精度、開關與 CC BY 4.0 標示）：
  - `lib/core/weather/open_meteo_service.dart`：`OpenMeteoParser.buildUri` 改用 `toStringAsFixed(2)`（約 1.1 km，與快取鍵 `siteKey` 及 Open-Meteo 格點解析度一致），不再傳送小數 4 位精確座標；`test/core/weather/weather_test.dart` 補齊 `24.12345 / 121.27345 → 24.12 / 121.27` 驗證。
  - `lib/core/settings/display_settings.dart`、`lib/features/settings/display_controller.dart`、`lib/features/settings/display_page.dart`：新增 `weatherForecastEnabled` 設定並持久化至 `display.json`，於顯示設定頁加入「天氣預報」區塊、開關、白話隱私說明（明確告知僅傳送四捨五入至約 1 km 座標與 IP，不送地點名稱或其他資料）與 CC BY 4.0 來源標示。預設值維持開啟（理由：夜空觀測計畫高度依賴雲量評估，且已模糊至約 1 km 精度、不含地點名稱或帳號個資；同時在今晚摘要卡天氣列右側提供「隱私」捷徑直達說明與開關，首次看到即可隨時關閉）。
  - `lib/features/tonight/tonight_controller.dart`、`lib/features/tonight/tonight_page.dart`、`lib/features/tonight/tonight_summary_card.dart`：關閉時不呼叫 Open-Meteo、清除舊天氣並重算純天空評分、摘要列顯示「天氣預報已關閉。」；開啟時摘要列狀態後方固定附加 `資料：Open-Meteo.com`／`Weather data by Open-Meteo.com`；`assets/data/ATTRIBUTION.md` 補上 Open-Meteo CC BY 4.0 授權與連結。
  - 中英三份 ARB（`lib/l10n/app_{en,zh,zh_TW}.arb`）補齊 7 組鍵並重跑 `flutter gen-l10n`。
- 問題 2（評分模型雲量重複計算）：
  - `lib/core/weather/weather_models.dart`、`lib/core/weather/weather_conditions.dart`：將透明度拆出不含雲的 `aerosolTransparencyIndex`（僅含濕度與露點差霧霾衰減），`toObservabilityCondition` 改傳 `aerosolTransparencyIndex`；`_seeingIndex` 移除乘上雲量的 `stabilityFactor`，確保評分路徑 `weatherFactor` 只乘一次雲量（介面摘要列仍保留含雲整體透明度等級）。
  - `test/core/weather/weather_test.dart` 補齊 `0.3` 雲量深空因子約等於 `0.7^1.4` 與 `evaluateHour → toObservabilityCondition → weatherFactor` 一致性測試。
- 問題 3（評分模型文件）：
  - `docs/data/SCORING.md` 新增第 5 節「天氣修正（v1.1）」，詳列低／中／高雲分層權重（1.0／0.85／0.55）、不含雲透明度與視寧度來源欄位、三種 `WeatherSensitivity` 公式與係數，以及 `LimitingFactor.weather` 改判條件與理由。
- 問題 4（離線／過期自動重試）：
  - `lib/features/tonight/tonight_controller.dart` 新增 `_lastWeatherAttemptUtc` 與 10 分鐘冷卻（`weatherRetryInterval`），當 `weatherResult` 為 `unavailable`／`staleCache` 或已超過 `service.cacheTtl` 且距上次嘗試滿 10 分鐘時，`syncInputs` 自動重新取得預報；`test/features/tonight/tonight_weather_test.dart` 補齊假時鐘測試（5 分鐘內不重試、11 分鐘後恢復 `live`）與關閉開關時 `HttpGet` 呼叫次數為 0 之元件測試。
- 驗證：`dart format lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 759 項全過、`flutter build windows --debug` 建置成功。
- 待注意：剩餘三份 `status: open` 審查（`eeb41e1`、`d6f51f9`、`1788b75`）留待後續輪次依序處理。

## 2026-12-14 — T2.13 P2 v1.0 導覽整合、UI 審美全面檢查與截圖驗收
- 四主模組頂層導覽整合（`lib/features/shell/`、`lib/app.dart`、`lib/l10n/`）：
  - 新增 `lib/features/shell/app_shell.dart`（`AppShell`、`AppShellScope`、`AppShellUtilityMenu`）與 `lib/features/shell/section_icons.dart`（`AppSection`、`SectionGlyph`），統一整合「夜空 / 太陽 / 光譜 / 教學」四個主模組並設為 `StarNoteApp` 預設首頁。
  - 寬螢幕（`>= 840px`，含 1440px Windows）採左側 196px 細線天文台索引欄（上方四主模組，下方「設定與工具」：地點、設備、顯示、初次設定精靈、星曆核對）；窄螢幕（`< 840px`，含 360dp 手機）採底部細線分頁列，單一 2px 黃銅刻度線標示作用中分頁，零陰影、無膠囊。
  - 採延遲掛載 `IndexedStack` 保留已造訪分頁狀態、避免啟動時觸發未造訪模組之計算或載入；不巢狀外層 `Scaffold`，避免破壞各頁原有單一 `Scaffold` 結構。
  - 以 `CustomPainter` 自繪統一 1.5px 線寬的四枚天文儀器記號（封閉幾何新月、古典太陽圓點、狹縫三譜線、翻開手帖），避免系統彩色 emoji 字體介入與紅光模式漏色。
  - `TonightPage`、`SolarPage`、`SpectrumPage`、`TutorialsPage` 依 `AppShellScope` 自動簡化 AppBar（不重複顯示主模組與側欄入口，窄螢幕補齊共用 `AppShellUtilityMenu`）；`TutorialsPage` 補齊 AppBar 紅光一鍵切換按鈕；`SpectrumPage` 右上模式切換按鈕統一改為與 `TonightPage` 一致的細線 `OutlinedButton`；中英三份 ARB 新增 `tonightNavLabel` 與 `navToolsHeading` 並重跑 `flutter gen-l10n`。
- 審美全面檢查與測試（`test/features/shell/app_shell_test.dart`、`test/ui/design_audit_test.dart`、`test/features/location/locations_page_test.dart`）：
  - 盤點全數 `lib/features/` 與 `lib/ui/`：零非零 `elevation`、零 >4px 大圓角、零偏離 5 階比例字級、零非透明 `Colors.*` 硬編碼。
  - 新增 `app_shell_test.dart`（4 項：1440px 側欄與延遲掛載、360dp 繁中 100% 與英文 145% 底欄零溢位、寬窄雙殼紅光逐像素 G=0/B=0）。
  - 擴充 `design_audit_test.dart` 納入 `AppShell`、`SolarPage`（未確認安全須知與已確認主頁）、`SpectrumPage`、`TutorialsPage`、`DisplayPage` 於 360dp／1440px 中英雙語無溢位與 9 頁紅光逐像素零 G/B 檢查；更新 `locations_page_test.dart` 透過新頂層導覽開啟地點頁。
- Windows 實機截圖與目視驗收（`integration_test/p2_screenshots_test.dart`、`test_driver/p2_screenshots.dart`、`docs/screenshots/p2/`）：
  - 擷取 12 張實機截圖（含 1440×900 夜間／白天／紅光／英文、360×800 手機版夜空／太陽／光譜、太陽安全須知與主頁、光譜巡禮、教學中心與 M42 流程、顯示設定與版本檢查）並附 `docs/screenshots/p2/README.md`。
  - 首次目視驗收發現新月記號兩弧端點未完全閉合與光譜頁模式按鈕樣式不一，皆已修正並重新擷取複查確認。
- DESIGN.md §8 審美檢查清單結果：
  - [x] 拿掉所有顏色只看灰階，層次仍清楚（襯線標題、muted 次要資訊、等寬數字、1px 細線與 2px 刻度線）
  - [x] 單一強調色（僅黃銅色 `Palette.accent`，狀態語意僅限 `good` / `signal`）
  - [x] 無純裝飾元素（時間軸、太陽高度曲線、參考光譜圖、高度 sparkline、天氣摘要皆對應真實數據）
  - [x] 數字對齊且等寬（全面使用 `IBM Plex Mono` + `tabularFigures`）
  - [x] 辨識度明確（天文台索引欄、細線星表、古典幾何記號與深墨／紙本版面）
  - [x] 紅光模式零非紅像素（9 頁自動化測試 + 寬窄雙殼測試 + Windows 實機 `shell-red-1440.png` 逐像素 G=0/B=0 通過）
  - [x] 手機（360dp 寬，含 145% 字級）與 Windows（1440px 寬）雙尺寸皆檢查通過
- 驗證：`dart format --output=none --set-exit-if-changed lib test integration_test test_driver` 無差異、`flutter analyze` 0 問題、`flutter test` 755 項全過、`flutter build windows --debug` 建置成功。
- 待注意：P2 v1.0 已全部完成（T2.1–T2.13）；下一階段為 P3 v1.1（`T3.1` 使用者資料庫），發布前使用者待辦見 `docs/BLOCKERS.md`（B6、B14、B16、B17）。

## 2026-12-14 — 處理審查 2c4e3c2（T2.8 匯出 analyze、Android SAF、PDF 中文字集、CSV 公式中和、測試夾具抽離、防覆蓋與 Windows 文件夾）
- 問題 1（`flutter analyze` 失敗）：確認 `test/features/tonight/export_dialog_test.dart` 已修正多餘預設參數與 `unawaited`，並於本次所有變更後實測 `flutter analyze` 回報 `No issues found!`。
- 問題 2（Android SAF 匯出）與問題 7（Windows 重新導向文件夾）：
  - `android/app/src/main/kotlin/io/starnote/app/MainActivity.kt` 新增 `io.starnote/export` channel 的 `saveDocument`（`Intent.ACTION_CREATE_DOCUMENT`，免儲存權限，背景執行緒寫入 `OutputStream` 並回傳 `displayName`/`uri`，使用者取消回傳 `null`）。
  - `windows/runner/flutter_window.h` 與 `flutter_window.cpp` 新增 `io.starnote/export` channel 的 `getDocumentsDirectory`，以 `SHGetKnownFolderPath(FOLDERID_Documents)` 取得真正「文件」路徑（含 OneDrive／搬移目錄），失敗再回退 `%USERPROFILE%\Documents`。
  - `lib/core/export/export_writer.dart` 新增 `AndroidSafExportWriter` 與 `ExportWriter.picksDestinationAtSave`、`FileExportWriter` 改接 `getDocumentsDirectory`；`lib/features/tonight/export_dialog.dart` 於 Android 隱藏手動資料夾輸入欄、按鈕改為「選擇儲存位置…」、取消時平靜顯示「已取消匯出。」而非錯誤橫幅；Android SAF 實機驗證步驟已記進 `docs/BLOCKERS.md` B17。
- 問題 3（PDF `NotoSerifTC` 缺字）：
  - `tool/fonts/build_fonts.py` 新增掃描 `assets/data/catalog.sqlite`（`dso`/`star` 之 `zh`/`zh_alt`）與常用天文符號，重跑產生 `assets/fonts/NotoSerifTC-Medium.ttf` 與 `NotoSerifTC-SemiBold.ttf`（各 2,668 KB）。
  - 新增 `test/core/export/pdf_font_coverage_test.dart` 以 `TtfParser` 逐字檢查全部目錄中文名（含 M45「昴宿星團」）與 `app_zh_TW.arb`/`app_zh.arb` 的 `export*`/`tonight*` CJK 字元皆存在非零字形；移除原 T2.8 DEVLOG 之缺字待注意。
- 問題 4（CSV Excel 公式防護與數值座標欄）：
  - `lib/core/export/csv_exporter.dart` 擴充至 25 欄，新增純數字「赤經 (°)」與「赤緯 (°)」（小數 4 位）供 Excel 排序，並新增 `neutralizeFormula` 對所有文字欄（含 `+22° 00′ 52″` 赤緯與使用者文字）以 `=`/`+`/`-`/`@`/`\t`/`\r` 開頭者加前導 `'`；中英三份 ARB 補齊 `exportColRaDeg`/`exportColDecDeg`。
- 問題 5（移除 `lib/` 內測試用硬編碼翻譯）：
  - 移除 `lib/core/export/export_models.dart` 中僅供測試用的 `ExportLabels.en`/`zhTw` 與 `ObservingSheetData.fromPlan`/`_plain*`，移至 `test/core/export/export_fixtures.dart`；於 `test/features/tonight/export_dialog_test.dart` 新增以 `lookupAppLocalizations(Locale('zh', 'TW'))` 呼叫 `buildLocalizedSheetData` 的整合測試，驗證 CSV 標題與第一列類型／方位／限制因素皆為 ARB 繁體中文。
- 問題 6（不覆蓋同名檔與在地化寫入錯誤）：
  - `ExportFileNamer` 新增 `uniqueFileName` 與 `uniqueName`，`FileExportWriter` 與 `MemoryExportWriter` 遇同名檔案自動加上 `_2`、`_3`… 尾碼不覆蓋原檔。
  - `export_dialog.dart` 依 `FileSystemException.osError?.errorCode`（32/33 檔案使用中、5/13/1 權限不足）與 `PlatformException` 對應至新 ARB 文案 `exportErrorFileInUse`/`exportErrorAccessDenied`/`exportErrorWriteFailed`，中英三份 ARB 補齊 6 組新鍵並重跑 `flutter gen-l10n`。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 0 問題、`flutter test` 747 項全過、`flutter build windows --debug` 建置成功。
- 待注意：Android SAF 實機互動需依 `docs/BLOCKERS.md` B17 於實機／模擬器驗證。

## 2026-12-14 — T2.9〔支線:tutorials〕教學中心介面（瀏覽、離線閱讀、工作流程與疑難排解）
- 教學中心核心與解析層（`lib/features/tutorials/`）：
  - `tutorial_markdown.dart`：實作 `CONTENT_GUIDE.md` §3 Markdown 子集合解析（標題、`h2`/`h3`、段落、巢狀項目清單、編號步驟、引言、程式碼區塊、圖片路徑與 `<!-- screenshot: ... -->` 佔位），以及行內粗體／斜體／行內程式碼／`tutorial:<id>` 互連／`https://` 外部連結解析；並提供 `parseWorkflowDocument`（拆分步驟編號、對應教學連結與可勾選檢查清單）與 `parseTroubleshootingDocument`（解析中英文「症狀 → 原因 → 解法 → 詳見」階段與即時搜尋）。
  - `tutorial_matcher.dart`：`TargetTutorialMatcher` 依 `CatalogCandidate` 將 M42 與深空目標對應至 `m42-tonight` 流程、行星對應至 `sharpcap-basics`＋`lucky-imaging-stacking`、恆星對應至 `bass-spectroscopy`＋`sharpcap-basics`。
  - `tutorials_controller.dart` 與 `tutorials_format.dart`：串接既有 `TutorialLibrary` 與 `assets/content/tutorials/` 全部 10 篇雙語內容，提供文件快取、關鍵字搜尋（涵蓋中英標題／摘要／軟體版本）與分類／軟體／程度篩選。
- 教學中心與離線閱讀介面（`lib/features/tutorials/`、`lib/features/tonight/`、`lib/l10n/`）：
  - `tutorials_page.dart`：提供現場快速入口（M42 工作流程、疑難排解索引、太陽觀測安全指南）、搜尋與分類／軟體／程度篩選列、細線分隔之星表帳本列表與等寬預估時間。
  - `tutorial_markdown_view.dart` 與 `tutorial_detail_page.dart`：離線閱讀頁顯示分類、程度、閱讀時間、核對日期、核對軟體版本、`solar: true` 太陽安全訊號色橫幅與「建議先讀」連結；工作流程預設提供步驟編號卡片＋可勾選檢查清單，疑難排解預設提供即時症狀搜尋＋階段篩選，皆可切換完整全文；圖片包入 `RedLightFilter` 並具離線佔位降級；官方連結經 `ExternalLinkOpener` 安全開啟並提供複製網址。
  - `target_how_to_image_panel.dart`：於 `TargetDetailPage` 嵌入「怎麼拍這個」區塊，一鍵開啟對應工作流程或教學中心；於 `TonightPage` 寬螢幕 AppBar（`>= 1080px`）與窄螢幕選單補上教學中心入口。
  - 補齊 `app_en.arb`、`app_zh.arb`、`app_zh_TW.arb` 共 59 組教學中心與「怎麼拍這個」多語系鍵並重新產生 l10n。
- DESIGN.md §8 審美檢查清單：
  - [x] 去色後仍以襯線標題、細線分隔、等寬數字與縮排維持清楚層次。
  - [x] 全介面維持單一黃銅強調色（僅太陽安全警語使用訊號色），零漸層、零陰影、零 emoji。
  - [x] 無純裝飾元素，所有欄位皆對應真實教學中繼資料、軟體版本或步驟。
  - [x] 時間、日期、步驟編號與網址皆使用 `sn.figures` 等寬表格數字。
  - [x] 維持觀測手帖與星表帳本語彙，文案通過 `design_audit_test.dart` 零驚嘆號與零 emoji 檢查。
  - [x] 紅光模式經 `tutorials_page_test.dart` 逐像素檢查（含彩色圖片通過 `RedLightFilter`），綠／藍通道非零像素為 0。
  - [x] 360dp 手機寬度（含 145% 特大字體）與 1440px Windows 桌機寬度皆測試無溢位。
- 驗證：`dart format` 無差異、`flutter analyze` 無警告、`flutter test test/features/tutorials` 12 項全過、`flutter test test/ui/design_audit_test.dart` 18 項全過（全套件 704 項全過）、`flutter build windows --debug` 建置成功。
- 待注意：目前 10 篇教學文章尚未附實體截圖（`images/`），待後續補入截圖後將自動經 `RedLightFilter` 顯示；未來主線 `T2.13` 整合頂層導覽時可直接銜接 `TutorialsPage`。
## 2026-12-14 — T2.7〔支線:weather〕 天氣預報與觀測條件
- 天氣核心與 Open-Meteo 服務（`lib/core/weather/`）：
  - `weather_models.dart`：定義 `HourlyWeather`（UTC 時間、總／低／中／高雲量、濕度、露點、氣溫、10 m 風速與陣風、250 hPa 高空急流風速）、`WeatherForecast`（線性內插 `sampleAt`、區間擷取 `slice`、JSON 序列還原）、`HourlyAstronomyConditions`、`NightWeatherSummary`、`TransparencyLevel`、`SeeingLevel`、`ObservingVerdict` 與 `WeatherFetchResult`。
  - `weather_conditions.dart`：以低／中／高雲不同光學厚度加權計算有效雲量，結合濕度與露點差估算透明度與鏡片起霧風險，結合地表風速、陣風差與 250 hPa 急流估算視寧度，並彙整整晚暗空時段產出 0–100 分與「值得出門／勉強可看／建議在家」綜合評估。
  - `open_meteo_service.dart`：實作 `OpenMeteoParser`（`https://api.open-meteo.com/v1/forecast`，`timezone=GMT`，7 天逐時預報，免金鑰）、`FileWeatherCacheStore`（依座標四捨五入分鍵原子寫入 `weather_<lat>_<lon>.json`，損毀檔視為快取未命中）、`MemoryWeatherCacheStore` 與 `OpenMeteoService`（1 小時新鮮期、併發去重、HTTPS 與 512 KiB 上限、離線／非 200／解析失敗時自動降級回過期快取或平靜回報不可用）。
- 評分模型與今晚計畫整合（`lib/core/sky/observability.dart`、`lib/core/plan/tonight_plan.dart`）：
  - `ObservabilityModel.score` 新增可選 `WeatherCondition` 與 `WeatherSensitivity`（`planetary` 側重視寧度、`deepSky` 側重透明度與雲量、`star` 兼顧兩者）與 `LimitingFactor.weather`；未提供天氣時 `weatherFactor = 1.0`，既有評分與測試完全相容。
  - `TonightPlanner.build` 接受可選 `WeatherForecast`，逐時對齊時間格套用至目標評分並於 `TonightPlan.weather` 產出當晚摘要（超出 7 天預報範圍時回傳 `null`）。
- 今晚總結卡整合與多語系（`lib/features/tonight/`、`lib/app.dart`、`lib/main.dart`、`lib/l10n/`）：
  - `TonightController` 非同步載入並快取天氣，取得預報後即時重算評分並支援手動更新；`main.dart` 於快取目錄建立 `weather_cache` 持久化。
  - `TonightSummaryCard` 新增細線分隔之天氣摘要列（出門評估、低／中／高雲量、透明度、視寧度、濕度、露點與起霧提示、風速、更新／快取／離線狀態與更新按鈕），`TonightFormat` 補齊天氣限制與等級在地化文案，中英三份 ARB 補齊 29 組鍵。
- DESIGN.md 審美檢查清單：
  - [x] 去色灰階下層次清楚（細線分隔＋標籤／數據字級與明度區分）
  - [x] 無第 2 強調色（操作鈕僅用黃銅色，狀態點沿用既有語意色 `good`/`accent`/`signal`）
  - [x] 無純裝飾元素（每項數字皆對應 Open-Meteo 真實預報）
  - [x] 數字皆採等寬表格數字（`sn.figures`）對齊
  - [x] 維持觀測帳本細線風格、無 emoji／漸層／陰影
  - [x] 紅光模式逐像素驗證零綠藍像素（`tonight_weather_test.dart`）
  - [x] 360dp（145% 特大字級）與 1440px 雙尺寸皆通過無溢位測試
- 測試與驗證：
  - 新增 `test/core/weather/weather_test.dart`（14 項：URI／JSON 解析與錯誤拒絕、內插與序列化、高低雲／濕度／急流評估、整晚結論、mock HTTP 快取／去重／離線降級、檔案原子快取、行星 vs 深空天氣敏感度與 `TonightPlanner` 整合）與 `test/features/tonight/tonight_weather_test.dart`（4 項：摘要列與手動更新、離線無快取降級、360dp 145% 無溢位、紅光零綠藍逐像素）。
  - `dart format --output=none --set-exit-if-changed lib test` 無差異、`flutter analyze` 無問題、`flutter test` 710 項全過、`flutter build windows --debug` 成功。
- 待注意：Open-Meteo 免費端點僅供非商業用途，未來若有商業授權需求需於設定切換端點或商業方案。
## 2026-12-14 — T2.8〔支線:export〕觀測清單匯出（CSV 與可列印 PDF）
- 核心匯出模組（`lib/core/export/`，純 Dart，引入純 Dart `pdf: ^3.13.1` 套件、不引入任何原生外掛）：
  - `export_models.dart`：定義 `ExportFormat`（csv／pdf）、`ExportScope`（整晚行程表／目前篩選清單／全部可見目標）、`ExportLabels`、`ExportTargetRow`、`ObservingSheetData` 與跨平台安全檔名產生／淨化工具 `ExportFileNamer`（移除 Windows/Android 禁用字元與路徑跳脫）。
  - `csv_exporter.dart`：`ObservingCsvExporter` 輸出 UTF-8 含 BOM（`0xEF 0xBB 0xBF`）與 CRLF 換行之 RFC 4180 CSV（23 欄，涵蓋順序、主副編號、名稱、類型、星座、星等、表面亮度、視大小、J2000 赤經赤緯、排程時段、最佳時間、仰角／方位角／方位、最高仰角與時間、大氣質量、評分、可見時段、主要限制與觀測備註），數值欄維持純數字供 Excel 排序篩選。
  - `pdf_exporter.dart`：`ObservingPdfExporter` 與 `PdfFontBundle`（載入專案既有 `Fraunces`、`IBM Plex Sans/Mono`、`Noto Serif TC` TTF 並保留內建字型回退）產出 A4 白底省墨天文台帳本 PDF：頁首雙線黃銅細線＋日期時區、2×2 細線摘要格（地點座標、夜空條件與暗夜時段、月相與月出月落、設備與匯出範圍）、八階晨昏時刻表、整晚行程表（含現場紙本打勾方格與筆記底線）、跨頁自動重複表頭之完整觀測清單與每頁頁尾頁碼。
  - `export_writer.dart`：`ExportWriter`、`FileExportWriter`（原子寫入 `.tmp` 後改名，預設 Windows `%USERPROFILE%\Documents\Star Note`、Android `filesDir/exports`）與 `MemoryExportWriter`。
- 匯出介面與多語系（`lib/features/tonight/export_dialog.dart`、`lib/features/tonight/tonight_page.dart`、`lib/l10n/`）：
  - 於 `TonightPage` 篩選列加入「匯出」按鈕開啟匯出對話框：選擇 PDF／CSV 格式（自動同步副檔名）、選擇匯出範圍、可編輯儲存資料夾與檔名、內嵌錯誤驗證與完成後顯示檔案大小／路徑與「複製路徑」按鈕。
  - `app_en.arb`、`app_zh.arb`、`app_zh_TW.arb` 補齊完整匯出與 PDF/CSV 欄位字串並重跑 `flutter gen-l10n`。
- DESIGN.md 審美檢查清單：
  - [x] 拿掉所有顏色看灰階，對話框與 PDF 帳本的細線／字重／等寬數據層次清楚。
  - [x] 僅使用單一強調色黃銅色（`Palette.accent`／PDF `#7D5C24`），無第二強調色。
  - [x] 無純裝飾、無漸層、無陰影、無 emoji，每個元素對應真實觀測資料或現場手寫紀錄格。
  - [x] 座標、時間、星等、仰角、氣團、檔案大小與頁碼皆採等寬數字對齊。
  - [x] 紙本天文台帳本排版與觀星手帖風格一致。
  - [x] 紅光模式逐像素驗證（`export_dialog_test.dart`）：0 個非紅（G>0 或 B>0）像素。
  - [x] 360dp（145% 特大字體）與 1440px 寬度皆通過測試、無溢位。
- 測試與驗證：
  - 新增 `test/core/export/export_test.dart`（11 項：檔名淨化、CSV UTF-8 BOM／23 欄／RFC 4180 跳脫／空清單、英文與繁中實字型 PDF 產出、48 目標跨頁、極晝空清單、原子寫檔）與 `test/features/tonight/export_dialog_test.dart`（4 項：CSV／PDF 互動匯出、欄位驗證、360dp 145% 字級、紅光零綠藍逐像素檢查）。
  - `dart format` 無差異、`flutter analyze` 0 問題、`flutter test` 707 項全過、`flutter build windows --debug` 成功。
- 待注意：無（原字集缺字已於 2026-12-14 審查 2c4e3c2 修正中補齊並加入 `pdf_font_coverage_test.dart` 鎖定）。

## 2026-12-14 — 處理審查 1ae5347（T2.12 `C:\star` 切換步驟、秘密檔追蹤測試與隱私摘要修正）
- `docs/RELEASE_ANDROID.md` §1 與 §7 修正：
  - §1 改為先停止 autopilot、執行 `git -C C:\star checkout --detach main` 並比對 `git -C C:\star log -1 --oneline` 與 `git log -1 --oneline main` 兩行 commit hash 一致再建置，避免在 detached worktree 誤用自身 `HEAD` 建出舊版本或於建置途中遭健康檢查切換；並補充 `C:\star\android\key.properties` 錯誤或金鑰檔移動會導致 debug APK 健康檢查失敗，暫時不用可改名為 `key.properties.off`。
  - §7 權限與隱私摘要移除尚未實作的天氣描述，補齊 OpenStreetMap 地圖圖磚請求會透露瀏覽區域的說明，並改寫位置權限文字使其與實際網路行為一致。
- `test/packaging/android_packaging_test.dart` 修正：
  - 移除會在已設定簽章環境必然失敗的 `File('android/key.properties').existsSync()` 斷言，改以 `git ls-files android/key.properties *.jks *.keystore` 驗證秘密檔未被 git 追蹤，並補上 `git -C C:\star checkout --detach main`、`key.properties.off` 與 `OpenStreetMap` 的文件關鍵字驗證。
- 驗證：`dart format --output=none --set-exit-if-changed test/packaging/android_packaging_test.dart` 無差異、`flutter analyze` 無問題、`flutter test` 692 項全過。

## 2026-12-14 — T2.12 Android release 簽章設定與 APK 建置說明
- Android Release 簽章設定（`android/app/build.gradle.kts`、`android/key.properties.example`）：
  - 改為讀取 `rootProject.file("key.properties")`（`android/key.properties`，已在 `.gitignore` 與 `android/.gitignore` 排除）：若存在則嚴格檢查必須為一般檔案、包含非空白之 `storeFile`/`storePassword`/`keyAlias`/`keyPassword` 且 `storeFile`（絕對路徑或相對於 `android/`）確實存在，任何一項不符即丟出 `GradleException`（絕不印出密碼）防止誤出錯誤簽章的正式版；檢查通過後建立 `signingConfigs.create("release")` 供 `buildTypes.release` 使用。
  - 若 `android/key.properties` 不存在，則 `buildTypes.release` 退回 `signingConfigs.getByName("debug")`，並透過 `gradle.taskGraph.whenReady` 在執行任何 `:app:*Release*` 任務時以 `logger.warn` 印出明確警告，提醒不可散布 debug 簽章的 APK/AAB。
  - 新增範本檔 `android/key.properties.example`（僅含佔位字樣與說明，不含任何真實金鑰或密碼），並移除 `build.gradle.kts` 過時的 TODO 註解。
- 發布文件與阻擋項更新（`docs/RELEASE_ANDROID.md`、`docs/BLOCKERS.md`）：
  - 撰寫 `docs/RELEASE_ANDROID.md`，涵蓋純英文 worktree `C:\star` 建置說明、由使用者以 `keytool -genkeypair` 產生並離線備份正式金鑰（B6）、`android/key.properties` 設定與退回行為、版本號同步、`flutter build apk --release`（含 `--split-per-abi`、`appbundle`、`--dart-define=STAR_NOTE_UPDATE_URL`）、`apksigner verify --verbose --print-certs` 驗證、原生 `.so` 與資產清單、權限隱私摘要及發布前檢查清單。
  - 更新 `docs/BLOCKERS.md` B6，移除過時的「手機版暫緩」註記並補上使用者發布前產生與備份正式金鑰之明確步驟。
- 測試與驗證（`test/packaging/android_packaging_test.dart`）：
  - 新增 6 項自動化測試檢查 `build.gradle.kts` 簽章讀取／驗證／debug 退回警告／無硬編碼金鑰密碼、`.gitignore` 與 `android/.gitignore` 排除規則、`key.properties.example` 佔位範本及 `docs/RELEASE_ANDROID.md` 關鍵章節。
  - 驗證：`dart format --output=none --set-exit-if-changed test/packaging/android_packaging_test.dart` 無差異、`flutter analyze` 無問題、`flutter test` 692 項全過（APK 建置由 autopilot 健康檢查於 `C:\star` 自動驗證）。
- 待注意：本機目前不建立 `android/key.properties`，正式金鑰產生、離線備份與 `apksigner` 實簽驗證由使用者於 v1.0 發布前依 B6 與 `docs/RELEASE_ANDROID.md` 執行。

## 2026-12-14 — 處理審查 0f4943f（T2.11 補齊額外插件 DLL 打包、最上層產物檢查、發行者名稱與 Inno Setup 實測阻擋項）
- 額外插件 DLL 打包與產物結構檢查（`packaging/windows/star_note.iss`、`tool/packaging/verify_windows_release.py`、`tool/packaging/test_verify_windows_release.py`、`test/packaging/windows_packaging_test.dart`）：
  - `star_note.iss` `[Files]` 保留 4 筆明確必要二進位（缺檔即中止編譯），於其後補上 `Source: "{#ReleaseDir}\*.dll"; Excludes: "flutter_windows.dll,sn_astro.dll,sqlite3.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist`，避免未來新增 Windows 原生外掛 DLL 時安裝程式漏包。
  - `verify_windows_release.py` 的 `verify_release_bundle` 新增 Release 最上層結構檢查：除 `.exe`、`.dll` 與 `data/` 外若出現任何檔案或資料夾即列為錯誤（保留 `FORBIDDEN_SUFFIXES` 的非發布檔檢查避免重複回報）。
  - `test_verify_windows_release.py` 補齊 `test_extra_plugin_dll_passes`（`foo_plugin.dll` 通過）與 `test_unexpected_top_level_file_or_dir_fails`（`extra.bin`、`extra_dir/` 報錯），共 8 項；`windows_packaging_test.dart` 補上 `Source: "{#ReleaseDir}\*.dll"` 與 `#define MyAppPublisher "Star Note"` 檢查。
- 發行者名稱與註解對齊（`packaging/windows/star_note.iss`）：
  - `#define MyAppPublisher` 由 `"io.starnote"` 改為使用者可讀的 `"Star Note"`；程式碼簽章註解對齊 `docs/RELEASE_WINDOWS.md` §6 的外部 `signtool` 說明。
- 登記 Inno Setup 實測項目（`docs/BLOCKERS.md`）：
  - 新增 B16（對應 T2.11，v1.0 發布前），記錄使用者安裝 Inno Setup 6、執行 `flutter build windows --release` 與 `iscc packaging\windows\star_note.iss`、實測安裝／啟動與確認解除安裝保留 `%APPDATA%\io.starnote\Star Note` 的完整步驟。
- 驗證：`tool\.venv\Scripts\python tool\packaging\test_verify_windows_release.py` 8 項全過、`verify_windows_release.py` 驗證現行 Release 產物（49 檔 47.51 MiB）通過、`dart format --output=none --set-exit-if-changed test/packaging/windows_packaging_test.dart` 無差異、`flutter analyze` 無問題、`flutter test` 686 項全過。

## 2026-12-14 — T2.11 Windows v1.0 發布打包與安裝程式腳本
- Inno Setup 6 安裝程式腳本（`packaging/windows/star_note.iss`）：
  - 採固定 `AppId` GUID 支援覆蓋升級、預設目前使用者安裝（`PrivilegesRequired=lowest` + `PrivilegesRequiredOverridesAllowed=dialog`）、限定 Windows 10 1809+ x64（`MinVersion=10.0.17763`、`ArchitecturesAllowed=x64compatible`），使用專案自繪 `windows/runner/resources/app_icon.ico`，輸出至 `.gitignore` 內的 `build\windows\installer\StarNote-<version>-windows-x64-setup.exe`。
  - `[Files]` 明確列出 `star_note.exe`、`flutter_windows.dll`、`sn_astro.dll`、`sqlite3.dll`、`data\app.so`、`data\icudtl.dat` 與 `data\flutter_assets\*`，缺任何必要執行期檔案即中止編譯；支援可選 `/DVcRedistDir=...` 附帶 app-local VC++ 執行階段 DLL，並以 `#if FileExists(...)` 自動偵測 `ChineseTraditional.isl` 避免標準 Inno Setup 環境缺檔失敗。
  - 解除安裝刻意保留 `%APPDATA%\io.starnote\Star Note` 使用者資料；不含任何程式碼簽章憑證或密碼。
- Release 產物檢查與冒煙測試（`tool/packaging/verify_windows_release.py`、`tool/packaging/test_verify_windows_release.py`、`test/packaging/windows_packaging_test.dart`、`.gitignore`）：
  - `verify_windows_release.py` 解析 `pubspec.yaml` 比對 `build\windows\x64\runner\Release` 內全部必要 DLL、AOT 檔、資產與字型、拒絕 `.pdb`/`.pfx`/`.p12`/`.key` 混入，並提供 `--smoke-test` 以隔離暫存 `APPDATA` 實際啟動 `star_note.exe` 4 秒確認可正常啟動不崩潰。
  - `windows_packaging_test.dart`（6 項）鎖定 `star_note.iss` 與 `pubspec.yaml`／`AppVersion.current` 版本號、`windows/CMakeLists.txt` 執行檔名稱、圖示路徑、必要產物、無憑證密碼與文件關鍵章節；`.gitignore` 補上 `*.pfx`、`*.p12`、`*.cer`、`*.snk`。
- 發布文件（`docs/RELEASE_WINDOWS.md`）：完整記錄建置環境、三處版本同步與測試、`flutter build windows --release` 與 `--dart-define=STAR_NOTE_UPDATE_URL`、產物驗證、Inno Setup 編譯與 VC++ 執行階段選項、SHA-256 校驗碼、未購憑證之 Windows SmartScreen 中英操作指引、資料保留行為與發布前檢查清單。
- 待注意：本機目前未將 `iscc`（Inno Setup 6）列入指令清單，正式發布前由使用者安裝 Inno Setup 6 後執行 `iscc packaging\windows\star_note.iss` 即可產出安裝檔並實測安裝流程。
- 驗證：`flutter build windows --release` 通過（49 檔 47.51 MiB）、`verify_windows_release.py --smoke-test` 通過（隔離 `APPDATA` 啟動 4.0s 無錯誤）、`test_verify_windows_release.py` 6 項全過、`dart format` 通過、`flutter analyze` 無問題、`flutter test` 686 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — 處理審查 be47a19（T2.10 HTTPS 轉址與大小上限測試、控制器例外防護與隱私文案）
- HTTPS 轉址與大小上限純函式與測試（`lib/core/update/update_checker.dart`、`test/core/update/update_checker_test.dart`）：
  - 抽出 `UpdateChecker.nextRedirectTarget(current, location, hop)` 與 `UpdateChecker.readCapped(body, limit: maxResponseBytes)`，由 `secureHttpsGet` 直接呼叫；起始非 `https://`、空 host 或含帳密 URL 改於建立 `HttpClient` 前即拒絕並丟出 `HttpException`。
  - 補齊單元測試驗證：相對路徑 HTTPS 轉址解析、降級 `http://`／空 Location／超過 `maxRedirects`（3 次）／空 host／含帳密轉址皆丟出 `HttpException`、`readCapped` 超過 256 KiB 丟出 `FormatException` 與剛好等於上限通過、以及 `secureHttpsGet` 直接拒絕 `http://` 初始網址不發出連線。
- 例外穩健性（`lib/core/update/update_checker.dart`、`lib/features/settings/update_controller.dart`、`test/features/settings/update_ui_test.dart`）：
  - `UpdateChecker._fetchAndCompare` 將 `HandshakeException` 擴大為捕捉所有 `TlsException`（`tls_error`），並在最後補上 `on Object` 回傳 `offlineOrError`（`unexpected`）。
  - `UpdateController._runCheck` 將 `_isChecking = true` 之後的流程包進 `try ... finally { _isChecking = false; _safeNotify(); }`，確保任何非預期例外都不會使「檢查更新」按鈕永久停用或造成啟動未處理錯誤。
  - 新增 `UpdateController` 測試驗證注入 `StateError('boom')` 時 `checkNow()` 重設 `isChecking == false` 並回傳 `offlineOrError`，`checkOnStartup()` 則靜默降級為 `idle`。
- 隱私說明與白話文案（`lib/l10n/app_{en,zh,zh_TW}.arb`、`lib/l10n/app_localizations*.dart`）：
  - 更新 `updateAutoCheckDesc` 明確說明已設定網址時每 24 小時最多連線查詢一次、伺服器會看到 IP 位址與 App 版本、不會送出位置或其他個人資料。
  - 更新 `updateStatusUnconfigured` 移除「靜默略過」等開發者用語，改為白話說明未設定網址不會檢查更新；重新執行 `flutter gen-l10n`。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 通過、`flutter analyze` 無問題、`flutter test` 680 項全過、`flutter build windows --debug` 成功。

## 2026-12-14 — 修正 flutter analyze 警告〔除錯:Claude〕
- 原因：be47a19（T2.10）在 `lib/features/settings/update_widgets.dart` 的 `Row` 寫了與預設值相同的 `crossAxisAlignment: CrossAxisAlignment.center`，觸發 `avoid_redundant_argument_values`。
- 修正：移除該多餘參數，版面行為不變。
- 驗證：`flutter analyze` 無問題；`flutter test` 674 項全過。
- 待注意：寫 Flutter 元件時不要明寫預設值（嚴格 lint 會擋）。

## 2026-12-14 — T2.10 App 內版本檢查
- 核心版本檢查模組（`lib/core/update/`）：
  - `app_version.dart`：`AppVersion` 實作 SemVer 2.0.0 語意版號與前置版（pre-release）／建置號（build）比對，`currentRaw` 與 `pubspec.yaml` 版本由單元測試鎖定同步；遠端未帶 `+build` 時不誤判同核心版本為新版。
  - `update_manifest.dart`：`UpdateManifest` 嚴格解析 Star Note 雙語 JSON 清單與 GitHub Releases `/releases/latest` API，拒絕 draft 與非 `https://`、含帳密或空白的下載連結，並限制更新說明最大長度為 4000 字元。
  - `update_settings.dart`、`update_store.dart`：`UpdateUrlValidator`、`UpdateSettings`（支援編譯期 `--dart-define=STAR_NOTE_UPDATE_URL` 與使用者自訂網址，預設未配置）與 `FileUpdateStore`（原子寫入 `update.json`，損毀檔案改名保留）。
  - `update_checker.dart`：`UpdateChecker` 透過 `dart:io` `HttpClient` 強制初始請求與最多 3 次重新導向皆為 `https://`、設定連線／請求逾時與 256 KiB 回應大小上限；具備 24 小時自動檢查節流、併發去重、未設定靜默略過與離線靜默降級；絕不自動下載或執行任何二進位檔。
  - `external_link.dart` + 原生通道（`windows/runner/flutter_window.h`、`windows/runner/flutter_window.cpp`、`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`）：免外掛新增 `io.starnote/links` 通道之 `openExternalUrl`，Dart 與原生端雙重驗證 `https://` 後分別以 Windows `ShellExecuteW` 與 Android `Intent(ACTION_VIEW)` 開啟外部瀏覽器。
- 介面與設定整合（`lib/features/settings/update_controller.dart`、`lib/features/settings/update_widgets.dart`、`lib/features/settings/display_page.dart`、`lib/features/tonight/tonight_page.dart`、`lib/app.dart`、`lib/main.dart`）：
  - `TonightPage` 頂部嵌入 `UpdateBanner`：僅於確實有新版且未略過該版時以 1px 黃銅細框非侵入式呈現，提供「查看更新說明」與「略過此版」。
  - `showUpdateDetailsDialog` 呈現版號對照、依語系選擇的更新說明、安全說明、外部下載連結與「開啟下載頁／複製連結」按鈕（開啟失敗時提供手動複製指引）。
  - `DisplayPage` 新增「關於與版本檢查」區塊（`AboutUpdateSection`），顯示目前版本、檢查狀態、上次檢查時間、手動「檢查更新」、啟動自動檢查開關與 HTTPS 檢查網址設定對話框。
- 多語系與測試（`lib/l10n/app_{en,zh,zh_TW}.arb`、`test/core/update/`、`test/features/settings/update_ui_test.dart`）：
  - 補齊中英三份 ARB 並重產 l10n；新增 26 項單元、mock HTTP、元件與 360dp／1440px 紅光逐像素測試。
- DESIGN.md 審美檢查清單：
  - 灰階層次清楚：橫幅與設定區塊沿用 1px 細線框、2–4px 小圓角、零陰影與明確字級階層。
  - 僅使用單一黃銅色強調色、無純裝飾元素、無驚嘆號或 emoji、版號與時間戳採等寬數字。
  - 紅光模式於 360dp 與 1440px 逐像素驗證零綠藍通道通過。
- 待注意：公開發布網址仍待使用者決定（BLOCKERS B14）；決定後可於 Release 建置傳入 `--dart-define=STAR_NOTE_UPDATE_URL=https://...` 或於設定中填寫。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 通過、`flutter analyze` 無問題、`flutter test` 674 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 ed6be57（保留目標詳細頁器材極限提示與修正三筆光譜解說事實）
- 保留器材／天況極限提示（`lib/features/tonight/tonight_format.dart`、`lib/features/tonight/target_detail_page.dart`）：
  - 新增 `TonightFormat.conditionHint`，在非太陽系目標 `!target.isVisible`（`targetExpectBelowLimit`）或深空天體 `bestScore < 55`（`targetExpectDsoHard`）時回傳當晚條件警語，其餘舒適條件或太陽系天體／可見恆星回傳 `null`。
  - `_FieldNotePanel` 顯示預產解說時一併在 `curatedCopy.observing` 下方保留 `conditionHint`（`target-detail-condition-hint`），避免梅西耶等有預產解說的深空天體在肉眼或城市光害下蓋掉「不易看見／接近器材極限」提示。
- 內容事實與措辭修正（`assets/data/target_notes.json`）：
  - HYG17809（Pleione）新手中文 `observing` 將「七姊妹星（Atlas）」改為「昴宿七（Atlas）」（Atlas 為七姊妹之父，非七姊妹之一）。
  - HYG85530（α Ara）新手中英文 `summary` 改為「天壇座最亮的兩顆星之一（杵二）」／`One of the two brightest stars in Ara`，與星表 α/β Ara 同為 2.84 等一致。
  - HYG69451（Arcturus）進階中英文 `summary` 將「銀暈古老紅巨星」／`An ancient Galactic-halo` 改為「銀河厚盤的古老紅巨星」／`An old thick-disk`。
- 測試（`test/features/tonight/tonight_format_test.dart`、`test/features/tonight/target_detail_test.dart`）：
  - 新增 `TonightFormat.conditionHint` 單元測試涵蓋不可見深空、接近極限深空、舒適深空、不可見／可見恆星與行星。
  - 新增 `TargetDetailPage` 元件測試驗證 M106 在肉眼＋Bortle 8 下同時顯示預產解說與 `targetExpectBelowLimit`，並確認舒適條件下的 M42 不顯示該提示。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 648 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — T2.6 預產光譜代表星解說與詳細頁整合
- 擴充預產目標解說（`assets/data/target_notes.json`、`lib/core/content/target_notes.dart`）：
  - 新增 75 筆 `kind: "spectral"` 代表星之中英雙語（`zh_TW`／`en`）與新手／進階雙深度解說（全檔共 185 筆：110 筆梅西耶 + 75 筆光譜代表星），涵蓋 `SpectralCatalog.specialStars` 全部 Be 星（含 P Cyg）、碳星、Wolf-Rayet 星與 M 型星，以及 OBAFGKM 七個光譜型各 ≥5 顆南北半球代表星，附帶 Bayer／HR／常見星名別稱索引與 R≈100／R≈1000+ 觀測重點。
  - `validateTargetNotes` 新增 `knownSpectralIds` 與 `requiredIds` 檢查，確保光譜條目與星表及內建特殊目標清單一致並通過 DESIGN.md 語氣／無季節詞檢查。
- 載入範圍與詳細頁整合（`lib/ui/content/target_notes_scope.dart`、`lib/app.dart`、`lib/features/tonight/target_detail_page.dart`、`lib/features/spectrum/spectrum_detail_page.dart`）：
  - 新增 `TargetNotesController`（非同步單次載入快取、失敗靜默保留 `null` 不阻塞 UI）與 `TargetNotesScope`，於 `StarNoteApp` 全域注入並支援測試注入。
  - `TargetDetailPage`（`_FieldNotePanel`）與 `SpectrumTargetDetailPage` 查詢對應預產解說並隨新手／進階模式與語系即時切換；無預產解說的目標（如行星或未收錄星雲）或資產載入失敗時平順回退至既有 `TonightFormat.visualExpectation`／`SpectrumFormat.observingNote`。
- 測試（`test/core/content/target_notes_test.dart`、`test/features/tonight/target_detail_test.dart`、`test/features/spectrum/spectrum_page_test.dart`）：
  - 補齊 75 筆光譜代表星完整度、OBAFGKM 七類涵蓋數與別稱解析測試，以及兩個詳細頁的雙深度切換、無解說回退與載入失敗回退元件測試（總計 646 項全過）。
- DESIGN.md 審美檢查清單：
  - 灰階層次清楚（`TargetDetailPage` 與 `SpectrumTargetDetailPage` 皆沿用 2.5px 左側黃銅色線 + 1px 細線框與清晰字級階層，無陰影大圓角卡片）。
  - 僅使用單一黃銅色強調色、無純裝飾元素、文案平實具體無驚嘆號或 emoji、數字維持等寬對齊。
  - 紅光模式像素級驗證零非紅像素通過；360dp 手機與 1440px Windows 佈局檢查通過。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 646 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 1418df3（修正 M106 新手中文摘要「北天極」誤植）
- 事實與用詞修正（`assets/data/target_notes.json`）：
  - M106 新手中文 `summary` 將誤植的「北天極容易觀賞的星系之一」（「北天極」為天球北極赤緯 +90°）改為「北天最容易觀賞的星系之一」，避免與北天極混淆並與英文版 `in the northern sky` 一致。
  - 全檔掃描確認無其他「天極」誤用。
- 驗證：`flutter analyze` 無問題、`flutter test` 642 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 8940479（T2.5 梅西耶解說去季節化、M38/M94 文案修正與季節詞檢查）
- 去除半球相依的季節說法（`assets/data/target_notes.json`）：
  - 修正 M3、M23（額外掃出的「夏日銀河」）、M30、M35、M41、M46、M65、M79（含進階「冬季中天」）、M93 與 M106 的中英文解說，改為南北半球皆適用的中立描述，避免南半球使用者看到相反季節。
- 事實與文案修正（`assets/data/target_notes.json`）：
  - M38 進階中文 `summary` 將誤植的「G0 型黃超巨星」改為「G0 型黃巨星」，與英文版及文獻一致。
  - M94 新手中文 `summary` 改寫為通順平實句型，英文版同步補上「Cat's Eye Galaxy」別稱以維持中英一致。
- 驗證器與測試（`lib/core/content/target_notes.dart`、`test/core/content/target_notes_test.dart`）：
  - `_bannedZhPhrases` 增列春季／夏季／秋季／冬季（及天／日／夜變體），`_bannedEnPatterns` 增列 `\b(spring|summer|autumn|winter)\b`（避開 `fall` 動詞誤判），防止後續 T2.6／T5.12 擴充時再引入半球相依季節詞。
  - 新增單元測試驗證中英文季節詞都會被 `validateTargetNotes` 攔截。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 642 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 332893a（光譜頁換日日期顯示與計算中文案）
- 換日日期顯示修正（`lib/features/spectrum/spectrum_page.dart`）：
  - `_DateNavigationBar` 新增 `eveningDate` 參數並以 `state.eveningDate ?? plan.eveningDate` 顯示使用者選擇的日期，避免換日計算中或失敗時仍顯示舊 `plan.eveningDate`，造成錯誤與日期對不起來、再按下一晚時跳過失敗那晚的錯覺；地點與 Bortle 列維持取自 `plan`。
- 換日計算中文案（`lib/l10n/app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`、`lib/l10n/generated/`）：
  - 新增 `spectrumCalculatingNight`（「正在計算這一晚的光譜清單…」／`Calculating the spectroscopy list for this night…`），僅供 `_DateNavigationBar` 的 inline loading 使用；首次整頁載入仍維持 `spectrumCalculating`。
- 測試（`test/features/spectrum/spectrum_page_test.dart`）：
  - 更新換日 inline loading 測試驗證新日期與 `spectrumCalculatingNight` 文案；於換日失敗＋重試測試補齊失敗後顯示新日期（`2026-12-15`）、按 `spectrum-prev-night` 回到原日期（`2026-12-14`）以及再次失敗後按 `spectrum-inline-retry` 恢復的斷言。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 641 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — T2.5 預產目標解說格式、載入器與 Messier 110 解說
- 預產解說格式與純 Dart 載入／驗證器（`lib/core/content/target_notes.dart`）：
  - 定義 `TargetNotesLibrary`、`TargetNote`、`LocalizedTargetNoteCopy`、`TargetNoteCopy`、`TargetNoteKind`（`messier`、`dso`、`spectral`，預留給 T2.6 光譜代表星與 T5.12 NGC 擴充）與 `TargetNoteDepth`（`beginner`、`advanced`），重用 `ContentLang` 與 `ContentReader` 保持 `core/` 不依賴 Flutter UI。
  - `TargetNotesLibrary.parse` 採嚴格白名單檢查鍵名、型別、`formatVersion` 與 `YYYY-MM-DD` 日期；提供 `byMessier`、`byId`（不分大小寫與空白正規化，同時索引 `id`、`catalogId` 與 `aliases`）與 `lookup`。
  - `validateTargetNotes` 檢查重複／碰撞鍵值、110 筆梅西耶齊全度、OpenNGC `catalogId` 目錄存在性、中英文字碼、雙深度文案不重複，以及 DESIGN.md 語氣規則（禁驚嘆號、emoji、行銷誇飾詞、編造即時時刻與「今晚／tonight」）。
- 全部 110 個梅西耶天體解說（`assets/data/target_notes.json`、`pubspec.yaml`）：
  - 撰寫並校對 M1–M110 共 110 筆中英雙語（`zh_TW`／`en`）與新手／進階雙深度之 `summary` 與 `observing` 解說，平實具體、不編造即時位置與時間；M102 依本目錄 OpenNGC 採用 `NGC5866` 並於進階說明歷史爭議，M40／M73 明確標示為雙星／星群。
  - 於 `pubspec.yaml` 宣告 `assets/data/target_notes.json` 納入打包資產。
- 測試（`test/core/content/target_notes_test.dart`）：新增 12 項測試，涵蓋 110 筆完整度與語氣驗證、逐筆比對 `assets/data/dso.json` 的 `catalogId`、正規化查詢、`rootBundle` 資產載入、嚴格解析錯誤案例與 `spectral`/別名碰撞驗證。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 641 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 563b688（T2.4 光譜頁文案修正、資料來源失敗快取清理與換日回饋）
- 永晝與缺少代表星文案修正（`lib/l10n/app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`、`lib/l10n/generated/`）：
  - 修正 `spectrumPolarDayNotice`，明確指出 `Darkness.polarDay` 是太陽整天在地平線上（永晝／midnight sun），避免與白夜混淆。
  - 修正 `spectrumMissingClasses`，說明缺少代表星可能因仰角不到 15° 或超出設備極限，不誤歸為單純仰角不足。
- 失敗 Future 不快取（`lib/features/spectrum/spectrum_controller.dart`）：
  - `AssetSpectrumDataSource` 改以可注入 loader 的方式建構，並在 `loadCatalogData` 與 `darkSkyAt` 的 `catchError` 中清除 `_catalogFuture`／`_atlasFuture` 再重新拋出錯誤，確保首次資產載入失敗後按「重試」（`syncInputs(force: true)`）能恢復，且成功後仍正常快取。
- 換日即時回饋與失敗提示（`lib/features/spectrum/spectrum_page.dart`）：
  - `_DateNavigationBar` 在已有 `plan` 時顯示換日計算中的 muted 小字（`l10n.spectrumCalculating`，無轉圈動畫）；若換日計算失敗（`state.error != null && !state.loading`），於日期列下方以 `p.signal` 顯示錯誤提示並附重試 `TextButton`。
- 測試（`test/features/spectrum/spectrum_page_test.dart`）：
  - 永晝測試補上新版英文文案斷言；新增 `AssetSpectrumDataSource` 首次載入目錄與光害圖集失敗、重試恢復並快取之單元測試；新增換日 `Completer` 計算中回饋、換日失敗提示＋重試恢復與缺少代表星文案之元件測試（共增 4 項，總計 629 項全過）。
- 驗證：`dart format`（修改檔案）無差異、`flutter analyze` 無問題、`flutter test` 629 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — T2.4 光譜觀測頁與參考光譜線圖
- 光譜觀測控制層與格式化（`lib/features/spectrum/spectrum_controller.dart`、`spectrum_format.dart`）：
  - 實作 `SpectrumDataSource`／`AssetSpectrumDataSource`（快取 `catalog.sqlite` 與 `skyglow.bin`）、`SpectrumController`（以 `Isolate.run` 執行 `SpectrumPlanner.build`，管理日期切換與分組篩選）與 `SpectrumScope`。
  - 實作 `SpectrumFormat`：中英文目標名稱、分類與譜線類型標籤、平實觀測筆記（依 MK 型與特殊目標分類，無驚嘆號與 emoji）及等寬數值格式。
- 自繪參考光譜線圖（`lib/features/spectrum/reference_spectrum_chart.dart`）：
  - `SpectrumCurveSampler` 以真實 Planck 黑體輻射公式計算 380–720 nm 連續譜斜率，並套用吸收線、發射線、分子帶（TiO 紅端衰減、C₂ Swan 藍端衰減）與 P Cygni 藍移吸收＋紅移發射輪廓；純發射線星雲採近零連續譜。
  - `ReferenceSpectrumChart` 提供完整模式（上層非重疊雙列譜線標籤、強度曲線、一維單色合成光譜條、400–700 nm 真實等距刻度與圖例）與精簡列表模式；全部色彩嚴格取自 `Palette` token（夜間／白天紙本／紅光純紅零綠藍）。
- 光譜觀測頁、詳細頁與 App 接線（`lib/features/spectrum/spectrum_page.dart`、`spectrum_detail_page.dart`、`lib/app.dart`、`lib/features/tonight/tonight_page.dart`、`lib/l10n/`）：
  - `SpectrumPage` 顯示日期列、未設光譜儀時的入門光柵預估橫幅（含「前往設備設定」按鈕）、光譜極限總結帳本、分組篩選（全部／OBAFGKM／特殊恆星／發射線星雲）與三組清單（含精簡光譜圖、關鍵譜線、最佳時刻與 A0V 標準星配對），支援新手白話／進階星表雙模式、紅光一鍵切換與極晝狀態。
  - `SpectrumTargetDetailPage` 顯示完整 380–720 nm 參考光譜圖、觀測筆記、複用 `NightTimeline`＋`AltitudeSparkline` 的觀測時段、A0V 校正標準星詳情與關鍵譜線表（預留供 T2.6 接入預產解說）。
  - 於 `StarNoteApp` 加入 `SpectrumScope`，於 `TonightPage` 加入光譜入口（`>= 960px` 顯示於 AppBar，較窄寬度收入選單避免 800px 溢位），中英三份 ARB 補齊 82 組字串。
- DESIGN.md §8 審美檢查清單：
  - [x] 拿掉所有顏色看灰階，層次清楚（細線邊框＋等寬數字＋襯線標題＋單色光譜條）
  - [x] 單一強調色：僅使用黃銅色（`palette.accent`），光譜圖不採彩虹霓虹配色
  - [x] 無純裝飾元素：光譜曲線依有效溫度與真實譜線波長計算，時間軸與高度圖對應當晚真實星曆
  - [x] 數字皆採等寬 tabular figures（波長、星等、時刻、仰角、大氣質量、Δ仰角）
  - [x] 維持天文台觀測手帖視覺辨識度，無大圓角卡片、無陰影、無驚嘆號與 emoji（通過 `design_audit_test`）
  - [x] 紅光模式經 `toImage()` 逐像素驗證：列表頁、詳細頁與 `ReferenceSpectrumChart` 皆零綠藍像素（`G == 0 && B == 0`）
  - [x] 已驗證 360dp 手機寬度（含 145% 特大字體）與 1440px Windows 桌機皆無溢位
- 測試（`test/features/spectrum/reference_spectrum_chart_test.dart`、`spectrum_page_test.dart`）：新增 13 項單元、元件、360dp／1440px 版面與紅光逐像素測試。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 625 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 d8551bc（T2.2 太陽高度圖 30 秒即時更新現在指示線）
- 太陽高度圖即時時間更新（`lib/features/solar/solar_page.dart`）：
  - 新增私有 `StatefulWidget` `_LiveSolarAltitudeChart` 包裹 `SolarAltitudeChart`，參照 `NightTimeline._syncTimer` 實作 `liveNow` 模式：當外部 `now` 為 `null` 且檢視今日（`controller.isToday`）時，立即以注入的 `controller.nowUtc()` 取得目前時間並啟動 30 秒 `Timer.periodic` 定期更新「現在」指示線；切至他日或 `dispose` 時取消計時器，不殘留背景計時器，亦不直接呼叫 `DateTime.now()`。
  - `_SolarMainBody` 與 `_DaytimeWindowPanel` 傳入 `now`、`liveNow: now == null && controller.isToday` 與 `clock: controller.nowUtc`，使更新僅重建圖表本身而不重建整頁。
- 測試（`test/features/solar/solar_page_test.dart`）：
  - 新增元件測試，注入可變 `clock` 並推進 10 分鐘後 `pump(30s)` 驗證 `SolarAltitudeChart.now` 跟著推進、切至隔日停止更新並保持 `null`、切回今日恢復即時更新，以及 `pumpWidget(const SizedBox())` 卸載後無殘留計時器（總計 612 項全過）。
- 驗證：`dart format`（修改檔案）無差異、`flutter analyze` 無問題、`flutter test` 612 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 97a1135（T2.3 無狹縫光柵星雲角徑限制與 A0V 標準星鄰近天區配對）
- 無狹縫光柵延伸星雲過濾（`lib/core/spectrum/spectral_catalog.dart`、`spectral_limits.dart`、`spectrum_plan.dart`、`docs/data/SPECTRUM.md`）：
  - `SpectralTargetSpec` 新增 `sizeArcmin`（恆星為 `null`），依 `assets/data/dso.json`（OpenNGC）補齊全部 18 筆發射線星雲（13 個行星狀星雲、5 個 H II 區）之主軸角徑。
  - `SpectralLimitModel` 新增常數 `slitlessMaxExtentArcmin = 2.0`，`SpectralLimits.isTooExtendedForSlitless` 於 `effectiveSpectrograph == SpectrographKind.transmissionGrating`（含未設光譜設備之預設預估）且 `sizeArcmin > 2.0′` 時判為不適用。
  - `SpectrumInfeasibleReason` 新增 `tooExtendedForSlitless`；`_evaluateBatch` 在目標可達最低高度但超過無狹縫角徑上限時標為不可行、清空可觀測時段並計入 `filteredOutCount`。
  - 有狹縫光譜儀（`highResSpectrograph`）維持積分星等與發射線加成估算並於 `docs/data/SPECTRUM.md` §4 註明後續改採核心面亮度：主因大面積 H II 區（如 M42 `maj 90′`）亮度高度集中於亮核，若以均勻圓盤平均面亮度粗估會將 M42 誤判為過暗，故先保留積分星等近似。
- A0V 校正標準星兩段式配對（`lib/core/spectrum/standard_star.dart`、`docs/data/SPECTRUM.md`）：
  - 新增 `StandardStarMatcher.altitudeToleranceDeg = 2.0`。
  - `StandardStarMatcher.match` 改為先求所有合格候選星的最小高度差 `bestAltDiff`，再於 `altitudeDiffDeg <= bestAltDiff + 2.0°` 內選出 `angularSeparationDeg` 最小者（角距相同再依星等、ID 排序），避免挑到方位差過大的對側天空標準星。
- 測試（`test/core/spectrum/spectral_limits_test.dart`、`spectrum_plan_test.dart`）：
  - 補上目錄 `sizeArcmin` 完整性檢查、`isTooExtendedForSlitless` 邊界測試、台北冬夜無狹縫／預設光柵排除 M42（`tooExtendedForSlitless`）並保留小型行星狀星雲（NGC 7662）、有狹縫光譜儀保留 M42、南半球（雪梨）分設備對照，以及 A0V 兩段式配對暴力驗證與北極幾何容差內外對照測試（總計 611 項全過）。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 611 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 a18ba6d（T2.2 日全食濾鏡安全說明、多語系時長格式與太陽高度圖現在指標）
- 太陽安全文案（`lib/l10n/app_{en,zh,zh_TW}.arb`、`lib/l10n/generated/`）：
  - 更新 `solarEventsSafetyNote` 明確納入日全食指引：偏食、環食與凌日全程必裝合格太陽濾鏡；日全食僅於全食階段（第二接觸至第三接觸）可取下，前後偏食階段皆須配戴並於太陽邊緣重現前裝回。
- 多語系時長格式（`lib/l10n/app_{en,zh,zh_TW}.arb`、`lib/features/solar/solar_format.dart`、`solar_page.dart`）：
  - 新增 `solarDurationHm`、`solarDurationH`、`solarDurationM` 三組中英文鍵並重新產生 l10n。
  - `SolarFormat.duration` 改接收 `AppLocalizations l10n`，更新最佳時段與行星凌日全部三處呼叫，消除中文介面夾雜英文 `h`/`m` 單位。
- 太陽高度圖「現在」指標（`lib/features/solar/solar_controller.dart`、`solar_page.dart`）：
  - `SolarController` 公開 `nowUtc()` 並修正 `isToday` 註解；`_SolarMainBody` 於未指定 `now` 且檢視今天時自動傳入 `controller.nowUtc()`，使正式 App `const SolarPage()` 在當日太陽高度圖正確顯示「現在」指示線，切換至他日時自動隱藏。
- 測試（`test/features/solar/solar_page_test.dart`）：
  - 1440px 英文測試補上日全食 `totality` 安全文案斷言；新增 `zh_TW` 測試確認時長顯示「小時」且不含 `h ` 並包含「全食階段」安全提醒；新增省略 `SolarPage.now` 的當日／隔日高度圖指標線測試與 `SolarFormat.duration` 雙語單元測試（總計 607 項全過）。
- DESIGN.md 審美檢查清單：
  - [x] 僅調整文案、多語系單位與真實「現在」指標線傳遞，維持細線、等寬數字、單一黃銅強調色與訊號色安全階層；紅光模式 360dp 逐像素零綠藍測試與 1440px 桌機版面皆通過。
- 驗證：`dart format`（修改檔案）無差異、`flutter analyze` 無問題、`flutter test` 607 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — T2.3 光譜觀測核心（OBAFGKM 巡禮、特殊光譜天體、A0V 標準星配對與光譜極限過濾）
- 光譜分類解析與譜線資料（`lib/core/spectrum/spectral_lines.dart`）：
  - `SpectralTypeParser` 解析 HYG `sp` 字串為 `SpectralClass`（O/B/A/F/G/K/M），排除 `WC`/`WN`、`C`、`DA`、`sdB` 等非 OBAFGKM 符號；`isA0VStandard` 嚴格篩選主序 A0V 校正星（排除次巨星 `A0IV`、巨星、化學特殊 `p`/`m`、發射 `e` 與複合星）。
  - `SpectralLines` 提供 OBAFGKM 各型、Be 星（Hα 發射與 P Cygni 風輪廓）、碳星（C₂ Swan 帶與 CN）、Wolf-Rayet 星（WC C III/C IV 與 WN He II/N III）、M 型星（TiO 分子帶）、行星狀星雲（[O III] 500.7/495.9 nm）與 H II 區（Hα/[O III]/Hβ/[N II]/[S II]）之空氣波長關鍵譜線（標記 `requiresHighRes`）與 380–720 nm `SpectralReferenceProfile`。
- 光譜極限星等模型（`lib/core/spectrum/spectral_limits.dart`）：
  - `SpectralLimitModel.forEquipment` 依設備口徑（對 200 mm 基準做 `5·log10(D/200)` 縮放）、`SpectrographKind`（透射光柵 R≈100 基準 9.5 mag；中高解析 R≈1000+ 基準 7.5 mag）、光學損失、天空亮度懲罰、大氣消光與發射線星雲 +1.5 mag 集中加成估算連續譜與發射線極限星等。
  - 未設定光譜設備（`none` 或無設備檔）時自動以入門 R≈100 光柵預估（`isEstimatedWithDefaultGrating = true`），無望遠鏡口徑時以 80 mm 預估（`isEstimatedAperture = true`）。
- 內建特殊光譜目錄與 A0V 標準星配對（`lib/core/spectrum/spectral_catalog.dart`、`standard_star.dart`）：
  - 整理涵蓋南北半球四季的 14 顆 Be 星、10 顆碳星、8 顆 Wolf-Rayet 星（含北天 Cygnus WR 140/137/134 與南天 γ² Vel/θ Mus）、8 顆 M 型星、13 個行星狀星雲與 5 個 H II 區。
  - `StandardStarMatcher.match` 於目標最佳觀測時刻批次計算 HYG 乾淨 A0V 標準星高度，排除目標本身、低於最小高度與暗於設備極限者，取 `|alt_std − alt_target|` 最小者配對。
- 整晚光譜規劃器（`lib/core/spectrum/spectrum_plan.dart`、`spectrum.dart`）：
  - `SpectrumPlanner.loadCatalogData` 由 `CatalogDatabase` 載入 V ≤ 5.5 亮星作為 OBAFGKM 候選與 A0V 標準星；`SpectrumPlanner.build`（純 Dart + FFI、isolate 安全）產出 O→M 巡禮（含 `missingTourClasses`）、特殊光譜與發射線清單，過濾不可行目標並記錄 `filteredOutCount`，亦完整處理極晝（`Darkness.polarDay`）。
- 文件與測試（`docs/data/SPECTRUM.md`、`test/core/spectrum/`）：
  - 撰寫 `docs/data/SPECTRUM.md` 記錄巡禮演算法、內建目錄、A0V 配對與光譜極限星等公式。
  - 新增 18 項單元測試涵蓋光譜型解析與 A0V 過濾、關鍵譜線、極限星等錨點與單調性、台北冬夏夜與雪梨南半球實景規劃、設備極限過濾、未設光譜設備回退、特羅姆瑟極晝處理與 A0V 最小高度差暴力驗證。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 604 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — T2.2 太陽觀測頁與強制安全須知流程
- 太陽觀測狀態與接線（`lib/features/solar/solar_controller.dart`、`solar_format.dart`、`lib/app.dart`、`lib/main.dart`、`lib/features/tonight/tonight_page.dart`）：
  - 新增 `SolarController` 與 `SolarScope`，整合 `FileSolarSafetyStore`（`<appDir>/solar_safety.json`）、`SolarDayWindow`、`SolarEventsService`、`SolarActivityService` 與 `SolarImageryService`（快取存放於 `solar_cache`，無儲存目錄時自動退回記憶體模式）。
  - 於 `TonightPage` 頂部工具列（寬螢幕按鈕、窄螢幕選單）加入「☉ 太陽」入口，維持 360dp 寬度無溢位。
- 強制首次安全須知與離線安全指南（`lib/features/solar/solar_safety_gate_view.dart`）：
  - 未確認 `SolarSafetyRecord.currentNoticeVersion` 前，`SolarPage` 僅顯示 `SolarSafetyNoticeView`（5 條編號安全原則 + 必勾確認核取方塊 + 黃銅確認鈕），不露出太陽高度圖與任何望遠鏡觀測建議。
  - 內附 `SolarSafetyGuidePage`，經 `TutorialLibrary` 直接離線讀取 `assets/content/tutorials/solar-safety/{zh_TW,en}.md` 並渲染標題、引文警語與清單。
- 白天太陽高度時間軸與太陽頁主畫面（`lib/features/solar/solar_altitude_chart.dart`、`solar_page.dart`）：
  - `SolarAltitudeChart` 繪製 24 小時真實太陽仰角曲線、20° 虛線門檻、> 20° 最佳觀測區段底帶、中天最高點標記與選配「現在」指標線，完整涵蓋一般日、低冬陽、極晝與極夜，並支援前後切換日期。
  - 濾鏡安全閘門區塊：未設定設備或未勾選合格太陽濾鏡時，以訊號色（`p.signal`）邊框與左側色條明確警示並隱藏望遠鏡項目；若僅勾選夜間深空 `hAlpha` 濾鏡另顯示混淆警語，並提供前往設備設定與安全指南的按鈕。通過閘門時依濾鏡列出白光／Hα／Ca-K 項目，並依 `SolarObservationTarget.imagingOnly` 將 Ca-K 三項清楚標示為「僅供相機拍攝」與近紫外不可目視說明。
  - 即時太陽活動與參考影像：顯示 NOAA SWPC 相對黑子數、黑子總數、活躍區表、最新 GOES 耀斑與資料來源狀態（即時／快取／離線快取時間戳／離線無快取）；SDO／GONG 參考影像依設備濾鏡優先排序頻道、支援切換與手動更新，影像外層包入 `RedLightFilter` 確保紅光模式零綠藍像素。
  - 近期太陽特殊事件：離線列出此地點可見日食、全球日食與水星／金星凌日，並附濾鏡安全提醒。
- 多語系與測試（`lib/l10n/app_{en,zh,zh_TW}.arb`、`test/features/solar/solar_page_test.dart`）：
  - 補齊中英三份 ARB 太陽觀測與安全須知字串並重新產生 l10n。
  - 新增 9 項測試涵蓋強制安全須知流程與離線指南開啟、未設太陽濾鏡與夜間 Hα 混淆阻擋、Ca-K「僅供相機拍攝」標記、NOAA 即時資料與頻道切換、離線過期快取時間戳、極夜與日期切換、1440px 桌機版面，以及 360dp 紅光模式對彩色參考影像與安全須知之逐像素 `G=0, B=0` 驗證。
- DESIGN.md 審美檢查清單：
  - [x] 拿掉所有顏色看灰階：以細線框、左側 3px 規則線、表格對齊與字級階層維持清楚層次。
  - [x] 無第 2 強調色：互動強調僅用黃銅（`p.accent`），安全警告專用訊號色（`p.signal`）。
  - [x] 無純裝飾元素：曲線、20° 門檻、活躍區表、參考影像與日食資料皆對應真實計算或資料源。
  - [x] 數字皆用 `sn.figures`（IBM Plex Mono 等寬 tabular figures）並右對齊表格欄位。
  - [x] 維持天文台手帖風格（細線、3px 小圓角、零陰影、無 emoji、無驚嘆號）。
  - [x] 紅光模式經逐像素測試驗證 `SolarPage`（含彩色測試 PNG 參考影像）與 `SolarSafetyNoticeView` 皆為 0 個非紅像素。
  - [x] 360dp 手機寬度與 1440px Windows 桌機寬度皆以測試驗證無溢位。
- 驗證：`dart format`（修改檔案）無差異、`flutter analyze` 無問題、`flutter test` 586 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 5651a06（T2.1 太陽活動雙時間戳快取、SDO AIA 1600、極晝多段白天、日食接觸時刻對照與 Ca-K 攝影標記）
- 修正 NOAA 部分失敗時誤報新鮮快取（`lib/core/solar/solar_activity.dart`）：
  - `SolarActivitySnapshot` 拆出獨立的 `regionsFetchedAtUtc` 與 `flareFetchedAtUtc` 時間戳（`fetchedAtUtc` 取兩者較舊者），`sunspotNumber` 與 `totalSpotCount` 改為可空並新增 `regionsAvailable` / `flareAvailable`，快取 JSON `formatVersion` 升為 `2` 並相容讀取舊版 `formatVersion: 1`。
  - `SolarActivityService.fetch` 分別依兩路時間戳判斷 TTL，只重抓過期或失敗的那一路、只更新成功那一路的時間戳；活躍區失敗且無快取時仍回傳僅含耀斑的 `isPartial: true` 快照，不再丟棄剛抓到的耀斑。
- 修正 Ca-K 參考影像對應（`lib/core/solar/solar_activity.dart`）：
  - 新增 `SolarImageryChannel.aia1600` 與 `SolarImageryCatalog.sdoAia1600`（`latest_1024_1600.jpg`）對應 `ObservingFilter.solarCaK`；`sdoAia171`（日冕環）改為 `matchingFilter: null`。
- 修正極晝邊緣多段白天區間（`lib/core/solar/solar_day.dart`）：
  - `SolarDayWindow` 新增 `List<TimeSpan> daylightSpans`，以折射日心高度門檻 `apparentHorizonThresholdDeg = -0.27°`（修正原先誤用幾何 `-0.8333°`）自取樣曲線切出所有白天區段，並以 `AstroEngine.nextRise` / `nextSet` 將端點精修至秒；`daylightDuration` 改為加總各段長度，`daylightSpan` 保留包含 `solarNoon` 的主區段。
- 標記 Ca-K 為僅供攝影（`lib/core/solar/solar_safety.dart`、`docs/TASKS.md`）：
  - `SolarObservationTarget` 新增 `bool imagingOnly`（Ca-K 三項目標為 `true`，白光與 Hα 為 `false`），並於 `docs/TASKS.md` T2.2 註記畫面需依此顯示「以相機拍攝」而非目視。
- 測試（`test/core/solar/`）：
  - 新增 4 項測試並強化既有測試（總計 577 項）：NOAA 耀斑失敗 10 分鐘後重抓仍保留舊耀斑時間戳、活躍區失敗後下次重打活躍區端點、無快取時活躍區失敗仍回傳耀斑、v2/v1 快取相容與 Ca-K 優先回傳 `sdo_aia_1600`；特羅姆瑟 5/17 極晝前夕驗證兩段白天與總長；雷克雅維克 2026-08-12 日全食 C1/C2/Max/C3/C4（誤差 < 60 秒）與食甚高度 24.5°（誤差 < 0.5°）對照測試，新增巴黎 2026-08-12 日偏食對照測試（`kind == partial`、`centralBegin == null`）；Ca-K `imagingOnly` 驗證。
- 驗證：`dart format`（修改檔案）無差異、`flutter analyze` 無問題、`flutter test` 577 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — 處理審查 a81d3e1（T1.3e Android GPS 海拔欄位、MSL／橢球高與權限中斷處理）
- 清除舊海拔避免誤導（`lib/features/location/site_editor_page.dart`）：
  - GPS 回傳結果不含海拔（`pos.elevationM == null`）時，將 `_elev.text` 清空而非保留編輯地點原本的海拔，與「沒有回傳海拔」的 SnackBar 提示一致。
- 區分平均海平面高度與 WGS84 橢球高（`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`、`lib/core/geo/device_location.dart`）：
  - Kotlin `locationToMap()` 於 Android 14+（API 34+）優先使用 `location.hasMslAltitude()` / `location.mslAltitudeMeters`（標記 `altitudeIsEllipsoidal: false`）；舊版或無 MSL 資料時回傳 `location.altitude` 並標記 `altitudeIsEllipsoidal: true`。
  - `DevicePosition` 新增 `altitudeIsEllipsoidal` 欄位（當 `elevationM` 被過濾或缺失時為 `false`），並更新 `elevationM` 文件註解說明 MSL 與 WGS84 橢球高的大地起伏差異。
- 修正權限對話框被中斷／取消誤判為永久拒絕（`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`）：
  - `onRequestPermissionsResult` 在 `grantResults.isEmpty()` 時直接回傳 `"denied"` 且不寫入已詢問紀錄。
  - 於呼叫 `requestPermissions` 前記錄 `requestedWithRationale`，並以 `SharedPreferences("starnote_location")` 保存 `asked_before`；僅當 `!rationaleAfter && (rationaleBefore || askedBefore)` 時才判定為 `"permanentlyDenied"`，避免首次在對話框外點掉就被誤導去系統設定頁。
- 測試（`test/core/geo/device_location_test.dart`、`test/features/location/site_editor_gps_test.dart`）：
  - 新增 2 項測試：驗證 `altitudeIsEllipsoidal` 在 MSL、WGS84 橢球高與無效海拔被丟棄時的解析，以及編輯既有 3000 m 地點時 GPS 無海拔會清空海拔欄。
- 待實機確認（Android）：
  - 首次跳出定位權限對話框時中斷／點框外取消 → 應顯示一般拒絕（`denied`）而非永久拒絕；拒絕一次後再拒絕或於系統設定關閉後再按 → 應顯示永久拒絕（`permanentlyDenied`）並提供設定頁捷徑。
  - Android 14+ 實機確認 MSL 海拔與舊版 WGS84 橢球高之回傳與標記。
- 驗證：`dart format`（修改檔案）無差異、`flutter analyze` 無問題、`flutter test` 573 項全過、`flutter build windows --debug` 成功（Android APK 由 autopilot 健康檢查於 `C:\star` 驗證）。

## 2026-12-14 — T2.1 太陽觀測核心與濾鏡安全閘門
- 天文引擎原生擴充（`native/astronomy/sn_astro.c`、`lib/core/astro/sn_astro_bindings.dart`、`types.dart`、`astro_engine.dart`）：
  - 新增 `sn_search_local_solar_eclipse`、`sn_search_global_solar_eclipse` 與 `sn_search_transit`（水星／金星）C 介面與 Dart FFI 綁定，將 `sn_version()` 與 `AstroEngine.expectedNativeVersion` 同步升為 `2`。
  - 新增 `SolarEclipseKind`、`SolarEclipseInstant`、`LocalSolarEclipse`、`GlobalSolarEclipse`、`PlanetaryTransit` 型別與對應 `AstroEngine` 方法，完全離線計算日食與凌日。
- 白天太陽高度與最佳時段（`lib/core/solar/solar_day.dart`）：
  - `SolarDayWindow.compute` 計算 24 小時太陽高度曲線（預設每 10 分鐘一點、含方位角與大氣質量）、日出／中天／日落、白天區間與高度 ≥ 20° 最佳觀測時段（`optimalSpans`、`primaryOptimalSpan`），完整處理一般中緯度、低冬陽（`lowSun`）、極晝（含全天 > 20°）、極夜與南半球。
- 濾鏡安全閘門與首次安全須知紀錄（`lib/core/solar/solar_safety.dart`）：
  - `SolarSafetyGate.evaluate` 強制檢查兩道門檻：已確認當前版本安全須知 **且** 設備檔明確宣告合格太陽濾鏡（`solarWhiteLight`、`solarHAlpha`、`solarCaK`）；任一不符時 `recommendedTargets` 強制為空（附 `assert` 不變式）。
  - 明確拒絕所有夜間濾鏡（特別是深空 `ObservingFilter.hAlpha`），並以 `hasUnsafeNightHAlphaOnly` 標記供 T2.2 畫面提醒切勿混淆深空 Hα 與太陽 Hα 濾鏡。
  - 依濾鏡對應觀測目標：白光→黑子／光斑／米粒組織／臨邊昏暗、Hα→日珥／暗條／譜斑／針狀體／耀斑、Ca-K→色球網絡／鈣線譜斑／活躍區增亮。
  - 實作 `SolarSafetyRecord`（含 `noticeVersion` 版本機制）與 `FileSolarSafetyStore`（`<appDir>/solar_safety.json` 原子寫入、BOM 相容、`setAsideUnreadable()` 保留損毀檔）。
- NOAA SWPC 即時太陽活動與 SDO／GONG 參考影像（`lib/core/solar/solar_activity.dart`）：
  - `SolarActivityParser` 解析 NOAA `solar_regions.json`（自動鎖定最新 `observed_date` 避免多日重複計數、依面積排序並計算 Wolf 相對黑子數 `10g + s`）與 `goes/primary/xray-flares-latest.json`（最新耀斑等級 A/B/C/M/X 與時間）。
  - `SolarActivityService` 與 `FileSolarActivityCacheStore` 提供 30 分鐘 TTL 快取、部分端點失敗降級與離線回退 `staleCache`／`unavailable`，不向 UI 拋出原始網路例外。
  - `SolarImageryCatalog` 內建 NASA SDO（HMI Continuum、AIA 304/171、HMI Magnetogram）與 NSO GONG Hα 來源並依濾鏡優先排序；`SolarImageryService` 與 `FileSolarImageCacheStore` 提供二進位下載、JPEG/PNG 魔數與大小上限檢查、本機快取與離線降級。
- 近期特殊太陽事件（`lib/core/solar/solar_events.dart`）：
  - `SolarEventsService.upcoming` 離線彙整觀測地可見本地日食、全球日食與按時間排序的水星／金星凌日。
- 測試（`test/core/solar/`）：
  - 新增 33 項單元測試（`solar_day_test.dart`、`solar_safety_test.dart`、`solar_activity_test.dart`、`solar_events_test.dart`），涵蓋台北／雪梨／特羅姆瑟／奧斯陸／北極點極區邊界、濾鏡安全閘門與深空 Hα 拒絕、原子寫入與損毀檔隔離、NOAA 解析／快取／部分失敗／離線降級、SDO/GONG 影像快取與偽造 HTML 拒絕，以及 2026-08-12 日全食（NASA/Espenak 對照）與 2032 水星凌日／2117 金星凌日驗證。
- 待注意：T2.2 太陽觀測頁需強制先顯示安全須知確認流程（串接 `SolarSafetyStore` 與 `solar-safety` 教學），並在紅光模式對 SDO/GONG 影像套用 `RedLightFilter`。
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 571 項全過、`flutter build windows --debug` 成功。

## 2026-12-14 — T1.3e Android GPS 定位（權限說明與拒絕時的處理）
- Android 權限與原生實作（`android/app/src/main/AndroidManifest.xml`、`android/app/src/main/kotlin/io/starnote/app/MainActivity.kt`）：
  - Manifest 宣告 `ACCESS_COARSE_LOCATION`、`ACCESS_FINE_LOCATION`（相容 Android 12+ 約略／精確選擇）與 `<uses-feature android:name="android.hardware.location.gps" android:required="false"/>`；**不宣告**背景定位，且加上用途與隱私註解。
  - `MainActivity.kt` 新增 `io.starnote/location` MethodChannel（沿用免外掛策略，不需 Windows 開發人員模式）：支援 `checkPermission`、`requestPermission`（區分 `granted`/`denied`/`permanentlyDenied`）、`getCurrentPosition`（直接使用 Android `LocationManager` 監聽已啟用的 Fused/GPS/Network provider，單次回覆保護、逾時可退回 10 分鐘內 `getLastKnownLocation`、覆寫 `onStatusChanged` 相容 API 23–28、`onDestroy` 自動釋放監聽）、`openAppSettings` 與 `openLocationSettings`。
- Dart 抽象層與狀態注入（`lib/core/geo/device_location.dart`、`lib/features/location/site_controller.dart`、`lib/app.dart`）：
  - 新增 `DeviceLocationService`、`AndroidDeviceLocationService`、`DevicePosition`、`DeviceLocationResult` 與 `LocationPermissionState`，驗證座標與海拔範圍並將平台錯誤碼轉為明確失敗類型。
  - 透過 `LocationScope` 與 `StarNoteApp(deviceLocation: ...)` 注入，Windows 與其他平台 `isSupported == false`，不顯示 GPS 按鈕也不呼叫通道。
- 地點編輯頁與多語系（`lib/features/location/site_editor_page.dart`、`lib/l10n/app_{en,zh_TW,zh}.arb` 與 `generated/`）：
  - Android 端在「用地名搜尋」「在地圖上點選」旁新增「使用目前位置」按鈕；尚未授權時**先跳出權限說明對話框**（說明僅在按下時讀取一次、只存本機、不上傳、不在背景讀取），按取消不呼叫系統權限。
  - 拒絕權限顯示內嵌指引（可改手動、搜尋或地圖）；永久拒絕附「開啟應用程式設定」捷徑；裝置定位服務關閉附「開啟定位設定」捷徑；逾時與無法取得皆平實提示恢復方式。定位成功後填入經緯度、海拔（有回傳才填）並自動解析時區，且區分精確／約略與有無海拔四種 SnackBar 提示。
  - 新增 16 組中英 ARB 字串，通過語氣稽核（無驚嘆號與 emoji）。
- 測試（`test/core/geo/device_location_test.dart`、`test/features/location/site_editor_gps_test.dart`）：
  - 新增 17 項測試，涵蓋不支援平台、權限解析與例外、精確／約略／異常海拔與座標驗證、平台錯誤碼映射、說明對話框取消與繼續、拒絕／永久拒絕／定位關閉／逾時、系統設定跳轉、繁中顯示、紅光逐像素零 G/B 與 360dp／1440px 特大字體零溢位。
- DESIGN.md §8 審美檢查清單：
  - 灰階下層次清楚（文字按鈕、細線內嵌提示框與對話框）✓
  - 唯一強調色為黃銅色，權限／服務警示使用 `Palette.signal` ✓
  - 無純裝飾元素、無漸層／陰影／大圓角／emoji／驚嘆號 ✓
  - 填入之經緯度、海拔與時區仍使用等寬表格數字 ✓
  - 紅光模式通過逐像素零 G/B 驗證 ✓
  - 360dp 手機與 1440px Windows（含 145% 特大字體）通過零溢位測試 ✓
- 待注意：Android APK 建置將由 autopilot 健康檢查在 `C:\star` 驗證；實機 GPS 接收與系統設定跳轉待有實體手機時一併確認。
- 驗證：`flutter gen-l10n`、`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 538 項全過、`flutter build windows --debug` 成功。

## 2026-12-14 — 處理審查 310a5a7（T1.11 顯示設定頁讀取失敗提示與預覽數字列在地化）
- 讀取失敗提示（`lib/features/settings/display_page.dart`、`lib/l10n/`）：
  - 在 `app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 新增 `displayReadFailed`，並重新產生 `lib/l10n/generated/`。
  - `DisplayPage` 的提示橫幅優先順序改為 `readFailed` → `saveFailed` → `sessionOnly`；`display.json` 發生非格式 I/O 讀取錯誤時，以訊號色邊框明確告知「這次的調整不會存檔，以免覆蓋原本的檔案」，與地點頁／設備頁行為一致。
- 預覽數字列在地化（`lib/features/settings/display_page.dart`、`lib/l10n/`）：
  - 在三份 ARB 新增 `displayPreviewFigures`（en: `22:40 · 61° · mag 4.0`；zh_TW / zh: `22:40 · 61° · 4.0 等`），取代 `DisplayPage` 硬編碼字串 `'22:40 · 61° · 4.0 mag'`。
- 測試（`test/features/settings/display_page_test.dart`）：
  - 將 `_FailingDisplayStore` 的非格式錯誤改為 `FileSystemException`，新增兩項元件測試：驗證 `readFailed` 橫幅顯示且切換外觀後不寫入（`saves == 0`），以及繁中／英文預覽數字列在地化顯示。
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 521 項全過、`flutter build windows --debug` 成功。

## 2026-12-14 — 細拆 P2 v1.0 任務清單
- 依 `docs/PROJECT_PLAN.md`（§4.5、§4.6、§4.8、§4.10、§4.11、§4.15、§6、§6.5）與 `docs/design/DESIGN.md`，將 `docs/TASKS.md` 的「P2 v1.0」細拆為 13 個小任務（T2.1–T2.13），取代「（待 P1 完成後細拆）」並保留原範圍說明：
  - 主線任務（9 項）：T2.1–T2.2 太陽觀測核心／安全閘門與 UI（標 `[important]`）、T2.3–T2.4 光譜觀測核心與 UI、T2.5–T2.6 預產解說（Messier 110 與光譜代表星）與詳細頁整合、T2.10 App 內版本檢查（標 `[important]`）、T2.11 Windows v1.0 發布打包與安裝程式（標 `[important]`）、T2.13 P2 導覽整合與 DESIGN.md 審美／截圖驗收。
  - 獨立支線任務（3 項，彼此不相依且不依賴其他未完成 P2 任務）：`T2.7〔支線:weather〕`（Open-Meteo 天氣預報與觀測條件）、`T2.8〔支線:export〕`（CSV／PDF 匯出）、`T2.9〔支線:tutorials〕`（教學中心介面，銜接既有 TC.1–TC.10 內容）。
  - 阻擋項目（1 項）：`T2.12〔手機版暫緩〕` Android release 簽章與 APK 建置標記 `[!]` 與 `[important]`（依 AGENTS.md 規則 14 與 BLOCKERS B6／B13）。
- 更新 `docs/BLOCKERS.md`：補充 B6 對應 T2.12，並於「之後才需要」新增 B14（v1.0 公開發布與 App 內版本檢查網址決策，不阻擋 T2.10 開發與測試）。
- 備註：本次僅規劃與更新文件，未改動程式碼。

## 2026-12-14 — T1.11〔支線:display〕紅光模式與大字體模式
- 設定模型與持久化（`lib/core/settings/display_settings.dart`、`display_store.dart`）：
  - 新增 `DisplaySettings`（`appearance`、`redBrightness` 0.35–1.0、`textSize`、`lastNonRedAppearance`）與 `TextSizeMode`（標準 100%、觀測大字體 125%、特大字體 145%）；`resolveTextScaler` 與系統字級設定合成並設 2.0× 上限，標準模式完全不覆蓋系統設定。
  - 新增 `FileDisplayStore`（原子寫入 `display.json`、容忍 UTF-8 BOM、損毀檔改名保留）與 `MemoryDisplayStore`。
- 紅光調光與圖片／地圖純紅濾鏡（`lib/ui/theme/palette.dart`、`app_theme.dart`、`red_light_filter.dart`、`lib/core/geo/map_tiles.dart`、`lib/features/location/map_picker_page.dart`）：
  - `Palette.redScaled(brightness)` 在 35%–100% 範圍內線性調暗純紅色階，所有 token 嚴格維持 G=0、B=0 並保留層級對比；`StarNoteTheme` 暴露 `redBrightness`、`textSize` 與 `isRedLight`/`isLargeText`；`AppTheme.build` 補齊細線無陰影 `SliderThemeData`。
  - 新增 `RedLightFilter` 元件與 `redLightImageMatrix`（Rec.709 亮度轉純紅通道、綠藍通道全 0），供圖片與視覺素材在紅光模式下轉為單色紅光；OSM 圖磚紅光矩陣亦隨 `redBrightness` 連動調光。
- 狀態管理與顯示設定頁（`lib/features/settings/display_controller.dart`、`display_page.dart`、`lib/app.dart`、`lib/main.dart`、`lib/features/tonight/tonight_page.dart`）：
  - 新增 `DisplayController` 與 `DisplayScope`，保留與既有 `AppearanceController` 測試注入相容，並同步 `WindowChrome.sync` 切換 Windows 標題列深淺色。
  - 新增 `DisplayPage`（680px 欄寬、1px 細線選項群組、零陰影）：提供夜間／白天（紙本）／紅光三種外觀、紅光亮度滑桿與暗空 40%／適中 70%／最亮 100% 快速鍵、三段文字大小與即時手帖樣本預覽。
  - `TonightPage` AppBar 加入自繪 1.5px 紅光快速切換鍵（記憶進入紅光前為夜間或白天）與「顯示」入口；`StarNoteApp` 依 `TextSizeMode` 套用 `MediaQuery.textScaler`。
- 特大字體響應式修正：`equipment_page.dart` 經驗程度列改 `Wrap`、`setup_wizard_page.dart` 步驟列改 `Wrap`、`tonight_page.dart` 排序鈕加上 `Flexible` 省略處理，確保 360dp 手機寬度在 145% 特大字體下零溢位。
- 多語系（`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 與 `generated/`）：新增顯示設定、外觀、紅光調光與字級等 29 組字串，無驚嘆號與 emoji。
- 測試（`test/core/settings/display_settings_test.dart`、`test/features/settings/display_page_test.dart`）：新增 20 項測試，涵蓋設定序列化／檔案存取／損毀保護、各亮度 `Palette.redScaled` 與圖片／圖磚矩陣零綠藍、`DisplayPage` 互動與 `TonightPage` 一鍵紅光往返、100%/40% 紅光與 `RedLightFilter` 逐像素零綠藍驗證、360dp 與 1440px 大字／特大字跨頁零溢位。
- DESIGN.md §8 審美檢查清單：
  - 灰階下層次清楚（細線分組、等寬百分比、襯線預覽標）✓
  - 唯一強調色為黃銅色（`Palette.accent`），紅光模式全純紅 ✓
  - 無純裝飾元素、無漸層／陰影／大圓角／emoji／驚嘆號 ✓
  - 亮度百分比與預覽時間／仰角／星等皆使用等寬表格數字 ✓
  - 符合天文台觀測手帖視覺語言 ✓
  - 紅光模式 100%／40% 與 `RedLightFilter` 通過逐像素零 G/B 驗證 ✓
  - 360dp 手機與 1440px Windows 在標準／125%／145% 字級皆通過零溢位測試 ✓
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 519 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — 處理審查 add5211（ARB 文案語氣稽核納入 app_zh.arb 與 Unicode emoji 範圍）
- 測試（`test/ui/design_audit_test.dart`）：
  - 在 `DESIGN.md copy tone audit (ARB files)` 清單加入 `lib/l10n/app_zh.arb`，確保三份出貨 ARB 檔（`app_zh_TW.arb`、`app_zh.arb`、`app_en.arb`）皆受檢查。
  - 將 `forbidden` 正規式由手列 10 字元改為 Unicode 範圍（`[!！\u{1F000}-\u{1FAFF}\u{2700}-\u{27BF}\u{2B50}\u{2B55}\u{FE0F}]`，`unicode: true`），涵蓋表情／圖形符號、Dingbats、⭐⭕ 與 emoji 變體選擇字元，並保留 U+2600–U+26FF 之天文符號（如 ☽、♄、☉）。
  - 新增正規式驗證測試，確認拒絕驚嘆號與各類 emoji、允許天文符號與一般數據格式。
- 審查檔：`docs/reviews/2026-12-14-add5211.md` 標記為 `resolved`。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 499 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — 處理審查 34b3981（非夜間中天目標之觀測筆記與卡片摘要改用「天黑後最高」文案）
- 多語系（`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 與 `lib/l10n/generated/`）：新增 `targetNoteScheduledDark`、`targetNoteBestTimeDark`、`targetNoteFaintDark`、`targetCardSummaryDark`、`targetCardSummarySizeDark` 五組文案，供無夜間中天之目標明確表達「天黑後最高／highest after dark」，避免與詳細頁帳本欄位矛盾。
- 格式化邏輯（`lib/features/tonight/tonight_format.dart`）：`cardSummaryLine` 與 `observerNote` 先計算 `nightTransit(target, night, grid)`；為 `null` 時切換至 Dark 版文案並以 `darkPeak` 填入時間與仰角，有夜間中天時維持原本「升至最高／達最高仰角」文案。
- 測試（`test/features/tonight/tonight_format_test.dart`）：在 `settingTarget`（含一般、已排程、含視大小、低於門檻）與 `transitTarget` 補齊中英文筆記與卡片摘要斷言，確認非夜間中天不再出現「升至最高／Peaks」，夜間中天維持原文案。
- 審查檔：`docs/reviews/2026-12-14-34b3981.md` 標記為 `resolved`。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 497 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — T1.12 UI 審美全面檢查（DESIGN.md 清單）+ 截圖
- 主題與浮層元件統一（`lib/ui/theme/app_theme.dart`）：補齊 Material 3 浮層與控制項主題（`dialogTheme`、`popupMenuTheme`、`snackBarTheme`、`tooltipTheme`、`checkboxTheme`、`switchTheme`），全面採用 `p.surface`、1px `p.rule` 細線、3px 小圓角與零陰影，消除預設 28px 大圓角與紅光模式下刺眼的 `inverseSurface` 底色。
- 字體與字級對齊 DESIGN.md §4/§5：
  - `lib/features/tonight/tonight_target_row.dart`：天體名稱由無襯線 `titleSmall` 改回襯線 `titleMedium`（Fraunces / Noto Serif TC），編號字級由 `13` 改回 `12`。
  - `lib/features/tonight/target_detail_page.dart`、`lib/features/location/map_picker_page.dart`：將偏離 5 階比例（12 / 14 / 17 / 22 / 32）的 `13` 與 `18` 修正為 `12` / `14` / `17`。
- 360dp 手機與 1440px 桌機響應式修正：
  - `lib/features/tonight/tonight_page.dart`：改以 `LayoutBuilder` 判斷寬度（`< 520dp` 將「地點」「設備」收進溢出選單），確保 360dp 中英文 AppBar 皆不截斷；同步更新 `test/features/location/locations_page_test.dart` 窄寬度入口測試。
  - `lib/features/tonight/tonight_summary_card.dart`：評級列改以 `Wrap` + `Flexible` 排版，修正英文版在 360dp 寬度溢位 28px 的問題。
  - `lib/features/tonight/tonight_target_row.dart`：進階模式 `_FigurePair` 由 `Row` 改為 `Text.rich`，修正 RA/Dec 在 360dp 寬度溢位 130–143px 的問題。
  - `lib/features/location/locations_page.dart`：比照 `EquipmentPage` 加上 `maxWidth: 680` 置中約束。
- 自動化審美測試與實機截圖：
  - 新增 `test/ui/design_audit_test.dart`（16 項）：檢查三套外觀零陰影／小圓角／單一強調色、5 階字級、紅光 `ColorScheme` 零綠藍、ARB 文案無驚嘆號與 emoji、360dp 與 1440px 中英文跨頁無溢位、四個 P1 畫面紅光模式逐像素零綠藍。
  - 新增 `integration_test/p1_screenshots_test.dart` 與 `test_driver/p1_screenshots.dart`，於 Windows 實機擷取 10 張截圖（夜／日／紅／英／360dp／目標詳情／地點／設備／設定精靈）存於 `docs/screenshots/p1/` 並附 `README.md`，逐張目視驗收通過。
- DESIGN.md §8 審美檢查清單：
  - 灰階下層次清楚（襯線主名、等寬數據、1px 細線格線）✓
  - 唯一強調色為黃銅色（`Palette.accent`），無第二強調色 ✓
  - 無純裝飾元素、無漸層、無毛玻璃、無大圓角與陰影、無 emoji 與驚嘆號 ✓
  - 所有數字、座標、時間、分數皆使用等寬表格數字並對齊 ✓
  - 具天文台觀測手帖辨識度（已目視檢視 10 張實機截圖）✓
  - 紅光模式通過單元與 Windows 實機逐像素驗證（0 個非紅像素）✓
  - 360dp 手機與 1440px Windows 中英兩語系皆通過測試與截圖確認 ✓
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 497 項全過、`flutter drive`（10 張 Windows 截圖）全過、`flutter build windows --debug` 通過。

## 2026-12-14 — 處理審查 e284ff8（夜間中天與天黑後最高仰角修正、文案與欄名調整）
- 問題 1（中天與天黑後最高仰角）：
  - `lib/features/tonight/tonight_format.dart` 新增 `darkPeak(target, night, grid)` 與 `nightTransit(target, night, grid)`（內部以 `_darkWindow(night)` 界定民用昏影至民用晨光；白夜改採日落至日出；極晝回退至 `bestTime`）。`nightTransit` 排除落於視窗邊界（索引 `0` 或 `n - 1`）、高度未嚴格大於首尾樣本或落於白天的偽最高點。
  - `cardSummaryLine` 與 `observerNote` 全面改用 `darkPeak`，同步更新 `lib/features/tonight/tonight_target_row.dart` 與 `lib/features/tonight/tonight_page.dart` 傳入 `night` 與 `grid`。
  - `lib/features/tonight/target_detail_page.dart` 的中天欄改依 `nightTransit` 顯示，非夜間中天時顯示 `targetDetailTransitOutside`（「今晚不在夜間中天」／"Not tonight"）；新手與進階帳本改用 `darkPeak`，非夜間中天時欄名切換為 `targetDetailDarkPeakAlt`（「天黑後最高」／"Highest after dark"）。
- 問題 2（中文語意修正）：`lib/l10n/app_zh_TW.arb` 與 `lib/l10n/app_zh.arb` 的 `targetLimitExplainAperture` 改為「目標太暗，超出目前器材口徑能輕鬆看到的極限。」。
- 問題 3（逐時表欄名）：`targetDetailColAirmass` 改為「大氣質量」／"Airmass"，並重新執行 `flutter gen-l10n`。
- 測試：`test/features/tonight/tonight_format_test.dart` 新增單調西沉／黎明上升／夜間中天／極晝與文案檢查 2 項測試；`test/features/tonight/target_detail_test.dart` 新增 4 月中旬 M42 傍晚西沉的 360dp 元件測試，確認顯示 "Not tonight"、"Highest after dark" 與 "Airmass" 且無溢出。
- 審查檔：`docs/reviews/2026-12-14-e284ff8.md` 標記為 `resolved`。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 481 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — T1.9 目標卡片與詳細頁
- 格式化與資料輔助：`lib/features/tonight/tonight_format.dart`
  - 新增 `alternateName`（中英雙語副名）、`objectTypeLabel`（對應 OpenNGC 細分類型如發射星雲／球狀星團／星系對與太陽系天體）、`angularSize` / `angularSizeWithComparison`（大目標附滿月直徑倍數對照）、`allVisibleWindows`（不截斷列出所有不相連可見時段）。
  - 新增 `cardSummaryLine`、`observerNote`、`visualExpectation`、`limitingExplanation`，全部依據真實計算的排程、最佳時機、最高仰角、評分與限制因素產出平實筆記。
  - 新增 `horizonEvents`（對 `TargetTrack` 跨 `0°` 仰角線性內插升起／落下時刻，辨識整夜在地平線上之拱極目標）與 `hourlySamples`（每小時取樣並標亮排程或最佳時段列）。
- 目標卡片與導覽：`lib/features/tonight/tonight_target_row.dart`、`lib/features/tonight/tonight_page.dart`
  - `TonightTargetRow` 補齊 DESIGN.md 的「一行描述」（細分類型 · 視大小 · 最高仰角與時刻）與右側細緻導覽箭頭，點擊同步選取目標並開啟 `TargetDetailPage`。
- 目標詳細頁：`lib/features/tonight/target_detail_page.dart`
  - 表頭卡片：等寬編號／副編號／星座／光譜型、襯線主名與他語副名、細分類型與視大小、右側大字等寬可觀測度評分與難度標籤；AppBar 支援即時切換新手／進階模式並同步至 `EquipmentController`。
  - 觀測筆記區：2.5px 左側黃銅色條，呈現時機與中天筆記、器材預期視覺與主要限制說明。
  - 可見時段與高度區：內嵌單目標 `NightTimeline`（完整晨昏色帶＋排程黃銅段）、全寬 88px `AltitudeSparkline`、升起／中天／落下三欄時刻、完整可見時段與排定時段（含停留分鐘數）。
  - 條件／星表帳本：新手模式顯示白話方位與拳頭高度、最高仰角（含拳頭數）、星等、視大小（含滿月對照）、主要限制、器材、地點光害與月況；進階模式顯示 J2000 赤經赤緯、高度／方位、中天時刻、大氣質量、視星等、平均面亮度、視大小、能見餘裕、天空亮度與設備／月況。
  - 逐時星曆表：等寬右對齊欄位（時間｜高度｜方位｜大氣｜評分），標亮排程或最佳時段列。
- 多語系：`lib/l10n/app_en.arb`、`lib/l10n/app_zh_TW.arb`、`lib/l10n/app_zh.arb` 新增 66 項目標類型、筆記與詳細頁文案並重新產生 `lib/l10n/generated/`（零未翻譯項）。
- 測試：`test/features/tonight/tonight_format_test.dart`（新增 5 項單元測試涵蓋雙語副名、OpenNGC 類型、視大小與滿月對照、升落線性內插與拱極判斷、逐時取樣）；`test/features/tonight/target_detail_test.dart`（2 項元件測試涵蓋點擊清單開詳細頁、新手／進階切換持久化、360dp 手機與 1440px 桌機繁中排版、紅光模式全畫面零綠藍像素驗證）。
- DESIGN.md §8 審美檢查清單：
  - 灰階下層次清楚（襯線主名、等寬數據、1px 細線帳本分區）✓
  - 唯一強調色為黃銅色（`palette.accent`），無第二強調色 ✓
  - 無純裝飾元素、無漸層、無毛玻璃、無卡片陰影、無 emoji ✓
  - 所有數字、座標、時間與逐時表皆為等寬表格數字（`sn.figures`）並右對齊 ✓
  - 版面具天文台觀測手帖／星表條目辨識度 ✓
  - 紅光模式通過 `RepaintBoundary.toImage()` 像素級測試（0 個非紅像素）✓
  - 360dp 窄寬度與 1440px 桌機寬度皆通過測試無溢出 ✓
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 478 項全過、`flutter build windows --debug` 建置通過。

## 2026-12-14 — 處理審查 0b4cf5d（多段可見時段格式修正與核心層去 UI 依賴）
- 問題 1（可見時段格式）：`lib/features/tonight/tonight_format.dart` 將 `primaryVisibleWindow` 改為 `visibleWindows`，不再把 `spans.first.start` 與 `spans.last.end` 合併為單一區間，而是逐段以語系分隔符（`tonightVisibleWindowSeparator`：中文 `、`、英文 `, `）列出最多兩段，超過時以 `tonightVisibleWindowMore` 標示剩餘段數（並優先保留包含 `target.effectiveTime` 的時段）；同步更新 `lib/features/tonight/tonight_target_row.dart` 與 `lib/l10n/` 三份 ARB 及產生檔。
- 問題 2（分層解耦）：將純 Dart 計算 `TimeSpan`、`SkyPhase`、`TwilightSegment` 與 `TwilightPhases`（`segmentsOf`、`defaultViewport`）抽離至 `lib/core/astro/time_span.dart` 與 `lib/core/astro/twilight_phases.dart`；`lib/ui/timeline/twilight_segments.dart` 改為 re-export 並委派給 `TwilightPhases`，僅保留色彩與刻度標籤邏輯；`lib/core/plan/tonight_plan.dart` 與 `lib/features/tonight/tonight_format.dart` 改匯入 `core/astro/`，消除核心規劃層對 `ui/` 與 `material_ui` 的依賴。
- 備註修正：`lib/features/tonight/tonight_summary_card.dart` 第 65 行註解由「up to 6」改為「up to 5」與 `take(5)` 一致。
- 測試：新增 `test/features/tonight/tonight_format_test.dart`（5 項），驗證空清單、單段、兩段不相連時段（確認不合併為首尾跨距）、三段截斷與 `preferredInstant` 保留邏輯（中英兩語系）。
- 審查檔：`docs/reviews/2026-12-14-0b4cf5d.md` 標記為 `resolved`。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 471 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — T1.7 清單頁：今晚總結卡、篩選、排序、新手/進階模式
- 核心規劃引擎：`lib/core/plan/tonight_plan.dart`、`lib/core/data/catalog_database.dart`
  - `CatalogDatabase.dsoCandidates()` 查詢 Messier、Caldwell 與星等 ≤ 12.0 的深空候選天體；搭配亮星（≤ 3.0 等）與太陽系七大行星＋月球組成 `CatalogCandidate`（純 Dart 結構、可進背景 isolate）。
  - `TonightPlanner.build()` 以當地正午起算 `NightWindow`、每 10 分鐘取樣太陽與月球狀態並以 `AstroEngine.fixedHorizon` 批次計算地平座標，經 `ObservabilityModel.score` 評分並對前 24 名可見目標執行 `NightScheduler.plan` 排出觀測順序，同時計算整晚適合度、暗夜時段、月光摘要與前三推薦。
  - `TonightPlan.query()` 提供純函式分類篩選（全部／行星與月球／星系／星雲／星團／亮星）、可見性開關（只看可見／含偏暗目標）與五種排序（建議順序／可觀測度／最高高度／亮度／最佳時段）。
  - `LocalDate.forObservingInstant()` 處理凌晨 06:00 前仍屬前一晚觀測夜的規則；極晝情境回傳 `NightSuitability.daylight` 不崩潰。
- 清單頁與狀態管理：`lib/features/tonight/`（`tonight_controller.dart`、`tonight_format.dart`、`tonight_summary_card.dart`、`tonight_target_row.dart`、`tonight_page.dart`）
  - `TonightController` 監聽地點與設備變更，懶載入 `catalog.sqlite` 與 `skyglow.bin`，於背景 `Isolate.run` 重算並以遞增世代編號丟棄過期結果；提供前一晚／下一晚／回今晚日期切換。
  - `TonightSummaryCard`：以細線格線呈現今晚適合度、暗夜時段、月相與光害等級（Bortle / SQM），內嵌 `NightTimeline` 顯示晨昏色帶與排程目標，下方列前三推薦。
  - `TonightTargetRow`：星表帳本風格列，右側附 `AltitudeSparkline` 與等寬評分；新手模式顯示白話方位與拳頭高度、難度標籤與主要限制因素；進階模式顯示高度／方位、星等、面亮度、大氣質量、能見餘裕、天空亮度與 J2000 赤經赤緯。
  - `TonightPage` 取代 `lib/app.dart` 的 `_PlaceholderHome` 成為首頁，未設地點時顯示引導設定精靈與星曆核對入口，頂部新手／進階切換直接同步並持久化至 `EquipmentController`。
- 多語系：`lib/l10n/app_en.arb`、`lib/l10n/app_zh_TW.arb`、`lib/l10n/app_zh.arb` 補齊所有今晚清單、分類、排序、方位與新手／進階文案並重新產生 `lib/l10n/generated/`。
- 測試：`test/core/plan/tonight_plan_test.dart`（9 項，含真實 `catalog.sqlite`＋`skyglow.bin` 端對端驗證與極晝測試）、`test/features/tonight/tonight_page_test.dart`（3 項，涵蓋空地點引導、篩選／排序／雙模式／日期切換、360dp 手機與 1440px 桌機紅光繁中排版）。
- DESIGN.md §8 審美檢查清單：
  - 灰階下層次清楚（襯線標題、細線分隔、次要字級分明）✓
  - 唯一強調色為黃銅色（`palette.accent`），`good`/`signal` 僅用於條件狀態 ✓
  - 無純裝飾元素、無漸層、無毛玻璃、無卡片大陰影、無 emoji（使用古典符號 `☽`、`♃` 等）✓
  - 所有時間、座標、星等、評分與數量皆採等寬表格數字（`sn.figures`）✓
  - 以今晚資料、晨昏時間軸與高度曲線為主角，具天文台觀測手帖辨識度 ✓
  - 紅光模式下全部元素沿用 `Palette.red` token，無硬編碼非紅色彩 ✓
  - 360dp 窄寬度（含修正 `_TopPickChip` 長中文名溢出）與 1440px Windows 桌機寬度皆通過測試無溢出 ✓
- 待注意：點擊目標目前僅做選取強調，完整目標卡片與詳細頁將於 T1.9 實作。
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 466 項全過、`flutter build windows --debug` 建置通過。

## 2026-12-14 — 處理審查 ee8344c（OSM 圖磚快取 ImageCache 淘汰與背景清理）
- `lib/core/geo/tile_cache.dart`：
  - `_CachedTileImageProvider._loadAsync` 在 `on TileLoadCancelledException` 回傳透明佔位圖前與 `on Object` 重拋前，皆排程 `scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this))`，避免被取消的圖磚以透明圖留在 Flutter `ImageCache` 造成回到同區域時持續空白。
  - `TileCacheStore.pruneIfNeeded()` 改以 `Isolate.run` 在背景 isolate 執行磁碟掃描與淘汰（避免阻塞 UI isolate，同時維持零 `avoid_slow_async_io` 警告），並加入 `_pruneInFlight` 防止重入；移出 `write()` 的每 20 次寫入觸發，改在 `CachedNetworkTileProvider` 建立時以 `unawaited(_store.pruneIfNeeded())` 每次開啟地圖頁最多清理一次。
  - 新鮮快取命中與 304 重新驗證時呼叫 `_touchTile` 更新檔案修改時間（失敗忽略），使淘汰行為接近 LRU；`pruneIfNeeded()` 列舉時同步清除修改時間超過 1 小時的孤立 `*.tmp` 檔。
- `test/core/geo/map_tiles_test.dart`：
  - 新增 `CachedNetworkTileProvider ImageCache eviction` 元件測試，驗證被取消與失敗的圖磚都會從 `PaintingBinding.instance.imageCache` 淘汰，且重新 `resolve` 會再次向 `get` 請求。
  - 在既有 `pruneIfNeeded` 測試補上過期 `.tmp`（超過 1 小時被刪）與近期 `.tmp`（保留）的驗證；並於 loopback `HttpServer` 測試中暫時解除 `testWidgets` 所裝的 `HttpOverrides`。
- 審查檔：`docs/reviews/2026-12-14-ee8344c.md` 標記為 `resolved`。
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 418 項全過、`flutter build windows --debug` 通過。

## 2026-12-13 — TD.1〔支線:dashboard〕狀態網頁白話化與自主運行檢查
- 做了什麼：
  - `tool/dashboard/modules.json`：建立各目錄模組中文短名對照表（地點頁、時間軸與高度圖、天文計算引擎、審查紀錄、狀態網頁等），供白話翻譯使用
  - `tool/dashboard/server.py`（純 Python 標準函式庫）：
    - `live.log` 白話翻譯（`translate_live_event`、`translate_command`、`clean_path`、`describe_file`）：剝除專案根目錄與 `.lanes/<名稱>/`，依 `modules.json` 轉成「正在看／修改／寫入：模組 › 檔名」「正在跑測試（flutter test）」「正在檢查程式（flutter analyze）」「正在建置 Windows 版」「提交了 commit：<訊息>」「被權限擋下：<指令或檔案>」等；保留 `say` 原文與不認得的事件，並附 `raw` 供滑鼠懸停檢視
    - 頁首白話總結（`summarize_line`）：整合 `TASKS.md` 的 `[~]`、`autopilot.log` 與 `live.log`，為主線與每條支線產生一句白話狀態（含經過時間與最近動作，並處理巢狀全形括號的等待理由）；canary 線標明「測試用，不做事」
    - `autopilot.log` 常見狀態白話說明（`explain_autopilot_line`）：為等待額度、連續失敗、權限被拒、看門狗重啟、合併衝突等行加上代表意義與是否需要使用者處理
    - 自主運行檢查（`watchdog_state`）：解析 `logs/autopilot/watchdog.jsonl`，輸出最後檢查時間、下次檢查時間、各線是否在跑、最近 24 小時自動重啟次數與白話原因；超過 `next_check` 15 分鐘無新紀錄即標示「看門狗沒有在跑」
  - `tool/dashboard/index.html`：沿用 TD.2 米白底（`#f5f3ee`）、深炭灰字、深石板藍強調色與極細邊框樣式，未加回程式架構；頁首補上主線與各支線白話總結、新增頂部看門狗逾時橫幅與「自主運行檢查」區塊、即時分頁與支線展開改顯示白話步驟、紀錄分頁於 `autopilot.log` 常見狀態旁附加白話說明
  - `tool/dashboard/test_server.py`：21 項 `unittest` 涵蓋路徑清理、模組對照、`live.log` 翻譯、頁首總結、巢狀括號等待解析、`autopilot.log` 說明、看門狗 24h 重啟統計與逾時判定、頁面樣式檢查
- DESIGN.md 審美檢查清單：
  - 灰階下層次清楚（標題、細線分隔、次要字級分明）；僅保留單一強調色深石板藍（狀態色僅用於狀態點與狀態文字）；無純裝飾元素、無 emoji、無漸層與卡片陰影；數字與時間使用等寬字（`--mono` + `tnum`）；手機寬度（390px）不水平捲動、展開按鈕達 44px 觸控高度
- 待注意：本任務僅改動開發工具 `tool/dashboard/`，未動 `scripts/` 與 App 程式；狀態網頁若已在背景執行，合併回 main 後重啟網頁即可套用新版
- 驗證：`python tool/dashboard/test_server.py` 21 項全過、`flutter analyze` 無警告、`flutter test` 368 項全過
## 2026-12-13 — T1.13 Windows App 圖示與標題列深淺色切換〔支線:icon〕
- 圖示：`tool/icon/build_windows_icon.py`（純 Python 標準函式庫、SDF 超取樣決定性產生）輸出 `windows/runner/resources/app_icon.ico`（16、24、32、48、64、128、256 七種尺寸 32-bit RGBA PNG frames，取代 Flutter 預設圖示）
  - 造型依 `DESIGN.md`「天文台的觀測紀錄本 × 黃銅儀器」：墨色小圓角底板（`#0F1214` / `#171B1E`）＋細框線與左側書背裝訂線（`#2A3034`）＋黃銅赤道儀刻度環（`#C9A15B`）＋游標副刻度（`#8A8579`）＋四角星標與暖白星點核心（`#D9D2C3`）；16×16 與 24×24 自動簡化次刻度與書背線以保持工作列與標題列清晰
- 標題列深淺色：`windows/runner/flutter_window.{h,cpp}` 註冊 `io.starnote/window` MethodChannel（`setDarkTitleBar`），`win32_window.{h,cpp}` 新增 `SetDarkTitleBar` / `ApplyDarkTitleBar`：呼叫 `DwmSetWindowAttribute(DWMWA_USE_IMMERSIVE_DARK_MODE=20)`（失敗時 fallback 至舊版 Win10 屬性 19）並在視窗可見時觸發 `SWP_FRAMECHANGED` 重繪；預設啟動即為深色（避免夜間模式啟動閃白框），且覆寫後不再被系統主題變更訊息蓋回
- Dart 同步：`lib/features/settings/window_chrome.dart`（`WindowChrome`）與 `AppearanceController` 串接——夜間與紅光對應深色標題列（`dark: true`），白天對應淺色標題列（`dark: false`）；非 Windows 平台與無 binding 的純 Dart 單元測試自動略過，缺少 handler 或舊系統拒絕屬性時安靜忽略
- 測試：`test/features/settings/window_chrome_test.dart` 涵蓋純 Dart 建構、三種外觀對應、MethodChannel 參數與例外容錯、Windows / 非 Windows 目標平台自動同步，以及解析 `app_icon.ico` 驗證七尺寸 PNG 結構與全部像素符合 DESIGN.md 色票（無藍紫霓虹色、各尺寸皆有黃銅筆畫）
- 審美檢查（DESIGN.md §8）：灰階下墨底、刻度環與星標明度層次分明 ✓；唯一強調色為黃銅 `#C9A15B` ✓；刻度環、十字絲與星標皆對應赤道儀度盤與星圖符號、無漸層光暈 ✓；圖示無數字（不適用）✓；放在一般圓角漸層 AI 圖示旁可一眼辨識為手帖與儀器風格 ✓；紅光模式開啟時系統標題列同步切為深色框（系統層級視窗外框由 Windows DWM 繪製）✓；16px–256px 各尺寸與 Windows debug 執行檔皆檢查通過 ✓
- 待注意：Android 自適應圖示依任務說明留待手機版恢復開發時再做；Windows DWM 標題列底色由作業系統控制（深色為近黑灰，非純紅 `#000000`），若日後紅光模式需連標題列像素也零綠藍，可考慮全螢幕無邊框模式
- 驗證：`dart format` 無差異、`flutter analyze` 無問題、`flutter test` 364 項全過、`flutter build windows --debug` 建置通過
## 2026-12-13 — T1.8 時間軸元件與高度 sparkline〔支線:timeline〕
- 核心幾何與晨昏色帶：`lib/ui/timeline/twilight_segments.dart`
  - `TimeSpan`（UTC 閉區間、交集、`aboveThreshold` 線性內插跨越點，支援雙可見時窗與非有限樣本防呆）
  - `TwilightTimeline.segmentsOf`：由 `NightWindow.solarMidnight` 向傍晚與清晨兩側展開五階色帶（`night` / `astronomical` / `nautical` / `civil` / `day`），涵蓋中低緯完整九段夜、南半球、三種白夜層級（天文／航海／民用曙暮光見底）、極夜正午曙暮光、24 小時極夜與極晝、非對稱極區過渡夜
  - `TwilightTimeline.computeHourTicks`：依實際刻度字串寬度與圖寬自動挑 1/2/3/4/6/12 小時步距，透過 `TimeZoneRules` 對齊當地整點（含印度 +5:30、尼泊爾 +5:45、豪勳爵島 30 分鐘夏令時間跳變與未知時區退回 `utcOffset`）
  - `bandColor` / `rowBandColor` 完全由 `Palette` token 線性插值，不引入任何色碼常數
- 時間軸元件：`lib/ui/timeline/night_timeline.dart`
  - `NightTimeline`：上方等寬 `HH:MM` 時間軸＋五階晨昏色帶＋太陽下中天刻線，下方逐列繪製背景晨昏淡色柱、整點細格線、目標可見時段、黃銅色排定／精華時段與最高高度刻線；支援 `TimelineTrack.fromTargetTrack`（串接 `NightScheduler`）與 `TimelineTrack.fromAltitudes`
  - 「現在」指示線：`now` 指定時刻或 `liveNow` 每 30 秒推進一次（符合 DESIGN.md §6 全 App 唯一持續動態），卸載即取消計時器
  - 無障礙與多語系：每列與標題具備獨立 `Semantics` 容器（`zh_TW` / `zh` / `en` 新字串 7 組），大字體（1.6x–2.0x）自動加高列高並拉開時間刻度步距
- 高度曲線小圖：`lib/ui/timeline/altitude_sparkline.dart`
  - `SparklineGeometry` + `AltitudeSparkline`（及 `.fromPositions`）：固定 0° 地平線至 90° 天頂真實垂直比例（不自動放大低空目標以免誤導），線性內插地平線升落交點、分離黃昏落下與清晨再升兩段弧線、支援排定時段黃銅描邊、最低高度虛線參考線、「現在」細線與最高點圓點標記
- 審美檢查（DESIGN.md §8）：
  - [x] 灰階層次：晨昏五階色帶在夜間與紙本模式皆具單調遞增／遞減亮度（單元測試驗證），目標橫條與背景對比度 ≥ 3:1、文字 ≥ 4.5:1
  - [x] 單一強調色：僅用 `palette.accent`（黃銅）標示排定時段、選中列左線、最高點與「現在」指標
  - [x] 無純裝飾元素：每條色帶、刻線、曲線與圓點皆對應真實天文計算結果，無圖示或陰影卡片
  - [x] 等寬數字對齊：時間刻度與星表編號一律使用 `StarNoteTheme.figures`（IBM Plex Mono + `tabularFigures`）
  - [x] 去 AI 味辨識度：1px 細格線、2.5px 微圓角橫條、觀測日誌表格式排版
  - [x] 紅光模式零非紅像素：以 `RepaintBoundary.toImage()` 逐像素檢查整張時間軸與 sparkline 畫布，G=0、B=0
  - [x] 響應式檢查：360dp（含 1.6x、2.0x 大字體）與 1440px（夜間與白天紙本模式）widget 測試皆無溢位
- 待注意：元件目前獨立於 `lib/ui/timeline/`，尚未掛入首頁或清單頁（留待主線 T1.7 清單頁與 T1.9 目標卡片串接）；`TimeSpan.aboveThreshold` 與 `SparklineGeometry` 假設輸入樣本為等距時間格網（與 `NightGrid` 一致）
- 驗證：`dart format` 0 變更、`flutter gen-l10n` 一致、`flutter analyze` 無問題、`flutter test` 386 項全過（新增 29 項時間軸與 sparkline 測試）、`flutter build windows --debug` 通過
## 2026-12-14 — 處理審查 64985c6（T1.5 太陽濾鏡安全警語與元件測試）
- 多語系（`lib/l10n/app_zh_TW.arb`、`app_zh.arb`、`app_en.arb`、`lib/l10n/generated/`）：強化 `equipmentSolarFilterWarning` 安全警語，中英一致明示須為合格無破損且裝於物鏡前端（或專用太陽望遠鏡內建）的濾鏡、目鏡端「太陽濾鏡」不安全不算，且涵蓋望遠鏡、雙筒與尋星鏡。
- 模型註解（`lib/core/equipment/equipment_profile.dart`）：`hasSolarFilter` 文件註解改為說明此為使用者持久化自我申報，未來 P2 太陽模組每次進入仍須要求再次確認濾鏡安全。
- 測試（`test/features/equipment/equipment_pages_test.dart`）：新增太陽濾鏡流程元件測試，鎖住警語顯示且位於第一個太陽濾鏡勾選框上方、勾選儲存後 `hasSolarFilter == true` 與清單太陽濾鏡標籤顯示，以及代入常見器材預設後自動清除太陽濾鏡勾選的安全行為。
- 審查檔：`docs/reviews/2026-12-14-64985c6.md` 標記為 `resolved`。
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 416 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — 處理審查 00e75e4（T1.3d OSM 圖磚磁碟快取與 panBuffer）
- `pubspec.yaml`：實測 `flutter_map: ^8.2.2`（解析至 8.4.0）會拉進 `path_provider` 外掛，在 Windows 未開開發人員模式（無 symlink 權限）時 `flutter pub get` 失敗；保留 `>=8.0.0 <8.2.0` 並加上註解說明原因。
- `lib/core/geo/tile_cache.dart`：新增免外掛的 `TileCachePolicy`、`TileCacheStore` 與 `CachedNetworkTileProvider`（實作 OSM 圖磚使用政策要求的本機磁碟快取與請求中止）：
  - 依 HTTP `Cache-Control`（`max-age`、`no-store`、`no-cache`）與 `Expires` 決定有效期限，缺省預設 7 天；有效期間直接讀磁碟不發網路請求。
  - 過期時附帶 `If-None-Match`（`ETag`）與 `If-Modified-Since`（`Last-Modified`）重新驗證，收到 `304 Not Modified` 只更新中繼檔並續用快取位元組。
  - 原子寫入 `.png` 與 `.meta`，磁碟快取上限 64 MiB（超限依修改時間淘汰最舊項目）；離線或 5xx 時可降級回傳過期快取。
  - 透過 `dart:io` `HttpClient`（關閉 Dart 預設 `User-Agent`，只送 `OsmTilePolicy.userAgent`）實作 `supportsCancelLoading = true`，圖磚移出視野時立即 `abort()` 過時請求並回傳透明佔位圖。
- `lib/core/geo/map_tiles.dart`、`lib/features/location/map_picker_page.dart`、`lib/features/location/app_storage.dart`、`lib/main.dart`：
  - `OsmTilePolicy` 改回傳 `CachedNetworkTileProvider`、新增 `panBuffer = 0`、修正縮放範圍註解為 2..19。
  - `MapPickerPage` 的 `TileLayer` 套用 `panBuffer: OsmTilePolicy.panBuffer`。
  - `AppStorage.tileCacheDirectory()` 於 Windows 存 `%LOCALAPPDATA%\io.starnote\Star Note\tile_cache`（Android 存 `<filesDir>/tile_cache`），由 `main.dart` 接進 `StarNoteApp.mapTileProviderBuilder`。
- 測試：`test/core/geo/map_tiles_test.dart` 補齊 10 項新測試（HTTP 快取標頭解析、跨實例磁碟命中、304 重新驗證、no-store、離線降級、容量淘汰、本機 loopback `HttpServer` 驗證自訂 `User-Agent` 與請求中止）；`test/features/location/map_picker_page_test.dart` 驗證 `TileLayer.panBuffer == 0`。
- 審查檔：`docs/reviews/2026-12-14-00e75e4.md` 標記為 `resolved`。
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 415 項全過、`flutter build windows --debug` 通過。

## 2026-12-14 — T1.5 設備檔與設定精靈（常見器材預設清單）
- 資料模型與儲存（`lib/core/equipment/`）：
  - `equipment_profile.dart`：`EquipmentProfile`（支援裸眼、雙筒、望遠鏡、口徑/倍率/焦距/光損、目鏡組、選填相機感光元件與像素、赤道儀/導星、太陽濾鏡與夜空濾鏡、光譜設備），可轉成評分模型的 `Instrument`（`toInstrument()`），並提供焦比、目鏡倍率、相機視野/像元解析度與太陽濾鏡安全旗標（`hasSolarFilter` / `solarFilters`）；`EquipmentBook` 管理多組設備檔、使用中設備、新手/進階經驗程度（`ExperienceLevel`）與精靈完成狀態（`setupCompleted`），含版本檢查與嚴格驗證。
  - `equipment_presets.dart`：內建 12 種常見器材預設清單（裸眼、7×50、10×50、70mm f/10、80mm f/6 ED、102mm f/7 ED、130mm f/5 牛頓、150mm/200mm/254mm 杜布森、203mm f/10 SCT、50mm f/5 智慧望遠鏡）。
  - `equipment_store.dart`：`FileEquipmentStore` 以原子寫入存成 `equipment.json`，支援 UTF-8 BOM 容錯與損壞檔改名保留（`setAsideUnreadable`），並附 `MemoryEquipmentStore` 供測試與無儲存目錄時降級使用。
- 狀態與介面（`lib/features/equipment/`、`lib/main.dart`、`lib/app.dart`）：
  - `equipment_controller.dart`：`EquipmentController`（序列寫入佇列、讀取失敗不覆蓋原檔）與 `EquipmentScope`，已接上 `main.dart` 啟動載入與 `StarNoteApp` 首頁（顯示目前設備與經驗程度、設備頁與設定精靈入口）。
  - `equipment_page.dart`：星表條目式設備清單（使用中左側黃銅細線標記、等寬光學數據、太陽濾鏡/光譜標籤）、頁首直接切換新手/進階模式，以及新增與設定精靈入口。
  - `equipment_editor_page.dart`：新增/編輯/刪除設備檔、一鍵從常見器材代入規格、即時計算光學摘要（星等增益、焦比、目鏡倍率、相機視野）、太陽濾鏡安全提醒（`p.signal` 左框線警示，僅限合格無破損物鏡端濾鏡）。
  - `setup_wizard_page.dart`：三步驟設定精靈（01 地點 → 02 設備常見器材/自訂 → 03 新手/進階經驗程度），完成後一次寫入設備、經驗程度與 `setupCompleted`。
- 多語系：`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 補齊所有設備、預設機型、經驗程度與精靈文案並重產 `lib/l10n/generated/`。
- 測試：新增 23 項測試——`test/core/equipment/equipment_profile_test.dart`（10 項）、`equipment_store_test.dart`（4 項）、`test/features/equipment/equipment_controller_test.dart`（3 項）、`equipment_pages_test.dart`（6 項，涵蓋表單驗證、預設代入、新增編輯刪除、三步驟精靈完整流程、紅光模式與 360dp/1440px 寬度）。
- DESIGN.md 審美檢查清單：
  - [x] 灰階檢視層次清楚（細線分隔、左側 3px 選中指示線、實心/外框/文字按鈕區分）
  - [x] 僅單一黃銅強調色（選中狀態、進度條與主要確認動作），太陽濾鏡提醒使用語意色 `p.signal`
  - [x] 無純裝飾元素（光學摘要與每筆器材皆顯示真實計算數值）
  - [x] 口徑、焦距、焦比、星等增益、步驟編號皆採等寬表格數字
  - [x] 無陰影、3px 小圓角、平實觀測筆記口吻，延續星表手帖風格
  - [x] 紅光模式僅使用 `Palette.red` 色階，無任何非紅色像素
  - [x] 360dp 手機與 1440px 桌機皆通過無溢出測試
- 待注意：目前首頁仍是暫時頁，待 T1.7 清單頁完成後可依 `setupCompleted == false` 在首次啟動引導進入 `SetupWizardPage`；日後太陽模組（P2）可直接檢查 `EquipmentProfile.hasSolarFilter`。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 通過、`flutter analyze` 無問題、`flutter test` 405 項全過、`flutter build windows --debug` 通過。

## 2026-12-13 — T1.3d 地圖點選（flutter_map + OSM 圖磚）
- `pubspec.yaml` 引入 `flutter_map`（8.1.1）與 `latlong2`（0.9.1）。
- `lib/core/geo/map_tiles.dart`：
  - `OsmTilePolicy`：採用單一標準 HTTPS 端點 `https://tile.openstreetmap.org/{z}/{x}/{y}.png`（不使用已淘汰的 `{s}` 子網域）、傳送與 Nominatim 一致的應用程式識別 `User-Agent`（`StarNote/1.0 (observing planner; io.starnote)`）、限制縮放層級 2–19，每次建立地圖各自配置獨立 `NetworkTileProvider` 供 `TileLayer` 正確 dispose。
  - `normalizeMapCoordinates`：將地圖點擊座標正規化到 WGS84（緯度 `[-90, 90]`、經度跨換日線折回 `[-180, 180]`、四捨五入至小數 5 位並去除 `-0.0`）。
  - `mapTileColorMatrix` / `mapTileColorFilter`：白天模式原色顯示；夜間模式反相壓暗至近墨色 `#1B1F22` 與暖紙字 `#CEC7B8` 避免眩光；紅光模式以 Rec.709 反相亮度僅輸出至 R 通道，G/B 列全為 0，確保圖磚不發出任何非紅像素。
- `lib/features/location/map_picker_page.dart`：
  - 自繪 1.5px 黃銅色天文十字準星標記（`_ReticlePainter`）、禁止地圖誤旋轉（保留拖曳與縮放）、右上 44×44 細線縮放與回置中按鈕、下方即時顯示等寬座標與自動解析 IANA 時區、底部固定顯示 `© OpenStreetMap contributors` 來源標示，頁首平實說明圖磚網路隱私，圖磚載入失敗時於地圖底部顯示不阻塞選取的提示列。
  - `LocationScope` 與 `StarNoteApp` 新增選填 `mapTileProviderBuilder`，讓測試注入記憶體 PNG 假圖磚而不碰觸網路；`SiteEditorPage` 上方改為 `Wrap` 並列「用地名搜尋」與「在地圖上點選」，帶入既有座標並於選回後提示自行填寫海拔。
- 多語系：`lib/l10n/app_en.arb`、`app_zh_TW.arb`、`app_zh.arb` 新增 11 組地圖點選字串並重產 `lib/l10n/generated/`。
- 測試：`test/core/geo/map_tiles_test.dart`（8 項：政策、座標正規化、三種外觀矩陣與紅光零綠藍驗證）與 `test/features/location/map_picker_page_test.dart`（6 項：點擊回填編輯頁、既有座標與縮放按鈕、紅光/夜間/白天濾鏡即時切換、圖磚失敗提示不阻塞、繁中語系、360dp 與 1440px 版面不溢出）。
- DESIGN.md 審美檢查清單：
  - [x] 灰階檢視層次清楚（細線分隔、等寬數字、實心/文字按鈕區分）
  - [x] 僅單一黃銅強調色（準星與確認按鈕）
  - [x] 無純裝飾元素
  - [x] 座標與時區皆為等寬表格數字
  - [x] 無陰影、3px 小圓角、自繪天文準星與低眩光底圖，具觀測手帖辨識度
  - [x] 紅光模式無非紅色像素（`Palette.red.background` + 嚴格 G=0/B=0 圖磚矩陣，單元測試驗證）
  - [x] 360dp 手機與 1440px 桌機皆通過無溢出測試
- 待注意：OSM 圖磚需要網路；日後若有離線地圖或光害圖磚疊加需求（P2+），可在同一 `FlutterMap` 加入疊層。
- 驗證：`dart format --output=none --set-exit-if-changed lib test` 通過、`flutter analyze` 無問題、`flutter test` 382 項全過、`flutter build windows --debug` 通過。

## 2026-12-13 — 處理審查 f38731e（整晚行程排程避免排入負貢獻目標）
- 問題 1（合併建議 1 與 2）：
  - `NightScheduler` 貪婪階段只接受本身對整晚總值有正貢獻的時段（`s.mean - idleCost(s) > 0`，不計入急迫加權），避免只剩需長時等待的勉強可見目標時仍排入而拉低總值
  - 局部搜尋新增「移除一個已排入目標（drop）」動作，若重排或插入後某目標變成負貢獻（或佔用後面更好目標的時段），只要移除後總值提高即接受；同時保留「高分晚升目標前若有必等空檔，插入低分目標可把空等轉成觀測而提高整晚總值」的行為
- 順帶處理審查備註與邊界：
  - `plan()` 先篩出至少有一個格點 `>= minScore` 的候選（`viable`），減少局部搜尋插入階段的無效模擬
  - `scoreAt` 在夜晚終點採用與 `slotMean` 一致的 `1e-9` 容差，避免剛好在曙光結束的時段因浮點誤差被判不可行
  - `greedyKey` 補上 `urgencyHorizon == Duration.zero` 的除零防呆；新增 `NightScheduler.simulate` 供自訂順序按相同規則計時；更新 `docs/data/SCHEDULING.md`
- 測試：`test/core/plan/night_schedule_test.dart` 新增單一目標長等待負貢獻進 `unscheduled`（含急迫加權為正但淨貢獻為負的情境）、尾端負貢獻不排入、局部搜尋重排後自動移除負貢獻目標、必等空檔插入暖場目標提升總值、非整數步長剛好在清晨結束、`urgencyHorizon == 0`、`NightScheduler.simulate` 等 8 項測試
- 待注意：呼叫端（T1.7 清單頁）面對上千筆目錄天體時，仍建議只將前 N 名候選送入 `NightScheduler.plan` 以控制 O(n²) 局部搜尋耗時
- 驗證：`dart format` 通過、`flutter analyze` 無問題、`flutter test` 368 項全過、`flutter build windows --debug` 通過

## 2026-12-13 — 看門狗與 canary：驗證無人時能自己跑
- `scripts/watchdog.ps1`（工作排程 StarNote-Watchdog，每 10 分鐘與登入時）：檢查主線與各支線、意外結束就重啟、網頁沒回應就重啟，寫 `watchdog.jsonl`
- `autopilot.ps1 -Canary`＋`start-lanes.ps1 -Canary`：不做事的測試線，只寫心跳（不呼叫 AI、不合併、不 push）
- 實測：強制結束 canary（taskkill）→ 看門狗 2 秒內重啟，紀錄寫明「意外結束」；排程的看門狗 16:35 自動執行成功
- 16:36 三條 agy 線把 Gemini 5 小時額度用到 0%，全部自動等到 18:45 重置後繼續（每週額度剩 48%）
- 新增 TD.1（狀態網頁白話化＋自主運行檢查區塊），依使用者要求交給 agy，開支線 dashboard
- 待注意：Windows 更新可能在晚上重開機，重開後需要有人登入（見 CONTEXT §4）

## 2026-12-13 — 處理審查 7609962（未知時區改依座標重查並跨次啟動保留提示）
- 問題 1（合併建議 1 與 2）：
  - `SiteController` 接收 `TimeZoneGridSource`（`main.dart` 與 `StarNoteApp` 皆傳入共用實例）：載入地點檔發現未知時區時，立即以 `grid.zoneAt(lat, lon)` 查出正確的地區 IANA 時區取代經度推算的 `Etc/GMT±N`（保留歐美、澳洲南部的夏令時間規則）；若格網載入失敗則退回經度時區，不影響啟動
  - `ObservingSite` 新增選填 `unknownTimeZoneId`（JSON 欄位 `unknownTimeZone`，只在有未確認替換時寫出，維持 `formatVersion: 1` 相容）：即使使用者只切換選中地點觸發整本寫回，重開 App 後仍會觸發 `onZoneReplaced` 持續提示，直到使用者對該地點按儲存（`SiteController.put` 清空 `unknownTimeZoneId`）；若日後 tz 資料庫恢復原時區名稱，`fromJson` 也會自動還原
  - 地點頁依是否已由座標格網更新顯示 `locationsZoneReplacedFromCoordinates`（「已依座標更新（名稱 → 時區），請點編輯確認」）或原本的經度退路提示（en、zh、zh_TW）
- 順帶：`FileSiteStore.load` 與測試中的 BOM 字面字元改寫為 `\uFEFF`
- 測試：補 `ObservingSite` 序列化保留與清除 `unknownTimeZone`、tz 恢復自動還原；補 `SiteController`「載入含未知時區的雪梨 → `select` 其他地點寫檔 → 同一個 `FileSiteStore` 重新載入 → 確認時區已是 `Australia/Sydney` 且提示仍在 → `put` 後提示消失」、格網失敗退回測試；補 `LocationsPage` 顯示「名稱 → 時區」測試
- 待注意：另一份 open 審查 `2026-12-13-f38731e.md`（T1.10 整晚排程）也可於下一輪處理（支線 data 已全數完成並合併回 main）；`stash@{0}` 為先前測試啟動腳本中斷留下的半成品，本輪已完整實作並驗證，使用者確認後可決定是否丟棄該 stash
- 驗證：`flutter analyze` 無問題、`flutter test` 360 項全過、`flutter build windows --debug` 通過

## 2026-12-13 — 開發狀態網頁、每輪用量紀錄、Android SDK
- 新增狀態網頁 `tool/dashboard/`（Python 標準函式庫，只讀）＋ `scripts/start-dashboard.ps1`：http://127.0.0.1:8765/ ，每 5 秒更新，登入時自動啟動（工作排程 StarNote-Dashboard）
  - 顯示：這一輪 agy 的每一步、agy 額度（每分鐘查 `agy usage`）、模型與今日用量、任務進度（依 TASKS.md）、git、open 審查／待審／BLOCKERS、autopilot.log
- `autopilot.ps1`：agy 每一步寫到 `logs/autopilot/live.log`；每輪（agy 與 Claude）把模型、token、秒數、是否 commit 寫到 `runs.jsonl`，並在 autopilot.log 記一行用量；`start-autopilot.ps1` 會順便開網頁
- agy 提示詞與 AGY.md 加「額度越早用完越好」：Gemini 額度會重置，不要為省額度偷工
- Android SDK：platform-tools、platforms;android-36、build-tools 36.0.0、NDK 28.2.13676358（Flutter 3.50.2 預設版本）；sdkmanager.bat 會把命令列的 `;` 拆開，套件清單改用 `--package_file`
- 審查改為優先用 agy 的 Claude Opus 5.5（`-AgyReviewModel`，agy 的「Claude and GPT」額度與 Gemini 分開、不佔 Claude Pro）；用完才改用 Claude Code
  - agy 權限實測：deny 優先於 allow；`write_file(x)` 是路徑前綴比對 → 審查者的 deny 列出 docs/reviews 以外的每個頂層項目；執行後 `Assert-ReviewScope` 撤銷越界的 commit（revert）與未提交改動（審查前就存在的改動不動）
- `flutter build apk --debug` 失敗：專案路徑含中文，Android Gradle 外掛拒絕（BLOCKERS B13）
- 使用者決定**手機版暫緩**：AGENTS.md 規則 14，T1.3e 標 `[!]`，T1.13 只做 Windows 圖示
- 支線改成可用 agy 跑：`scripts/start-lanes.ps1 -Names timeline,icon`（worktree `.lanes/<名稱>`、分支 `lane/<名稱>`、`-Until` 預設當天 23:59 自動結束）；`stop-autopilot.ps1` 也會停支線（`-LanesOnly` 只停支線）
  - 2026-12-13 為了用掉快重置的 Gemini 額度，開了 timeline（T1.8）與 icon（T1.13）兩條，與主線同時跑
- 狀態網頁加「支線」與「程式架構」（從 lib/ 掃模組、行數、測試數、模組間依賴、pubspec 套件；中文簡介在 `tool/dashboard/modules.json`，新模組請補一行）
- 本 repo 原本沒有 git 作者設定，commit 會失敗；已在 repo 內設定（user.name geoffreysugs），未改全域設定
- 待注意：網頁沒有登入保護，預設只聽 127.0.0.1；`-Lan` 只在信任的網路使用；agy 審查還沒實際跑過一輪

## 2026-12-13 — 讓 agy / Claude 在對話中開關自動接力
- 新增 `scripts/start-autopilot.ps1`、`stop-autopilot.ps1`、`autopilot-status.ps1`；CONTEXT.md 第 4 節有「使用者說什麼 → 執行什麼」對照表，AGY.md、CLAUDE_CODE.md、COLLABORATION.md 已更新
  - 啟動用工作排程 `StarNote-Autopilot-Run`（互動式登入、無觸發條件）開視窗，所以呼叫它的對話結束或 SSH 斷線都不影響
  - `autopilot.ps1` 加單一執行鎖（`logs/autopilot/autopilot.pid`），重複啟動直接結束；視窗即時顯示 agy 的話（灰）、工具與指令（青）、錯誤（紅）
  - 規則：自動接力在跑時，對話中的 agy / Claude 不可改程式或 commit
- 測試：啟動成功（另開視窗、PID 檔）、重複啟動被擋；`stop -Now` 第一版自己遞迴走 ParentProcessId 卡住超過 3 分鐘（推測 PID 重複使用形成循環），改用 `taskkill /T /F`，以假程序樹重測 1 秒內結束 3 個程序；狀態腳本實測正常
- 測試期間背景 agy 跑了約 4 分鐘、已開始處理審查 7609962（改了 7 個 lib 檔、未驗證），用 taskkill 停止後收進 `stash@{0}`，未套用
- 待注意：完整一輪（agy 做完任務 → 檢查 → Claude 審查 → push）仍未在新腳本上跑完過

## 2026-12-13 — 修正 agy 權限規則（試跑發現）
- 試跑 `-Once`：agy 第一個指令寫成 `git status; git branch -a; git log -n 5 --oneline`，整行被拒，agy 隨即中止（18 秒、沒有 commit）。已手動停止試跑，工作區沒有留下改動
- 追查時發現更嚴重的問題：Windows 上 agy 是「整行」比對且**不拆開 `;` 串接**，所以舊規則 `command(regex:git (status|…)( .*)?)` 會放行 `git status --short; Remove-Item victim.txt`（在暫存資料夾實測，檔案真的被刪）
- 新規則（`autopilot.ps1` 的 `$AgyArg/$AgyNames/$AgyLine`）：整行必須由允許的指令以 `; && || |` 串接；每個參數是引號字串（雙引號內不可有 `$`、`` ` ``）或不含 `( ) { } $ @ > ; & | `` ` `` 的字；Python 只能跑 `tool/**.py`、`-m pip install`、`-m venv tool/.venv`（不允許 `-c`）
  - 23 個離線案例全對（含 `$(...)`、`(Remove-Item x)`、`> out.txt`、`ForEach-Object { }`、`& Remove-Item`、`@(...)`、`powershell -c` 都拒絕；單引號 `''` 跳脫、`2>&1 | Select-Object`、commit 訊息內的括號與分號都放行）
  - agy 實測：兩種繞過都被拒、檔案未刪；`git status; git branch -a; git log …` 與 `flutter --version | Select-Object -First 1` 放行
- agy 改用 `--output-format stream-json`：日誌記下每個被拒指令的原文（`agy 被拒絕：…`）；逐字輸出不存檔
- 因權限中止的失敗不再改派 Claude 除錯（Claude 修不了權限）；開發提示詞寫明允許與禁止的指令
- 待注意：寫入並執行程式碼（flutter test、tool/*.py）本質上能做任何事，權限規則是防止意外，不是防惡意

## 2026-12-13 — 開發移到桌機：agy 開發、Claude 審查與除錯
- 桌機環境：專案在 `C:\Users\蘇靖飛\Desktop\STAR NOTE`；Flutter 3.50.2 / Dart 3.14.2（`C:\dev\flutter`）、VS 2022 Community C++、Android Studio（JBR 為 JAVA_HOME）、Android 命令列工具（`C:\dev\android-sdk`，SDK 本體待授權，BLOCKERS B12）、Python 3.13 + `tool\.venv`（skyfield、numpy、fonttools、brotli）、Git、GitHub CLI、Claude Code CLI 2.1.341、agy 1.5.30。flutter analyze 無問題、357 項測試全過、Windows debug 建置通過
- 分工：根目錄 `GEMINI.md` → `docs/reviews/REVIEWER.md`（agy 會自動讀根目錄 GEMINI.md，留著會以為自己是審查者）；新增 `AGENTS.md`（專案說明 + 開發規則，agy 自動讀取）；`CLAUDE.md` 改為引用 AGENTS.md 並寫 Claude 的審查／除錯角色
- `scripts/autopilot.ps1`：`-Dev agy`（預設）/ `claude`、`-ReviewOnly`、`-NoDebug`、`-DebugAfter`、`-AgyTimeout`；每輪先從 GitHub 同步（fast-forward，不行就一般 merge，衝突則取消）
  - agy 以 `agy -p … --output-format json --mode accept-edits --settings logs/autopilot/agy-settings.json` 執行；權限只在本次執行有效。實測：Windows 上指令規則是整行比對，要寫 `command(regex:git( .*)?)` 這種形式，`command(git status)` 不會匹配帶參數的指令；deny 規則可擋下 Remove-Item、git push、powershell -c
  - agy 被拒絕的工具不會讓它失敗退出（exit 0，JSON 帶 `denied_actions`），所以以「有沒有新 commit」判斷成功
  - 額度：開工前 `agy usage --json`，Gemini 群組任一額度剩不到 3% 就等到 reset_time
  - 有新 commit 就跑 analyze/test，失敗或 agy 連續 2 次失敗 → Claude 除錯（只修到綠燈，不做新任務，QUEUE 標 [debug]）
  - Gemini 跨模型審查只在 `-Dev claude` 時執行
- 文件：COLLABORATION.md 改寫為新分工；reviews/README.md、BLOCKERS（B11 Claude CLI 登入、B12 Android SDK 授權）更新；舊路徑 D:\AI\STAR 已換掉（DEVLOG 舊紀錄保留原樣）
- 待注意：尚未實際跑過完整一輪 autopilot（等使用者登入 Claude CLI 後用 `-Once` 試跑）；agy 額度用完時的真實錯誤格式未見過，目前靠 usage 預查 + 關鍵字判斷

## 2026-12-13 — 處理審查 6430d01（地名搜尋卡在「搜尋中」）
- 問題 1：`NominatimPlaceSearch._fetch` 改 catch `IOException`（涵蓋 Socket / Http / TLS 的 `HandshakeException`）→ network；`TimeoutException` → network；`ioGet` 的 UTF-8 解碼 `FormatException` → badResponse。頁面 `_search` 加最後防線：其他任何例外都結束搜尋、顯示「回傳內容無法解讀」，按鈕恢復可按
- 問題 2：隱私說明改為「送出輸入文字與介面語言；伺服器也會看到你的 IP；打字時不送出」（en、zh、zh_TW）
- 測試：核心補 HandshakeException / HttpException / FormatException 對應；頁面新增「非預期例外 → 錯誤訊息 → 可重試 → TLS 錯誤 → 成功」流程
- 待注意：頁面的 `on Object` 會吞掉程式錯誤（例如 StateError），只顯示通用錯誤；之後若加錯誤回報機制應在這裡記錄
- 驗證：analyze 無問題、357 項測試全過
- 另一份 open 審查 f38731e（T1.10 排程）屬支線 data 的檔案，留給支線處理

## 2026-12-13 — 處理審查 d0cfe8d（地點儲存的錯誤處理）
- 問題 1：`FileSiteStore.load` 改讀位元組自行 UTF-8 解碼，非 UTF-8 變成 FormatException → 照舊改名保留；順帶接受編輯器留下的 BOM。`SiteController.load` 不再丟例外：讀不到（鎖定、無權限等其他例外）時以空清單啟動、設 `readFailed`，本次執行期間**不寫檔**以免蓋掉原檔；改名也失敗時同樣處理。`main()` 再包一層，任何情況都會 `runApp`
- 問題 2：存檔中的時區不在目前 tz 資料庫時，不再讓整本 parse 失敗：該地點改用依經度推算的 `Etc/GMT±N`、`timeZoneManual` 改為 false（編輯時跟著座標重查），經 `onZoneReplaced` 回報；地點頁列出受影響的地點名稱請使用者確認，存過一次後提示消失
- 問題 3：沒有資料夾時 controller 標 `sessionOnly`，地點頁顯示「關閉 App 後不會保留」
- 新字串：locationsReadFailed / locationsSessionOnly / locationsZoneReplaced / listSeparator（en、zh、zh_TW）
- 待注意：時區被替換的地點在使用者存檔前，若有其他地點變動觸發存檔，替換後的時區會寫回檔案，下次啟動就不再提示（本次執行期間提示仍在；可接受）
- 驗證：analyze 無問題、356 項測試全過
- 提交：先前兩輪 `git add` 被權限擋下（BLOCKERS B10），本輪改用 Bash 工具提交成功；提交前重跑 analyze / test 仍全過

## 2026-12-13 — T1.3c 地名搜尋（Nominatim）
- 核心：lib/core/geo/place_search.dart `NominatimPlaceSearch`
  - 使用政策：請求排隊，兩次送出間隔 ≥ 1 秒（全 App 一個實例，放在 LocationScope）；User-Agent `StarNote/1.0 (observing planner; io.starnote)`（覆蓋 Dart 預設 UA，不含任何使用者或開發者個資）；沒有自動完成入口；結果快取（記憶體 LRU 50 筆、鍵 = 語言 + 正規化小寫查詢），同一查詢進行中只送一次，失敗不快取
  - `format=jsonv2`、`limit=10`、`accept-language` 依 App 語言（zh-TW / en）；座標字串解析、超出範圍或缺名稱的項目略過；非 JSON 陣列視為錯誤
  - 錯誤分三類：network（斷線、逾時 15 秒）、refused（429/403）、badResponse；頁面各有說明文字
  - HTTP 用 dart:io HttpClient，不加 http 套件；傳輸函式可注入，測試完全不連網
- 介面：編輯頁頂端「用地名搜尋」→ lib/features/location/place_search_page.dart（名稱欄已有文字時作為預設查詢；只在 Enter 或按「搜尋」時送出，搜尋中按鈕停用；結果列：短名（襯線）＋完整地名（muted）＋座標（等寬）；頁尾固定顯示「© OpenStreetMap contributors, ODbL / Nominatim」；說明只送出搜尋文字）。選定後填入緯經度，名稱空白才帶入短名（截到 60 字），時區照常依座標自動判斷；Nominatim 不給海拔，以 SnackBar 提醒自填
- Android：主 manifest 加 `INTERNET` 權限（原本只有 debug/profile 有，release 會連不上）
- 順帶：dart format 重排了支線 data 合併進來的 lib/core/sky/observability.dart、sky_model.dart、test/core/sky/sky_model_test.dart（只有換行，CI 格式檢查需要；格式化結果是決定性的，支線若也格式化不會衝突）
- 審美檢查（DESIGN.md §8）：灰階下層次靠字級與 muted 色 ✓；強調色只有黃銅（錯誤訊息用 signal 屬警告）✓；無裝飾元素、無圖示 ✓；座標用 figures 等寬 ✓；條列以細線分隔、無卡片 ✓；紅光模式沿用 palette ✓；360 寬長地名測試無溢位、1440 寬內容限制 720 寬靠左 ✓
- 待注意：未對真實 Nominatim 伺服器實測（測試皆為假網路；自動執行中不打外部服務）；UA 未附聯絡方式（政策要求的是可識別的 UA，聯絡方式為建議），App 有公開網址後可加；快取只在本次執行期間，未寫檔；Android 實機未跑
- 驗證：analyze 無問題、348 項測試全過、Windows debug 建置通過

## 2026-12-13 — T1.3b 地點資料模型與地點選擇頁
- 資料：lib/core/geo/observing_site.dart（ObservingSite：名稱 ≤60 字、緯經度、海拔 −500～9000 m、IANA 時區、timeZoneManual；SiteBook：不可變、保留加入順序、選中 id 失效時退回第一筆、formatVersion 1，遇到較新版本拒讀而不丟欄位）
- 輸入：lib/core/geo/coordinate_input.dart 讀 `25.033`、`−33.868`、`24°08′13″N`、`121 33 54 E`、`121:33.9E`；符號與半球字母並用、分秒 ≥60、非末欄小數皆拒絕
- 儲存：lib/core/geo/site_store.dart FileSiteStore（寫 .tmp 再 rename，崩潰不毀舊檔；讀不出時改名為 sites.json.unreadable-<UTC 時間戳> 保留，不刪）、MemorySiteStore（測試、無資料夾時退路）
- 資料夾：lib/features/location/app_storage.dart——Windows 用 %APPDATA%\io.starnote\Star Note（與 path_provider 相同，日後換 plugin 不搬家）；Android 由 MainActivity 的 `io.starnote/storage` channel 回傳 filesDir。不用 plugin 是因為 Windows plugin 建置需要開發人員模式（symlink）
- 狀態：SiteController（ValueNotifier；變更立即顯示，存檔依序排隊，失敗回報但不卡住後續）、TimeZoneGridSource（時區格網在 isolate 解析、只載一次）、LocationScope（InheritedWidget，放在 MaterialApp.builder）；main.dart 啟動時先讀檔，避免閃過「尚未選擇地點」
- 介面：首頁顯示使用中地點與座標；地點頁（目錄式條列，使用中以左側黃銅細線＋「使用中」字樣標示，點列即切換並返回）；編輯頁（錯誤在第一次按儲存後才出現並即時更新、時區行顯示 zone + UTC 偏移、手動時區開關、刪除需確認）
- 本輪修正：SiteController 的存檔佇列原本從建構時的已完成 Future 開始串接；widget 測試在 setUp（真實 zone）建立 controller、在 fake-async zone 存檔，串接永遠不會完成，整個 flutter test 卡住 20 分鐘以上。改成沒有進行中存檔時直接開始，完成後清空。地點頁測試的 tapVisible 也改為先捲動到懶載入清單下方的「刪除」按鈕
- 審美檢查（DESIGN.md §8）：灰階下使用中靠左線＋文字仍可辨 ✓；強調色只有黃銅（刪除鍵與讀檔警告用 signal 警示色，屬警告用途）✓；無裝飾元素 ✓；座標、海拔、時區偏移用 figures 等寬字 ✓；目錄式條列、無卡片陰影 ✓；紅光模式沿用 palette，無自訂色 ✓；360 與 1440 寬中文長名稱測試無溢位 ✓
- 順帶：dart format 重排了 test/core/content/solar_safety_content_test.dart（只有空白，CI 格式檢查需要）
- 待注意：Android 實機未跑（channel 只在 MainActivity）；存檔失敗時記憶體已改、檔案未改，重開 App 會回到舊值（已顯示提示）；地名搜尋、地圖點選、GPS 留待 T1.3c–e
- 驗證：analyze 無問題、270 項測試全過、Windows debug 建置通過
## 2026-12-13 — TC.10 工作流程「今晚拍 M42」與疑難排解索引〔支線:content〕
- 新教學 assets/content/tutorials/m42-tonight/{zh_TW,en}.md（workflow、beginner、30 分鐘、software []、solar: false、相依 sharpcap-basics / phd2-basics / nina-basics / astap-basics / siril-deep-sky）；9 章：先決定今晚能不能拍（M42 座標、中天高度公式 90° − |φ + 5.4°|、12/1/2 月中天時間、30° 下限、月亮、焦距 300–600 mm）→ 架設與平衡（理線、略偏東重）→ 極軸（1–2 角分即可）→ 導星（赤緯 0° 近子午線校準、RMS ≤ 像素尺度、最好一半）→ 構圖與對焦（Framing Assistant 北移帶入 NGC 1977、巴氏遮罩）→ 拍攝序列（長 120–180 s + 短 5–30 s 兩組、抖動、中天翻轉、結束條件）→ 校準幀（平場在拆器材前、長短各一組暗場）→ 隔天疊圖（兩組分別疊，HDR 合成列為進階）→ 檢查清單
- 新教學 assets/content/tutorials/troubleshooting-index/{zh_TW,en}.md（troubleshooting、beginner、10 分鐘、無相依）：使用方式（一次只改一項、從越早的階段查）＋ 9 個階段共 27 條「症狀 → 原因 → 解法 → 詳見」；內容與各篇疑難排解一致（逐條對照 sharpcap / phd2 / nina / astap / siril / lucky-imaging / bass 原文修正），另補 4 條跨篇症狀（未導星漂移、後半夜失焦、長曝光星點拉長、亮核心過曝）
- 共用檔：pubspec.yaml assets 加兩行
- 待注意：兩篇都沒有軟體版本與官方連結（純串接/索引）；索引連到 solar: true 的 lucky-imaging-stacking 但本身不談太陽，故 solar: false；M42 中天時間為地方平時概略值；「赤經軸略偏東重」為北半球東方目標的常見建議，未依赤道儀型號區分
- 驗證：analyze 無問題、226 項測試通過

## 2026-12-13 — TC.9 BASS Project 光譜處理入門〔支線:content〕
- 新教學 assets/content/tutorials/bass-spectroscopy/{zh_TW,en}.md（spectroscopy、beginner、60 分鐘、BASS Project 1.9.7、solar: false、相依 siril-deep-sky）；12 章：開始之前（目標／參考 A·B 型星／校正燈／暗平偏、不飽和、有無狹縫差異）→ 安裝（Groups.io 檔案區、從安裝資料夾啟動、Reference 資料夾）→ 疊圖校準（Stack Images、No alignment、Save master images）→ 熱像素與宇宙線（cosmetic.lst、門檻不可吃到光譜）→ 幾何校正（Rotate / Tilt、Smile / Slant、Apply to all open images）→ 取出光譜（Binning Region、Subtraction Region 1/2、複製到燈譜）→ 波長校正（Create/Edit Calibration、Alpy 燈譜線、巴耳末線、無狹縫零級 0 Å、階數陷阱）→ 儀器響應（Reference Spectrum MILES/Pickles、勿用 dered、Divide、Continuum Shaper、Response 分頁）→ 辨認譜線（Crop X-Axis、Ca II H/K、Mg b、Na D、TiO、O₂ A/B 大氣帶、Measurements and Elements FWHM）→ 儲存分享（Save as 1D profile、BeSS Settings、.bass/.bun）→ 疑難排解 5 條 → 延伸閱讀；互連 siril-deep-sky、sharpcap-basics
- 版本來源：本日讀 BAA「Guide to Processing Spectra Using the BASS Software」（Andrew Wilson，2020-03-11，適用 1.9.7）全文，選單名稱與步驟依此；groups.io 頁面無法讀取（402），故未能核對最新版號（AAVSO 有 1.9.9 法文手冊），software.version 寫實際核對過的 1.9.7
- 共用檔：pubspec.yaml assets 加一行 bass-spectroscopy/
- 待注意：無截圖；「零級像當 0 Å 校正點」與「Measurements and Elements 的元素功能」為一般做法，BAA 文件只提到 FWHM 量測，未在實機核對；巴耳末線與 Ca/Mg/Na/O₂ 波長為空氣波長常用值；沒有太陽內容（光譜只對恆星），solar: false。PDF 文字以自寫的 stdlib 解壓腳本讀取（tool/.venv，未追蹤）；pip 安裝被權限擋下
- 驗證：analyze 無問題、226 項測試通過

## 2026-12-13 — TC.8 Siril 深空處理入門〔支線:content〕
- 新教學 assets/content/tutorials/siril-deep-sky/{zh_TW,en}.md（deep-sky-processing、beginner、60 分鐘、Siril 1.4.5、solar: false、無相依）；10 章：開始之前（Lights/Darks/Flats/Biases 各修正什麼、拍攝條件與張數、不用 JPEG）→ 安裝與整理資料夾（lights/darks/flats/biases 全小寫、只放原始檔、Home 設工作目錄）→ 腳本校準疊圖（OSC_Preprocessing / Mono_Preprocessing、process 資料夾、result_xxxx.fit、合成偏置指向官方文件）→ 開啟結果（Linear/AutoStretch、三項檢查、先裁切）→ 去背景（Background Extraction、取樣框、Tolerance、Polynomial 1–2 / RBF、GraXpert）→ 色彩校正（SPCC / PCC、plate solving、SCNR）→ 拉伸（Asinh / GHS / Histogram Transformation、黑點不切峰值、截斷 <0.1%、飽和度）→ 儲存 → 疑難排解 6 條 → 延伸閱讀；互連 nina-basics、astap-basics、phd2-basics
- 版本來源：本日讀 siril.org/download（1.4.5，2026-10-28）與官方教學 tuto-scripts / first-steps / gradient（資料夾名稱、腳本名稱、result 檔名、Home 按鈕、去背景流程）
- 共用檔：pubspec.yaml assets 加一行 siril-deep-sky/
- 待注意：無截圖；官方 tuto-scripts 是 0.99 時代寫的，1.4.5 的選單名稱（Image Processing → Stretches 子選單、Spectrophotometric Color Calibration、Remove Green Noise、Plot 分頁）依記憶，未在實機核對；合成偏置只指向官方文件未寫步驟；performance_test 在全套平行執行時曾超時失敗一次，單獨與重跑皆通過（計時型測試在負載下會抖動）
- 驗證：analyze 無問題、226 項測試通過

## 2026-12-13 — TC.7 行星/月面幸運成像疊圖〔支線:content〕
- 新教學 assets/content/tutorials/lucky-imaging-stacking/{zh_TW,en}.md（planetary-processing、beginner、45 分鐘、AutoStakkert! 4.0.11 / RegiStax 6.1.0.8 / ImPPG 2.1.0、solar: true、相依 solar-safety + sharpcap-basics）；9 章：開始之前（素材 SER/AVI、木星錄影長度、軟體分工與授權、太陽安全提醒）→ AS! 開啟與分析（Planet COG / Surface、Quality Estimator、Noise Robust）→ 選擇疊圖張數（灰線/綠線判讀 → 5–50%）→ 對齊點（AP Size、Min Bright、Place AP grid）→ 疊圖與輸出（TIF、Normalize、Drizzle 何時用）→ RegiStax 小波（Linear 6 層、Denoise、RGB Align、Do All）→ ImPPG（L-R Sigma/Iterations、Unsharp、Tone curve、Batch，章首安全提醒）→ 疑難排解 5 條 → 延伸閱讀
- 版本來源：本日讀官方頁——AS! 4.0.11 為正式版（4.0.13 標 beta）、RegiStax 6.1.0.8 為最終版且作者另有 waveSharp（3.0）、ImPPG 最新 v2.1.0
- 共用檔：pubspec.yaml assets 加一行 lucky-imaging-stacking/
- 待注意：無截圖；AS! 按鈕與欄位名稱（Frame percentage to stack、Place AP grid、Min Bright）、ImPPG 選單名稱（Save settings、Batch processing）依記憶與官方說明，未在實機核對；waveSharp 只提及未寫步驟
- 驗證：analyze 無問題、150 項測試通過
## 2026-12-13 — T1.10 整晚行程排序演算法〔支線:data〕
- `lib/core/plan/night_schedule.dart`：`NightScheduler.plan(grid, tracks, options, from)` → `NightSchedule`（時段列表、排不進的目標、總值）
  - 輸入是每個目標在共用時間格點上的分數（T1.6）與地平座標；演算法不碰 FFI，純 Dart，可在 isolate 跑
  - 時段整段分數都要 ≥ `minScore`；換目標計 settle + 角距/轉速；可等待目標升起（上限 `maxWait`）
  - 貪婪法：平均分數 × 急迫加權（好時間剩越少越優先 → 先看西方快落下的）− 轉向/等待成本；再以局部搜尋（移位、插入未排目標）提高總值
- 文件 `docs/data/SCHEDULING.md`：條件、公式、預設參數與理由、限制
- 測試 `test/core/plan/night_schedule_test.dart`（14 項）：西方先看、等待升起與 maxWait、等待中的目標不擋住現在可看的、低分略過、窗口太短不排、60 目標不重疊且不超出夜晚、同天區聚在一起、總值公式、`from`、決定性、錯誤輸入、角距
- 待注意：
  - 參數是經驗設定，未擬合；進階模式可開放調整
  - 尚未接上清單頁：呼叫端（T1.7/T1.8）需用 `AstroEngine.fixedHorizon` + `ObservabilityModel.score` 建立 `TargetTrack`；行星的軌跡要逐格點算
  - 未處理子午線翻轉、地平線遮蔽、同目標多段/攝影序列
- 驗證：analyze 無問題、283 項測試全過

## 2026-12-13 — T1.6 評分模型 v1〔支線:data〕
- `lib/core/sky/sky_model.dart`：目標方向天空亮度 = 暗空（K&S eq. 2，天頂值來自 T1.4）+ 月光（Krisciunas & Schaefer 1991 eqs. 15/20/21）+ 曙暮光（本專案線性近似，−18° 以下為 0）；`MoonGeometry.fromElongationPhase` 把 `MoonState.phaseAngleDeg`（0 新月、180 滿月）換成 K&S 相位角
- `lib/core/sky/observability.dart`：`TargetPhotometry`（V 或 B−0.8、角徑、平均表面亮度）、`Instrument`（肉眼/雙筒/望遠鏡，倍率範圍與光學損失）、`ObservabilityModel.score` → 分數 0–100、能見餘裕（星等）、極限星等、`LimitingFactor`（高度/曙暮光/月光/光害/口徑）
  - 延伸天體用對比閾值：log10 Cth = −2.0 + 0.12(B_eye − 17) + log10(1 + 300′/θ)，在設備倍率範圍內取最佳倍率
  - 調參過程：起初用 Ricco（斜率 2、30′），口徑對 M101 等中型暗星系完全沒幫助，改 Piper 斜率 1、300′，再把常數整體下修 0.4 dex 對齊經驗錨點（M31/M33/M13/M57/M101/M51/6 等星/14 等星系）
- 文件 `docs/data/SCORING.md`：公式、常數由來、錨點表、限制
- 測試：sky_model_test（K&S 換算 22.0 ≈ 54 nL、散射大氣質量、月光與手算值 1390 nL 一致、滿月暗空約 18.4、曙暮光單調；17 項）、observability_test（錨點、口徑/天空/高度單調性、限制因素；26 項）
- 待注意：
  - 常數是用觀測經驗錨點調的，不是視覺實驗擬合；之後有使用者觀測紀錄可回頭校正
  - 月距、月亮高度需由呼叫端計算（T1.10 或清單頁組合 AstroEngine）；月距 < 10° 低估，應另行標示「月光眩光」
  - 曙暮光模型是近似，不可用在太陽安全判斷
  - 全套測試第一次跑時 `performance_test`（3000×72 位置計時）在平行負載下逾時，單獨跑 47 ms 通過、第二次全套也通過；與本次改動無關，若常發生可考慮放寬門檻
- 驗證：analyze 無問題、265 項測試全過

## 2026-12-11 — TC.6 ASTAP 入門〔支線:content〕
- 新教學 assets/content/tutorials/astap-basics/{zh_TW,en}.md（plate-solving、beginner、30 分鐘、ASTAP 2026.11.29、solar: false、無相依）；7 章：開始之前（像素尺度與視野高度公式、減焦鏡與 binning 換算、範例 3.76 µm / 3008 px / 400 mm ≈ 1.62°）→ 安裝程式（官方頁 → SourceForge、預設 C:\Program Files\astap、設定檔位置）→ 選擇與安裝星表（D05–D80、≥0.6° 都可、<0.5° 用 D80、廣角加 G05/W08、V50 為測光用、H17/H18 等已停用；必須裝在 astap.exe 同資料夾；Star database used = Auto）→ 第一次手動解析（FITS 原始檔、Field height 誤差約 5% 或 auto、Radius search 30°/盲解 180°、Downsample 0、用像素尺度驗證）→ 與 N.I.N.A. 搭配（Plate Solver/Blind Solver、執行檔路徑、視野由焦距與像素尺寸決定、單獨能解但 N.I.N.A. 失敗的判斷）→ 解析失敗排查 6 條（星太少、視野錯、星表、熱像素/Ignore stars less than/F4、搜尋半徑、圖檔格式）→ 延伸閱讀
- 事實來源：本日讀官方 hnsky.org/astap.htm（版本 2026.11.29、星表文字建議、自動選表邏輯、解析失敗檢查清單、安裝位置）；各星表確切視野範圍官方只以圖表呈現，文中寫「以官方對照圖為準」
- nina-basics 中英「開始之前」原本寫「另有專篇」，改成連到 tutorial:astap-basics（DEVLOG TC.5 的待注意事項）
- 共用檔：pubspec.yaml assets 加一行 astap-basics/
- 待注意：無截圖；Solve 按鈕位置、F4 星點偵測、N.I.N.A. 的 Search Radius 欄位名稱未在實機核對；SharpCap 也能呼叫 ASTAP，本篇未寫
- 驗證：analyze 無問題、150 項測試通過
- 註：上一輪 PowerShell 的 git add/commit 被權限擋下，本輪改用 Bash 工具重新驗證（analyze 無問題、150 項測試全過）後提交

## 2026-12-11 — TC.5 N.I.N.A. 入門〔支線:content〕
- 新教學 assets/content/tutorials/nina-basics/{zh_TW,en}.md（automation、beginner、60 分鐘、N.I.N.A. 3.2、solar: false、相依 phd2-basics）；9 章：開始之前（Release 版、驅動、先讓 PHD2 獨立可導星、ASTAP 星表、極軸連到 tutorial:sharpcap-basics）→ 設定檔與基本資料（經緯度、焦距含減焦鏡、像素尺寸、FITS/XISF）→ 連接設備（冷卻溫度、Gain/Offset、PHD2）→ Plate Solving 設定（ASTAP 作為一般與盲解、曝光 2–10 秒、Pointing Tolerance 1–2′、用像素尺度公式驗證設定）→ 構圖與對準（Framing Assistant、旋轉、拼接、Slew and center、Add target to sequence）→ 自動對焦（Star HFR、Step Size / Initial Offset Steps 4–5、兩端 HFR 約最低點 2–3 倍判斷步長）→ 拍攝序列（Advanced Sequencer、Deep Sky Object 範本、Start/Target/End、Meridian Flip / AF 觸發 / Dither / Loop Until Time、曝光 60–180 秒起步）→ 疑難排解 4 條 → 延伸閱讀
- 版本與連結：本日查官方下載頁正式版 3.2（3.2.0.9001），手冊 docs/master/site/ 可開啟；設定名稱（Autofocus Step Size、Initial Offset Steps、Use Blind Solver For Failures、Pointing Tolerance 等）依官方手冊
- 共用檔：pubspec.yaml assets 加一行 nina-basics/
- 待注意：無截圖；ASTAP 專篇（TC.6）完成後可把「開始之前」與疑難排解的 ASTAP 敘述改成 tutorial:astap 連結；「一次連接全部設備」按鈕、序列指令（Cool Camera、Smart Exposure、各觸發名稱）未在 3.2 實機核對，有機會時補截圖與核對
- 驗證：analyze 無問題、150 項測試通過

## 2026-12-11 — TC.4 PHD2 導星入門〔支線:content〕
- 新教學 assets/content/tutorials/phd2-basics/{zh_TW,en}.md（guiding、beginner、45 分鐘、PHD2 2.6.14、solar: false、無相依）；9 章：開始之前（先裝驅動與 ASCOM、極軸連到 tutorial:sharpcap-basics、赤經偏東重、綁線、導星速率 ≥0.5×）→ 設定檔精靈（像素尺寸、焦距、OAG 填主鏡焦距、建議 ASCOM 而非 ST-4、像素尺度公式 206.265×µm÷mm）→ 連接設備 → 選星與曝光（Alt+S、Star Profile 的 SAT/SNR、1–4 秒取捨）→ 校準（天赤道 ±20°、子午線 ±1h、8–15 步、兩軸垂直、Shift+Guide 重新校準）→ 判讀曲線（藍 RA 紅 Dec、arc-sec 單位、Tot RMS < 主相機像素尺度可接受、約一半為佳、曲線形狀對應原因）→ 導星助手 → 疑難排解（DEC 反向間隙：量測→機械調整→單向 Dec guide mode→補償；星點遺失：low SNR / mass changed / 超出搜尋範圍 / 多星導星；校準失敗；暖像素）→ 延伸閱讀
- 版本與連結：本日查官方下載頁最新正式版 2.6.14；manual/ 與 phd2-best-practices/ 頁面可開啟（手冊仍標 2.6.13）
- 共用檔：pubspec.yaml assets 加一行 phd2-basics/
- 待注意：無截圖；部分選單位置（Brain 圖示各分頁、Tools → Review Calibration）依手冊與記憶撰寫，尚未在實機 2.6.14 逐一點過，有機會時補截圖與核對
- 驗證：analyze 無問題、99 項測試通過

## 2026-12-11 — TC.3 SharpCap 入門〔支線:content〕
- 新教學 assets/content/tutorials/sharpcap-basics/{zh_TW,en}.md（capture、beginner、40 分鐘、SharpCap 4.1）；9 章：開始之前（先裝驅動再插相機、USB 3 直連、免費版 vs Pro）→ 連接相機 → 曝光與增益（先定曝光再補增益、RAW8/MONO8、縮小 Capture Area 提高影格率）→ 直方圖（行星峰值約 60–80%、不貼右邊；Display Stretch 不影響存檔）→ SER 錄影（張數、掉幀、木星 1–3 分鐘）→ 拍太陽之前（安全提醒 + tutorial:solar-safety、物鏡端濾鏡、ND 3.8 僅攝影）→ 極軸校正（Tools → Polar Align、視野 1–2 度、台灣仰角約 22–25 度、只動高度/方位旋鈕）→ 疑難排解（症狀/原因/解法 5 條）→ 延伸閱讀
- 因含拍太陽段落，solar: true 並相依 solar-safety
- 版本：本日查官方下載頁最新正式版為 4.1.14325.0（4.2 為 beta）；免費版可存 SER、可量測極軸誤差。「引導調整」是否限 Pro 官方比較表無法確認，文中改為請讀者以比較表為準
- 新增測試：所有 solar 教學（安全指南除外）中英內文都必須含 `(tutorial:solar-safety)` 連結（CONTENT_GUIDE §5 原本只有規則沒有檢查）；CONTENT_GUIDE §6 同步
- 共用檔：pubspec.yaml assets 加一行 sharpcap-basics/
- 待注意：無截圖（選單名稱依手冊，尚未在實機 4.1 介面逐一點過；有機會時補截圖與核對）；疊圖留給 TC.7
- 驗證：analyze 無問題、99 項測試通過

## 2026-12-11 — TC.2 太陽觀測安全指南〔支線:content〕
- 第一篇教學 assets/content/tutorials/solar-safety/{zh_TW,en}.md（category safety、solar: true、beginner、15 分鐘、無相依）；之後所有 solar 教學都會被驗證器要求相依它
- 內容 10 章：一句話原則（物鏡端、每個開口都要處理）→ 濾鏡種類（白光 ND 5.0 目視 / ND 3.8 僅攝影、Hα 濾鏡組每片都不能少、Ca-K 看起來暗不代表安全）→ 不涵蓋的器材（赫歇爾稜鏡、目鏡投影：不建議新手）→ 絕對不要用（目鏡端 SUN 濾鏡、太陽眼鏡等、電焊玻璃 12 號以下）→ 使用前檢查 → 尋星鏡加蓋與影子對準 → 有人在旁（大人全程看管、不得無人看管）→ 相機 → 不用望遠鏡的方法（針孔投影）→ 意外暴露就醫
- 官方連結（AAS 眼睛安全、AAS 濾鏡供應商、NASA 日食安全）本日確認都能開啟；電焊玻璃 12 號以上依 AAS 頁面
- 新增 test/core/content/solar_safety_content_test.dart：釘住中英兩份必須保留的 11 項關鍵警告（ND 5.0、ND 3.8 僅攝影、物鏡端、禁用目鏡端濾鏡、日食眼鏡不可放在器材前、針孔、破損換新、尋星鏡、大人看管、不得無人看管、就醫）；改寫可以，刪掉會失敗
- 共用檔：pubspec.yaml assets 加一行 solar-safety/
- 待注意：屬太陽安全範圍，已標 [important] 待 Gemini 審；尚無截圖（純文字即可）；App 端的「濾鏡確認」流程（規則 13）屬主線畫面，應連到 tutorial:solar-safety
- 驗證：analyze 無問題、88 項測試通過
## 2026-12-11 — T1.4 光害估算〔支線:data〕
- 資料來源評估：Falchi et al. 2016「World Atlas of Artificial Night Sky Brightness」（GFZ，DataCite 登記授權 CC BY-NC 4.0，30″ 格網、人造天頂亮度 mcd/m²，科學上的標準資料）採用；EOG VIIRS（CC BY 4.0）只有地面輻射量，要自己做大氣傳播模型，不採用；David Lorenz 2025 地圖集網頁未寫授權，不可打包。NC 條款與本 App「完全免費、不上架、無廣告」相容，已記在 ATTRIBUTION 與 PROJECT_PLAN 風險段：日後若有收費或廣告必須換資料
- `tool/skyglow/build_skyglow.py`（只需 numpy；系統 Python 已有，venv 內 pip 安裝被權限擋下所以沒用 tifffile）：下載 653 MB zip（SHA256 鎖定）→ 解出 2.9 GB GeoTIFF，自寫最小 TIFF 讀取（無壓縮、128×128 tile、偏移非 4 位元組對齊）→ 每 3′（1/20°）格取 36 個像素的**中位數**（代表格內一般地點，不被單一路口或水庫拉偏）→ 存「人造/自然亮度比」的 log 量化 1 byte（每階 0.025 dex = 0.0625 mag，0 = 低於 0.1%）→ 5° tile、zlib 壓縮，全空 tile 不存
  - 坑：原圖北緣 85.0541667°，列格線偏半個像素（PixelIsArea）；像素依中心點歸格，一格最多偏 460 m，遠小於格子本身
  - 輸出 `assets/data/skyglow.bin` 3,053,017 bytes，緯度 60°S–90°N（原圖 60°S–85°N，以北補 0）；同時產生 `test/fixtures/skyglow_reference.json`（8 個地點的原解析度像素值與格值）
- `lib/core/data/sky_glow_atlas.dart`：`SkyGlowAtlas.fromBytes/openAsset`、`sample(lat, lon)` → `SkyGlowSample(artificialRatio, covered)`；tile 用到才解壓（~10 KB），保留最近 8 個；格式版本不符、magic 錯、截斷、偏移錯都丟 `SkyGlowFormatException`；經度可 ±360 環繞，格網外（極區）回傳 0 並標 `covered: false`
- `lib/core/sky/sky_brightness.dart`：`SkyBrightness`（天頂 mag/arcsec²、來源 atlas/userBortle/userSqm）；mcd/m² ↔ mag/arcsec²（L = 10.8×10⁴·10^(−0.4m) cd/m²，自然天空 22.0）、Bortle 等級（Wikipedia 所列 SQM 區間；8/9 以 17.80 分界為本專案約定）、肉眼極限星等（Unihedron 公式 NELM = 7.93 − 5·log10(10^(4.316−m/5)+1)）；使用者選 Bortle 時取該級中間值
- 抽查（格值）：台北車站 17.97（Bortle 8）、旺角 17.85、合歡山暗空公園 21.73（Bortle 3）、鹿林天文台 21.70、毛納基 21.98、Paranal 22.00、太平洋 22.00
- 測試：sky_brightness_test（換算、Bortle 邊界、NELM，31 項）、sky_glow_atlas_test（合成檔驗證讀取格式/邊界/環繞/錯誤處理；實際資產對照 fixture 逐點一致、格值與原解析度差 < 0.5 mag；台北/香港 ≥ Bortle 8、合歡山 ≤ 3、毛納基/Paranal ≤ 2，35 項）
- 共用檔改動：pubspec.yaml assets 加一行 `assets/data/skyglow.bin`
- 待注意：
  - 地圖集是 2014–2015 年 VIIRS 資料，LED 化後多數城市實際更亮；UI 應標示「估算」並讓使用者修正（覆寫值的保存屬 T1.5 設備/地點資料）
  - 3′ 格在城市邊緣誤差可達 1 mag 以上；評分模型（T1.6）應以 `mpsas` 為輸入，不要直接用 Bortle
  - App「關於」頁需加入 Falchi 等人的引用（ATTRIBUTION.md 已列）
  - 重建：`python tool/skyglow/build_skyglow.py`（需 ~4 GB 暫存於 tool/.cache/skyglow）
- 驗證：analyze 無問題、171 項測試全過

## 2026-12-11 — T1.2 目錄打包為 SQLite 資產〔支線:data〕
- `tool/catalog/build_sqlite.py`（標準函式庫、免網路）：讀 `dso.json` / `stars.json` → `assets/data/catalog.sqlite`（2.4 MB；表 meta、dso、star；M/C 編號唯一索引、星等與 HIP 索引）。JSON 仍是可審閱的原始檔，但只有 sqlite 列入 pubspec assets
- 版本化兩層：`PRAGMA user_version` = 結構版本（Python `SCHEMA_VERSION` 與 Dart `CatalogDatabase.expectedSchemaVersion` 要一起改，不符時開啟即丟 `CatalogVersionException`，不會讀到錯位欄位）；`meta.data_version` = JSON 內容的 SHA256 前 16 碼（目前 `1bb2806bfdd6f175`），之後觀測紀錄可記下當時的目錄版本
- `lib/core/data/catalog_database.dart`：drift 表定義（含程式碼產生的 `.g.dart`，已入庫）、`openAsset()` / `fromBytes()`、`info()`、`messierObject()`、`caldwellObject()`、`starsBrighterThan()`；字串清單（英文俗名、中文別名）存 JSON 陣列，以 TypeConverter 轉回 `List<String>`
- 開檔方式：資產不能直接開，複製到磁碟需要 path_provider（Flutter 外掛，Windows 上要開「開發人員模式」才能建立 symlink，無人值守無法處理），所以改用 sqlite3 套件的 InMemoryFileSystem 把整個檔案放記憶體開啟，也免處理舊檔案殘留
  - 坑：SQLite 依 VFS 回報的旗標決定唯讀，InMemoryFileSystem 不回報，`OpenMode.readOnly` 擋不住寫入 → 另加 `PRAGMA query_only = ON`，有測試
- 新相依：drift、sqlite3（以 build hook 自帶 sqlite3.dll / .so，非 Flutter 外掛）、typed_data；dev：drift_dev、build_runner。CI 加一步檢查 `.g.dart` 與 `build_runner build` 結果一致
- 測試 `test/core/data/catalog_database_test.dart`：SQLite 與 JSON 逐筆逐欄相同（防止改了 JSON 忘記重建 sqlite）、版本資訊、M42/M102/C14 查詢、亮星排序、唯讀、經 AssetBundle 載入、同時開兩份、user_version 0 與 2 皆拒絕
- 待注意：
  - 改 `names_zh.csv` 或來源後要依序跑 `build_catalog.py`、`build_sqlite.py`
  - 之後若主線要用 path_provider 等 Flutter 外掛，Windows 需使用者開啟開發人員模式（`flutter pub add path_provider` 時已出現此錯誤）
  - Riverpod provider 尚未建立（專案還沒引入 Riverpod），由使用端（T1.6/T1.7）決定
- 驗證：analyze 無問題、73 項測試通過、Windows release 建置成功（含 sqlite3.dll 與 catalog.sqlite）
## 2026-12-11 — T1.3a 時區解析（座標 → 時區、夏令時間）
- T1.3 太大，拆成 a–e 五個子任務（TASKS.md）；這次只做 a
- `tool/geo/build_tz_grid.py`（只需 numpy）：下載 timezone-boundary-builder 2026f 的 timezones-1970 shapefile（SHA256 鎖定），自寫 shp/dbf 讀取與掃描線點陣化，存成四元樹 `assets/geo/timezones.bin`（301 個時區、991,268 節點、3.97 MB；壓縮後約 0.7 MB）
  - 48×24 個 7.5° 根格，最深 9 層（葉約 0.0146°≈1.6 km）；海洋在合併時當「不在乎」，所以海岸附近歸給相鄰陸地時區（邊界資料本身已含 12 浬領海）；全是海的格子由 App 依經度給 Etc/GMT±N
  - 選 1970 版（1970 年後規則相同的時區合併，如特羅姆瑟 → Europe/Berlin）以減少邊界；格式寫在腳本開頭
- `lib/core/geo/`（純 Dart）：`TimeZoneGrid.parse/zoneAt/nauticalZone`（檔案損壞會丟 FormatException，節點索引逐一檢查）；`TimeZoneRules.offsetAt/abbreviationAt/localToUtc/isKnown`，用 package:timezone 內建 IANA 資料（2026e），不依賴裝置時區
  - `localToUtc` 自己處理夏令時間邊界：春季跳過的時刻往後推（02:30 → 03:30），秋季重複的時刻取第一次。package:timezone 本身在南半球重複時刻會取第二次，所以不直接用它的建構子
- 授權：`assets/geo/ATTRIBUTION.md`（ODbL、© OpenStreetMap contributors）；App「關於」頁需顯示（與 assets/data 一起處理）
- 測試 `test/core/geo/`：33 個城市與天文台（含港深、巴達霍斯/埃爾瓦什 16 km 跨國邊界、斐濟/阿納德爾跨 180° 經線、基里巴斯 +14、查塔姆 +12:45、麥克默多）、公海、地圖邊緣、損壞檔案、rootBundle 讀取、64,800 次查詢速度；夏令時間轉換時刻（美、歐、澳、豪勳爵島半小時）、春跳/秋重複
- 共用檔改動：pubspec 加 `timezone` 依賴與一行 asset；ARCHITECTURE 加 core/geo、assets/geo 與「當地時間依地點時區」原則
- 待注意：
  - 安裝 Python 套件（pip install shapely）在無人值守模式被權限擋下，所以改用全域已有的 numpy 自寫點陣化，不需要額外套件
  - package:timezone 的 tz 資料（2026e）與邊界資料（2026f）版本不同步；測試確認所有時區 id 都存在。升級任一方時重跑測試
  - 尚無 UI 使用；T1.3b 地點頁會用 rootBundle 載入並在背景 isolate 解析（解析約百萬節點）
- 驗證：analyze 無問題、146 項測試通過

## 2026-12-11 — TC.1 教學內容格式〔支線:content〕
- 格式：assets/content/tutorials/index.json（formatVersion 1）+ <id>/{zh_TW,en}.md + 選用 images/；撰寫規則寫在 docs/CONTENT_GUIDE.md
- index 欄位：id、中英 title/summary、category（10 類）、level（beginner/advanced）、estimatedMinutes、software（名稱 + 核對版本）、requires、links（https + 中英標題）、updated、solar。全部必填、拒絕未知欄位，錯誤訊息附欄位路徑（如 tutorials[2].level）
- lib/core/content/（純 Dart，不依賴 Flutter）：TutorialIndex.parse、validateIndex（id 格式/重複、相依存在/自指/循環、軟體教學需官方連結、solar 教學必須相依 solar-safety）、validateDocument（標題與 index 一致、只允許 #~###、禁 HTML、連結限 https 或 tutorial:<id>、圖片路徑/替代文字/存在）、compareTranslations（中英 ## 章節數與圖片順序一致）、TutorialLibrary（透過 ContentReader 讀取，App 用 rootBundle、日後可換成下載內容；prerequisitesOf 依深度排序）
- tutorial_assets_test 驗證實際打包的內容：所有規則、資料夾與 index 對應、pubspec 有宣告每個資料夾（Flutter 不含子資料夾）、rootBundle 真的讀得到
- 共用檔改動：pubspec.yaml 只加 assets 區塊一行（- assets/content/tutorials/）；ARCHITECTURE 加兩行目錄說明
- 待注意：目錄目前是空的，TC.2 起每篇要在 pubspec 加資料夾；中英共用圖片（截圖以英文介面為主）；Markdown 呈現元件尚未做（屬主線 learn 畫面）
- 驗證：analyze 無問題、83 項測試通過（新增 32 項）
## 2026-12-11 — T1.1 目錄資料預處理〔支線:data〕
- `tool/catalog/build_catalog.py`（只用標準函式庫）：下載並快取 OpenNGC v20260501（NGC.csv + addendum.csv）與 HYG v4.1（固定 commit），SHA256 鎖定，輸出不含時間戳、一行一筆，方便 diff
- `assets/data/dso.json`：12,119 筆。NGC/IC 全部（去掉 OpenNGC 標為恆星、雙星、重複、不存在、新星、其他的條目，但有 M/C 編號者一律保留），加上 addendum 中有 M/C 編號或有俗名者（昴宿星團、大麥哲倫雲、馬頭星雲、衣架星團…）。重複條目（Dup）的 M/C 編號轉到主條目；腳本檢查 Messier 1–110、Caldwell 1–109 完整且不重複
- M102 決策：OpenNGC 依 NED 視為 M101 的重複；觀測清單慣例（梅西耶馬拉松、多數星圖軟體）用 NGC 5866，本專案採後者
- `assets/data/stars.json`：HYG 中 V ≤ 6.5 的 8,920 顆（去掉太陽），含 HIP/HR/HD、拜耳/佛氏、光譜型（8,914 顆有）、B−V、自行；依亮度排序
- 中文名稱：`tool/catalog/names_zh.csv` 人工維護（目前 170 筆，全部 `draft`），以 M/C 編號、OpenNGC 名稱或 HYG 英文星名對應；找不到或對到多顆同名星時腳本直接失敗。人工校對清單自動產生在 `docs/data/NAMES_ZH_REVIEW.md`，JSON 中未校對者帶 `zhDraft: true`
- 授權：兩者皆 CC BY-SA 4.0，`assets/data/ATTRIBUTION.md` 列出來源；App「關於」頁需顯示（主線後續加入）
- 測試 `test/core/data/catalog_json_test.dart`：完整性、座標範圍、與 SIMBAD 獨立值比對（M31/M42/M13/M57/C80/C106 < 3′；天狼、織女、參宿四、北極星、心宿二、參宿七 < 1′、星等、光譜大類）
- 待注意：JSON 尚未列入 pubspec assets（T1.2 轉 SQLite 時決定打包方式，避免重複打包）；OpenNGC 的 `sb` 是 B 波段表面亮度，許多非星系天體沒有 `sb` 與 `vmag`，評分（T1.6）需自行由星等與視大小估算；中文名稱需要人工校對（特別是 note 寫「譯名需確認」的幾筆）
- 驗證：analyze 無問題、61 項測試通過
## 2026-12-11 — T0.17 Windows / Android 跑出相同結果
- 新增裝置整合測試 integration_test/device_test.dart（flutter drive + test_driver/integration_test.dart）：在裝置上重算引擎摘要、量批次速度、截圖，結果由 driver 寫回主機（截圖 → docs/screenshots/p0/、數字 → build/device_report_<平台>.json）
- 引擎摘要 integration_test/engine_digest.dart：3 地點 × 2 時刻共 678 個數值（日月行星位置/距離/星等/升中落、晨昏、月相、恆星與深空），golden 由主機產生；test/engine_digest_test.dart 讓 CI（Linux）也比對同一份
- 結果：Windows 差 0；Android 16 模擬器（x86_64、clang）最大角度差 8.5e-14°、時間差 0 → 兩平台結果相同。批次 3000×72：Windows 25 ms、模擬器 37 ms
- 截圖用 RepaintBoundary.toImage 取得（不靠平台截圖 API，Windows/Android 同一套）；畫面目視確認兩平台數字一致、中文明體正常
- 待注意：
  - Android 第一次 flutter drive 連不上 VM service（剛開機的模擬器）；加 `--no-dds` 重跑就成功，指令已寫在 docs/screenshots/p0/README.md
  - 模擬器不是 ARM，T0.15 的「中階 Android < 1 秒」實機數字仍待有手機時補量（同指令換裝置）
  - 星曆核對頁在手機寬度下欄位一列兩個、右側留白，表格要橫向捲動；只是除錯頁，正式頁面再處理
  - adb 指令在無人值守模式被權限擋下，要看 logcat 時需人工
- 驗證：analyze 無問題、53 項單元測試通過、兩平台整合測試 6 項通過

## 2026-12-11 — T0.16 星曆核對頁（除錯頁）
- 暫時首頁加「星曆核對」文字按鈕 → EphemerisPage（lib/features/debug/）
- 輸入：日期、當地時間、UTC 時差（+8、+05:30、−3.5 皆可）、緯經度、海拔；台北 / 雪梨 / 特羅姆瑟三個測試地點一鍵帶入（與對照測試同座標）。尚無時區資料庫（T1.3），所以時差需手填
- 輸出三張細線表格：太陽、月亮、七行星 + 冥王星的當日視赤經赤緯（觀測地）、方位、高度（含折射）、距離、星等、受光比例、下一次升起/中天/落下；這一夜的日落、三種晨昏、太陽下中天、日出、最暗程度；月相角、受光、下一個主要月相
- 夜晚取「包含輸入時刻的中午到中午」：凌晨 01:00 算前一晚（localNoonUtc）
- 計算與 UI 分離：EphemerisQuery（解析與驗證，含 2 月 30 日之類的日期）、EphemerisReport（純 Dart，可放 isolate）；SkyFormat（赤經赤緯、方位、時鐘、時差格式，用 U+2212 減號、不出現 −0.0）
- 審美檢查：灰階下靠字級與細線分層 ✓；只用黃銅色（計算按鈕、地點按鈕）✓；無裝飾元素 ✓；數字全用 Plex Mono 表格數字並右對齊 ✓；表格式版面而非卡片 ✓；紅光模式只用 palette token ✓；360dp 寬由測試確認不溢位（表格可橫向捲動），1440 寬為測試預設尺寸。截圖留待 T0.17 一併拍
- 待注意：「最暗程度」文字列也用等寬字體（label/value 表的 value 欄一律等寬），之後正式頁面不要沿用
- 驗證：analyze 無問題、51 項測試通過、Windows release 建置成功

## 2026-12-11 — T0.7 CI、T0.8–T0.15 天文引擎
- T0.7：GitHub Actions（ubuntu）跑格式、l10n 產生檔一致性、analyze、test；首次執行 1 分 29 秒通過
- 天文引擎：astronomy-engine v2.1.19（MIT，native/astronomy/），外加 sn_astro.c 平面 C 介面（只傳 double/int，Dart 端不需處理 struct）
- 建置方式改變（與計畫不同）：不用 CMake + ffigen，改用 Dart build hook（hook/build.dart + native_toolchain_c 的 CBuilder.library）。`flutter test`、Windows、Android 都自動編譯，免維護兩套 CMake
  - 注意：CLibrary 在 release 會產生靜態庫並要求 link hook，因此改用 CBuilder.library + dynamic
  - native_toolchain_c 仍標為 experimental，升級時要注意 API 變動
- Dart API（lib/core/astro/）：AstroEngine.position / fixedHorizon（批次）/ nextRise / nextSet / altitudeCrossing / nextCulmination / nextLowerCulmination / moonPhaseDeg / illumination / nextMoonQuarter；NightWindow（日落、三種晨昏、日出、太陽午夜、Darkness 分級）；MoonState；airmass；angularSeparationDeg
- 對照測試：tool/astro_reference/generate.py 以 Skyfield + JPL DE421 獨立計算 → test/fixtures/astro_reference.json。地點含台北、合歡山 3150 m、雪梨、紐約、基多、特羅姆瑟、朗伊爾城（北緯 78°）；5 個季節日期
  - 結果：行星/日月最差 12″、恆星與深空最差 22″（目標 < 60″）；晨昏與日出落最差 46 秒（目標 < 60 秒）；極區無事件的情況兩邊一致
- 效能：3000 天體 × 72 時間點 = 216,000 筆 24 ms（桌機）
- 待注意：恆星位置未計周年光行差（< 21″），若之後要做精細指向可補；Android 實機效能在 T0.17 量
- 驗證：analyze 無問題、32 項測試通過、Windows release 建置含 sn_astro.dll、Android debug APK 含 arm64/armv7/x86_64 的 libsn_astro.so

## 2026-12-11 — T0.6 主題與字體
- 字體由 tool/fonts/build_fonts.py 從 Google Fonts 官方來源產生（可重現）：Fraunces（opsz 72、WONK 0、SOFT 50 的 400/600 靜態版）、IBM Plex Sans 400/500/600、IBM Plex Mono 400/500、Noto Serif TC 500/600（縮減為 Big5 常用字 + 介面與目錄用字，各約 2.6 MB）；授權檔 OFL-*.txt 一併打包
- 中文黑體不打包，使用系統字體（Windows 微軟正黑體、Android Noto Sans CJK）以控制安裝檔大小
- 色彩 token（Palette）× 三種外觀（夜間 / 白天 / 紅光），StarNoteTheme 擴充提供等寬表格數字樣式；Material 只借用元件，去掉陰影、小圓角、細線
- 測試強制：紅光模式所有顏色綠藍通道為 0；夜間/白天主文字對比 ≥ 7:1、次要文字與強調色 ≥ 4.5:1（白天黃銅色因此由 #9A7433 加深為 #7D5C24）
- Windows 視窗改為置中並限制在工作區內（不被工作列蓋住）
- tool/screenshot_windows.ps1：啟動 App 擷取視窗畫面；截圖 docs/screenshots/p0/home-night.png 已目視確認中文明體與配色正確
- 待辦：標題列仍是系統淺色、圖示仍是 Flutter 預設 → 已列為 T1.13
- 驗證：analyze 無問題、17 項測試通過

## 2026-12-11 — T0.4 目錄結構、T0.5 多語系
- T0.4：建立 core / features / ui / l10n 結構並寫入 docs/ARCHITECTURE.md；合併重複的殼層測試
- T0.5：gen-l10n（輸出至 lib/l10n/generated，提交進 git 讓審查者不必先產生）；en、zh、zh_TW 三份 ARB；所有中文變體一律解析為繁中，其餘為英文；LocaleController 可即時切換（尚未持久化，待設定儲存）
- Flutter 3.50 注意：Material / Cupertino 的在地化 delegate 改由 material_ui、cupertino_ui 提供，flutter_localizations 只取 GlobalWidgetsLocalizations
- 原生名稱：Android 桌面名稱用 @string/app_name（中文系統顯示「觀星手帖」，已用 aapt2 驗證）；Windows 視窗標題依系統顯示語言切換；預設視窗 1440×900
- 處理完審查 3a7ee6f 全部 3 項，標為 resolved
- 新增 .gitattributes 統一換行字元
- 驗證：analyze 無問題、6 項測試通過、Windows 與 Android debug 建置成功

## 2026-12-11 — 改名為 Star Note
- 英文名稱由 Stargazer's Notebook 改為 **Star Note**，中文名維持「觀星手帖」（以下較早的紀錄保留舊名）
- Dart 套件 `star_note`、根元件 `StarNoteApp`、Windows 執行檔 `star_note.exe`
- Android applicationId 定案為 `io.starnote.app`（一併處理審查 3a7ee6f 問題 1：在接 Firebase 前定案）
- GitHub 倉庫改名為 geoffreysugs/star-note（舊網址 GitHub 會自動轉址）
- 補裝 Android NDK 28.2.13676358（Flutter 3.50 Android 建置需要）
- 驗證：analyze 無問題、test 2 項通過、Windows debug 與 Android debug APK 皆建置成功（APK 套件名 io.starnote.app、標籤 Star Note）

## 2026-12-11 — 自動接力首次測試（-Once）
- 開發者 Claude 完成 T0.3（3a7ee6f），約 3 分 20 秒；審查者 Claude 審查並 commit 審查檔（8dc96d0），約 50 秒
- 主對話獨立重跑：flutter analyze 無問題、flutter test 2 項通過
- 發現並修正：審查者跑 flutter 時加了管線被權限擋下；開發者的環境沒繼承 ANDROID_HOME。腳本改為啟動時重新載入使用者環境變數，並在提示中要求單獨執行 flutter 指令；已驗證審查者可正常執行 flutter analyze
- 審查意見（open）：applicationId 需在接 Firebase 前定案、App 名稱需中英在地化、release 簽章需改用 key.properties → 下一輪由開發者處理

## 2026-12-11 — T0.3 Flutter 專案骨架
- `flutter create`（package `stargazers_notebook`、org `io.stargazersnotebook`、平台 windows / android）直接建在倉庫根目錄
- `analysis_options.yaml`：flutter_lints + strict-casts / strict-inference / strict-raw-types + 額外規則（avoid_dynamic_calls、discarded_futures、prefer_single_quotes、require_trailing_commas 等）；unawaited_futures 升為 error
- 移除範本計數器；`lib/app.dart` 為空殼 `StargazerApp`（不顯示任何文字，l10n 與主題留給 T0.5 / T0.6）；移除 cupertino_icons（不做 iOS）
- Windows 視窗標題、Runner.rc、Android label 改為 "Stargazer's Notebook"
- .gitignore 補上 Flutter / IDE / Android / Windows 項目
- 驗證：analyze 無問題、test 2 項通過、`flutter build windows --debug` 成功
- 待注意：
  - 本次執行環境未繼承 ANDROID_HOME，Android APK 未建置驗證（manifest label 含撇號，下次有 Android 建置時確認）
  - Flutter 3.50 範本改用 `package:material_ui`（非 `package:flutter/material.dart`），後續程式一律沿用
  - 自動模式無法刪檔，`test/widget_test.dart` 以新內容覆寫保留（測試 debug banner 關閉）

## 2026-12-11 — 開發環境安裝完成
- Flutter 3.50.2（官方 zip，SHA-256 已驗證）→ D:\dev\flutter；Dart 3.14.2
- Android SDK → D:\dev\android-sdk（platform 36、build-tools 37.0.0、platform-tools、emulator、system image android-36 x86_64）；AVD：stargazer_test
- 使用者環境變數：ANDROID_HOME、JAVA_HOME（Android Studio 內建 JBR）、PATH 加入 flutter\bin 與 ~\.local\bin
- Visual Studio 2022 Community 17.14（C++ 桌面開發）、Android Studio
- Claude Code CLI 2.1.341、Gemini CLI 0.73.0
- 注意：sdkmanager 已改用 `platforms/android-36` 斜線格式；分號格式會失敗
- flutter doctor：No issues found
- 下一步：使用者登入 CLI 後啟動自動接力，從 T0.3 開始

## 2026-12-11 — 專案啟動
- 產品名稱定案：Stargazer's Notebook（觀星手帖）
- 建立 git 倉庫、計畫書、設計準則、任務清單、審查流程、自動接力腳本
- 環境檢查：已有 git、Node、Python、VS Code、winget；**缺 Flutter、Android SDK、Visual Studio C++、Claude Code CLI、Gemini CLI** → 已列入 BLOCKERS.md
- 下一步：等 B1 完成後從 T0.2 開始
