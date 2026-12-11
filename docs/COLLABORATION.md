# 協作與 24 小時自動接力說明

## 角色分工

| 角色 | 誰 | 做什麼 |
|---|---|---|
| 開發者 | **Claude Code**（`scripts/autopilot.ps1` 自動呼叫） | 依 `docs/TASKS.md` 一次完成一個任務：寫程式、測試、commit |
| 自動審查 | **獨立的 Claude 審查者**（同一支腳本另開全新對話） | 只能讀程式、跑檢查、寫 `docs/reviews/`，不能改程式 |
| 跨模型審查 | **Gemini API**（腳本只在重要時自動呼叫） | 重要變更與每個階段完成時審查，抓 Claude 共同的盲點 |
| 深度審查 | **Antigravity**（你有空時開啟） | 審查架構、UI 實際畫面、整體品質 |
| 決策與帳號 | **你** | 處理 `docs/BLOCKERS.md`：安裝、帳號、授權、上架 |

三方不直接對話，**全部透過專案裡的檔案溝通**：

```
Claude 完成任務 → commit → 寫入 docs/reviews/QUEUE.md
      ↓
Claude 審查者 / Antigravity 審查 → 寫 docs/reviews/<日期>-<commit>.md（status: open）
      ↓
Claude 下次開工先修正 open 的審查 → 標 resolved
      ↓
卡住的事 → docs/BLOCKERS.md → 你處理後打勾 → Claude 自動繼續
```

## 一次性設定（照順序）

### 1. 開發工具與 CLI
已由 Claude 安裝完成（Flutter、Android Studio、Visual Studio C++、Claude Code CLI）。

### 2. 登入（只有你能做）
開一個**新的** PowerShell 視窗，執行 `claude`，依畫面登入你的 Claude 帳號，輸入 `/exit` 離開。

（Gemini CLI 已不支援個人 Google 帳號登入，改用 API 金鑰，見下方「設定 Gemini API 金鑰」。）

### 設定 Gemini API 金鑰（跨模型審查用）
1. 到 <https://aistudio.google.com/apikey> 用 Google 帳號登入，按「Create API key」建立金鑰並複製
2. 在 PowerShell 執行下面這行，把 `貼上金鑰` 換成你的金鑰（金鑰只存在你的 Windows 使用者設定，不會進專案）：
   ```powershell
   [Environment]::SetEnvironmentVariable('GEMINI_API_KEY', '貼上金鑰', 'User')
   ```
3. 關掉再開一個 PowerShell 即生效。腳本只在「重要變更」與「階段完成」時呼叫 Gemini，免費額度通常足夠
4. 不設定也可以，腳本會略過 Gemini，只用 Claude 審查者

### 3. 先試跑一個任務
```powershell
powershell -ExecutionPolicy Bypass -File D:\AI\STAR\scripts\autopilot.ps1 -Once
```
看 `logs/autopilot/autopilot.log` 確認正常。

## 開始 24 小時自動接力

**方式 A：手動開一個視窗跑（最簡單）**
```powershell
powershell -ExecutionPolicy Bypass -File D:\AI\STAR\scripts\autopilot.ps1
```
視窗開著就會一直做下去；關掉視窗就停。

**方式 B：註冊成工作排程（開機登入自動啟動、當掉自動重啟）**
```powershell
powershell -ExecutionPolicy Bypass -File D:\AI\STAR\scripts\install-autostart.ps1
```

### 它怎麼做到「不中斷、額度用完自動繼續」
- 每個任務開一個**新的** Claude 對話；進度、決策、待辦都寫在檔案裡（TASKS / DEVLOG / reviews），所以中斷再接續不會失憶。
- 遇到用量上限時，腳本會讀出「resets 3:45pm」這類重置時間並等到那時；讀不到就每 30 分鐘重試一次。
- 執行失敗會漸進等待（5、10、15… 分鐘，最多 1 小時）後重試。
- 執行期間會阻止電腦進入睡眠（腳本結束就恢復）。**電腦仍需開機、不能關機**；筆電請接電源。
- 沒有可做的任務時（全部完成或都卡在你這邊），每小時檢查一次。
- 每一輪結束自動上傳到 GitHub 私人倉庫 https://github.com/geoffreysugs/star-note （一般 push，不會強制覆蓋）。

