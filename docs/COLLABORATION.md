# 協作與 24 小時自動接力說明

## 角色分工

| 角色 | 誰 | 做什麼 |
|---|---|---|
| 開發者 | **Claude Code**（`scripts/autopilot.ps1` 自動呼叫） | 依 `docs/TASKS.md` 一次完成一個任務：寫程式、測試、commit |
| 自動審查 | **Gemini CLI**（同一支腳本自動呼叫） | 審查新 commit，把意見寫進 `docs/reviews/` |
| 深度審查 | **Antigravity**（你有空時開啟） | 審查架構、UI 實際畫面、整體品質 |
| 決策與帳號 | **你** | 處理 `docs/BLOCKERS.md`：安裝、帳號、授權、上架 |

三方不直接對話，**全部透過專案裡的檔案溝通**：

```
Claude 完成任務 → commit → 寫入 docs/reviews/QUEUE.md
      ↓
Gemini / Antigravity 審查 → 寫 docs/reviews/<日期>-<commit>.md（status: open）
      ↓
Claude 下次開工先修正 open 的審查 → 標 resolved
      ↓
卡住的事 → docs/BLOCKERS.md → 你處理後打勾 → Claude 自動繼續
```

## 一次性設定（照順序）

### 1. 安裝開發工具
見 `docs/BLOCKERS.md` 的 B1（Flutter、Android Studio、Visual Studio C++）。

### 2. 安裝 Claude Code CLI 並登入
在 PowerShell 執行：
```powershell
irm https://claude.ai/install.ps1 | iex
```
關掉再開一個 PowerShell，執行 `claude`，依畫面登入你的 Claude 帳號，然後輸入 `/exit` 離開。

### 3.（建議）安裝 Gemini CLI 做自動審查
```powershell
npm install -g @google/gemini-cli
```
執行一次 `gemini`，用你的 Google 帳號登入後離開。不裝也可以，腳本會自動跳過審查。

### 4. 先試跑一個任務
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

### 停止
在專案資料夾建立 STOP 檔案，目前的任務做完就會停：
```powershell
New-Item D:\AI\STAR\scripts\STOP
```
若用了方式 B，還要移除排程：
```powershell
Unregister-ScheduledTask -TaskName 'StargazersNotebook-Autopilot' -Confirm:$false
```

## 用 Antigravity 審查

1. 在 Antigravity 開啟 `D:\AI\STAR` 資料夾
2. 對它的代理貼上：

> 你是這個專案的審查者。請閱讀 docs/reviews/README.md、CLAUDE.md、docs/design/DESIGN.md。審查 docs/reviews/QUEUE.md 中尚未勾選的 commit（用 git show 查看），也請實際執行 App 檢查畫面是否符合設計準則。把意見依 README 格式寫成 docs/reviews/<今天日期>-<主題>.md，並勾選 QUEUE。**只能修改 docs/reviews/ 底下的檔案，不要改程式碼，也不要 commit 以外的 git 操作。**

3. 建議在自動接力**暫停時**（或至少不要同時改同一個檔案）執行，避免兩邊同時寫入衝突。

## 安全設計
- Claude 只能使用腳本中列出的工具（flutter、dart、git 的一般操作、python、讀寫檔案等）；**不能 `git push`、不能強制重設、不能刪整個資料夾**，其他未列出的指令一律被拒絕而不是卡住等人。
- 帳號、金鑰、授權同意、安裝軟體一律寫進 BLOCKERS.md 交給你，不會自己做。
- 所有執行紀錄存在 `logs/autopilot/`（不進 git）。

## 你平常要做的事
- 偶爾看 `docs/BLOCKERS.md` 有沒有新項目
- 看 `docs/DEVLOG.md` 了解進度
- 有空用 Antigravity 審查，或直接在 Claude 桌面 App 開啟這個資料夾跟我討論
