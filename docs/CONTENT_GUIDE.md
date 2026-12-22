# 教學內容撰寫指南（Content Guide）

教學中心（計畫 §4.10）的文章以 Markdown 撰寫、隨 App 打包，之後也可以線上更新。這份指南規定檔案格式；`flutter test` 會依照這裡的規則逐條檢查（`test/core/content/`），不符合就無法合併。

## 1. 檔案位置

```
assets/content/tutorials/
  index.json              目錄：每篇教學一筆
  <id>/
    zh_TW.md              繁體中文
    en.md                 英文
    images/               截圖（可省略）
      <名稱>.png
```

- `<id>` 用小寫英數與連字號，例如 `sharpcap-basics`、`solar-safety`。資料夾名稱 = id，發布後不要改（日誌與連結會引用它）。
- **新增一篇教學要在 `pubspec.yaml` 的 `flutter: assets:` 加上 `- assets/content/tutorials/<id>/`**；有截圖時再加 `- assets/content/tutorials/<id>/images/`。Flutter 不會自動包含子資料夾，漏加測試會失敗。
- 中英兩份都必須存在，結構要一致（見 §4）。

## 2. index.json

```json
{
  "formatVersion": 1,
  "tutorials": [
    {
      "id": "sharpcap-basics",
      "title":   { "zh_TW": "SharpCap 入門", "en": "Getting started with SharpCap" },
      "summary": { "zh_TW": "連上相機、調曝光與增益，錄下第一段行星影片。",
                   "en": "Connect a camera, set exposure and gain, and record your first planetary video." },
      "category": "capture",
      "level": "beginner",
      "estimatedMinutes": 30,
      "software": [ { "name": "SharpCap", "version": "4.1" } ],
      "requires": [],
      "links": [
        { "url": "https://www.sharpcap.co.uk/",
          "title": { "zh_TW": "SharpCap 官方網站", "en": "SharpCap official site" } }
      ],
      "updated": "2026-12-11",
      "solar": false
    }
  ]
}
```

所有欄位都必填，不認得的欄位會被拒絕（避免拼錯欄位名卻沒人發現）。

| 欄位 | 說明 |
|---|---|
| `id` | 同資料夾名稱，小寫 kebab-case，不可重複 |
| `title` / `summary` | 中英各一，不得空白。`summary` 一兩句，出現在目錄列表 |
| `category` | `safety`、`capture`（擷取）、`guiding`（導星）、`automation`（排程自動化）、`plate-solving`、`planetary-processing`（行星/月面/太陽後製）、`deep-sky-processing`、`spectroscopy`、`workflow`（工作流程串接）、`troubleshooting` |
| `level` | `beginner`（先教「能動就好」）或 `advanced`（調校） |
| `estimatedMinutes` | 正整數，閱讀加操作的大約時間 |
| `software` | 涵蓋的軟體與**實際核對過的版本**；與軟體無關的教學（如安全指南）用 `[]`。同一軟體只列一次 |
| `requires` | 建議先讀的教學 id；必須存在、不可指向自己、不可形成循環 |
| `links` | 官方網站、手冊、下載頁。必須是 `https://` 完整網址；有 `software` 時至少一個 |
| `updated` | 最後核對內容的日期 `YYYY-MM-DD` |
| `solar` | 內容涉及把任何器材對準太陽時為 `true`。**`solar: true` 的教學一定要把 `solar-safety` 列在 `requires`**（CLAUDE.md 規則 13）；`solar-safety` 本身分類為 `safety` |

`formatVersion` 目前為 1。欄位結構改變時要同時更新 `tutorialFormatVersion`（`lib/core/content/tutorial.dart`）與本文件。

## 3. Markdown 寫法

App 只顯示下列子集合，其他語法會被測試擋下：

- 第一行必須是 `# 標題`，且與 `index.json` 中該語言的 `title` 一字不差。全文只有這一個 `#`。
- 章節用 `##`，小節用 `###`；不要用 `####` 以下。
- 段落、`-` 或 `1.` 清單、`**粗體**`、`*斜體*`、`> 引言`、` ``` ` 程式碼區塊（必須成對關閉）。
- 外部連結：`[文字](https://…)`，只接受 https，連結文字不得空白。
- 教學互連：`[先完成 PHD2 校準](tutorial:phd2-basics)`，id 必須存在。工作流程教學（如「今晚拍 M42」）用這種連結串接各篇。
- 圖片：`![替代文字](images/polar-align-step2.png)`
  - 路徑固定在該教學的 `images/` 下，檔名小寫英數、`-`、`_`，副檔名 `png`、`jpg`、`webp`
  - 替代文字必填，寫出圖片要讓讀者看到什麼（不是「截圖」兩個字）
  - **中英文共用同一組圖片**，兩份文件引用的圖片與順序必須相同。截圖盡量用軟體預設英文介面，重點用文字說明而非圖上標字
- 還沒拍的截圖用單獨一行 `<!-- screenshot: 畫面要呈現什麼 -->` 標記，App 會顯示佔位框；中英兩份的標記數量必須相同。
- 除了上面的截圖標記外，不得使用 HTML 標籤（`<br>`、`<img>` 等）。

### 名詞解釋與小辭典

- 內文寫 `[視寧度](term:seeing)`，id 必須存在於小辭典，點了原地跳出解釋。只用在段落、清單、引言（標題與工作流程的清單項目不會轉成連結）。
- `assets/content/glossary.json`：`{"formatVersion": 1, "terms": [...]}`，每筆 `id`（小寫 kebab-case、不可重複）、`term` 與 `definition`（`zh_TW`、`en` 都必填，純文字）、`related`（其他詞條 id，不可指向自己，可為空陣列）。解析時即驗證。

## 4. 中英文一致

兩份文件的 `##` 章節數與圖片清單必須相同。修改其中一份時要同步另一份，並更新 `updated`。英文不必逐字直譯，但步驟、數值、警告必須相同。

## 5. 內容原則

- **截圖自製**：所有截圖自行拍攝；軟體名稱只作識別，不使用軟體或廠商的 Logo。
- **附官方連結**：下載、手冊以官方為準，不轉貼第三方安裝檔。
- **標明版本**：步驟依 `software.version` 核對；軟體改版造成介面變動時更新內容與版本號。
- **太陽安全**：任何提到觀測或拍攝太陽的段落，開頭要有安全提醒並連到 `tutorial:solar-safety`；只推薦物鏡端（望遠鏡前端）的合格太陽濾鏡，絕不建議目鏡端太陽濾鏡。
- **先結論後細節**：每章開頭一句話說明這一步要達成什麼，再列步驟；數值給範圍與判斷方法（例如「直方圖峰值在左側約三分之一」），不要只給一個魔術數字。
- **疑難排解**用「症狀 → 原因 → 解法」三段。
- 文字風格依 `docs/design/DESIGN.md`：平實、具體、不浮誇，避免「輕鬆掌握」「完美」之類的行銷語。

## 6. 檢查

```
flutter test test/core/content
```

會檢查：`index.json` 欄位與格式、id 與相依、太陽教學相依安全指南且內文連到 `tutorial:solar-safety`、兩種語言檔案齊全、標題一致、Markdown 子集合、連結格式、圖片存在、中英結構一致、資料夾與 `index.json` 對應、`pubspec.yaml` 已宣告資料夾，以及 App 實際能從資產包讀到每篇文件。