### 停止
在專案資料夾建立 STOP 檔案，目前的任務做完就會停：
```powershell
New-Item D:\AI\STAR\scripts\STOP
```
若用了方式 B，還要移除排程：
```powershell
Unregister-ScheduledTask -TaskName 'StarNote-Autopilot' -Confirm:$false
```

## 用 Antigravity 審查

### 給它資料夾權限
1. 開啟 Antigravity → `File` → `Open Folder` → 選 `D:\AI\STAR`。**開啟的資料夾就是它的工作範圍**，不必另外設定 Windows 權限。
2. 若跳出「是否信任此資料夾」，選信任。
3. 在設定中（名稱依版本可能略有不同）建議：
   - 允許存取工作區以外的檔案：**關閉**（讓它只能動這個專案）
   - 終端機指令自動執行：選「每次詢問」或「由代理判斷」，**不要選全自動**
   - 審查政策：選「需要確認」
4. 專案根目錄的 `GEMINI.md` 已寫好它的角色與禁止事項（只能寫 `docs/reviews/`），Gemini 系列工具會自動讀取。

### 每次要它審查時貼上這段
> 請先閱讀專案根目錄的 GEMINI.md 和 docs/reviews/README.md，你的角色是審查者。
> 審查 docs/reviews/QUEUE.md 中尚未勾選的 commit（用 git show 查看變更），並執行 flutter analyze 與 flutter test。
> 依 README 的格式把意見寫成 docs/reviews/<今天日期>-<主題>.md，然後勾選 QUEUE 中對應的行，最後 git commit 這些審查檔。
> 只能修改 docs/reviews/ 底下的檔案，不要改程式碼，不要 push。

### 想做整體深度審查時貼上這段
> 請先閱讀 GEMINI.md、docs/PROJECT_PLAN.md、docs/design/DESIGN.md。
> 以資深工程師與產品設計師的角度，全面審查目前的架構、程式品質、天文計算正確性、介面設計是否有 AI 味。
> 把結果寫成 docs/reviews/<今天日期>-full-review.md（status: open），依嚴重度排序，每項附具體檔案位置與建議改法。只能修改 docs/reviews/ 底下的檔案。

### 注意
- 建議在自動接力**暫停時**做（先建立 `scripts\STOP`），避免兩邊同時 commit 衝突；審查完刪掉 STOP 檔再重新啟動自動接力。
- 自動審查不需要你做任何事，腳本會自己開審查者對話。

## 安全設計
- Claude 只能使用腳本中列出的工具（flutter、dart、git 的一般操作、python、讀寫檔案等）；**不能 `git push`、不能強制重設、不能刪整個資料夾**，其他未列出的指令一律被拒絕而不是卡住等人。
- 帳號、金鑰、授權同意、安裝軟體一律寫進 BLOCKERS.md 交給你，不會自己做。
- 所有執行紀錄存在 `logs/autopilot/`（不進 git）。

## 你平常要做的事
- 偶爾看 `docs/BLOCKERS.md` 有沒有新項目
- 看 `docs/DEVLOG.md` 了解進度
- 有空用 Antigravity 審查，或直接在 Claude 桌面 App 開啟這個資料夾跟我討論

## 多線開發（2026-12-11 起）
- 主線：`scripts/autopilot.ps1`（工作排程 StarNote-Autopilot），在 D:\AI\STAR 的 main 分支，做畫面與其餘任務，並負責審查、Gemini、合併支線、上傳。
- 支線：各自在 `.lanes/<名稱>` worktree、`lane/<名稱>` 分支，只做 TASKS.md 中標〔支線:<名稱>〕的任務（工作排程 StarNote-Autopilot-<名稱>）。
  - data：天體資料、資料庫、光害、評分模型、行程排序
  - content：教學中心內容
- 同步：支線每輪開始先合併 main；主線每輪開始合併所有 lane/* 分支，有衝突就取消，等支線下一輪合併 main 時解決。
- DEVLOG.md、QUEUE.md 用 union 合併（設定在 .git/info/attributes，只存在本機）。
- 停止某一條線：在該線的 scripts 資料夾建立 STOP（主線 scripts\STOP；支線 .lanes\<名稱>\scripts\STOP）。
- 日誌：主線 logs\autopilot\；支線 .lanes\<名稱>\logs\autopilot\。
