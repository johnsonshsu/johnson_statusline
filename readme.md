# Claude Code Statusline 設定說明

一個功能豐富的 Claude Code statusline 腳本，可顯示當前目錄、Git 分支、模型資訊、Context 用量、Rate Limit 等資訊。

## 預覽

```
user@DESKTOP  Users/project  (main)  [my-session]
  Claude Sonnet 4.6  effort:medium  Ctx:23%  142k/1000k  cache-r:85k
  ◈ Ctx ██░░░  23%    ⏱ 5h ░░░░░  0%    📅 7d █░░░░  12%
```

---

## 前置需求：安裝 jq

腳本使用 `jq` 來解析 JSON 資料，請依作業系統安裝。

### Windows（使用 Winget）

```powershell
winget install jqlang.jq
```

或使用 Chocolatey：

```powershell
choco install jq
```

或手動安裝：
1. 前往 [https://github.com/jqlang/jq/releases](https://github.com/jqlang/jq/releases) 下載 `jq-windows-amd64.exe`
2. 將檔案重新命名為 `jq.exe`
3. 將 `jq.exe` 放到已在 PATH 中的目錄，例如 `C:\Windows\System32\` 或 `C:\tools\`

驗證安裝：

```powershell
jq --version
```

### macOS（使用 Homebrew）

```bash
brew install jq
```

### Linux（Ubuntu / Debian）

```bash
sudo apt update && sudo apt install -y jq
```

### Linux（CentOS / RHEL / Fedora）

```bash
sudo dnf install jq
# 或舊版系統
sudo yum install jq
```

---

## 安裝步驟

### 步驟 1：複製腳本檔案

將 `statusline-command.sh` 複製到 Claude 設定目錄：

**Windows（Git Bash / MSYS2 環境）：**

```bash
cp statusline-command.sh /c/Users/<你的使用者名稱>/.claude/statusline-command.sh
```

**macOS / Linux：**

```bash
cp statusline-command.sh ~/.claude/statusline-command.sh
```

> 若 `~/.claude/` 目錄不存在，請先建立：
> ```bash
> mkdir -p ~/.claude
> ```

### 步驟 2：設定執行權限（macOS / Linux）

```bash
chmod +x ~/.claude/statusline-command.sh
```

Windows 不需要此步驟。

### 步驟 3：修改 Claude Code 設定

開啟 `~/.claude/settings.json`（若不存在請建立），加入以下設定：

**Windows：**

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash /c/Users/<你的使用者名稱>/.claude/statusline-command.sh"
  }
}
```

> 注意：Windows 路徑需使用 Git Bash 格式，將 `C:\Users\xxx` 改寫為 `/c/Users/xxx`，並將 `<你的使用者名稱>` 替換為實際名稱。

**macOS / Linux：**

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash /Users/<你的使用者名稱>/.claude/statusline-command.sh"
  }
}
```

或使用縮寫路徑：

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash $HOME/.claude/statusline-command.sh"
  }
}
```

若 `settings.json` 已有其他設定，只需加入 `statusLine` 區塊，例如：

```json
{
  "theme": "dark",
  "language": "繁體中文台灣用語",
  "statusLine": {
    "type": "command",
    "command": "bash /c/Users/<你的使用者名稱>/.claude/statusline-command.sh"
  }
}
```

### 步驟 4：重新啟動 Claude Code

存檔後重新啟動 Claude Code，statusline 即會開始顯示。

---

## Statusline 顯示說明

| 欄位 | 說明 |
|------|------|
| `user@hostname` | 目前系統使用者與主機名稱 |
| 目錄路徑 | 目前工作目錄（顯示最後兩層） |
| `(branch)` | Git 分支名稱 |
| `[session]` | 對話 Session 名稱或 ID |
| 模型名稱 | 目前使用的 Claude 模型 |
| `effort:xxx` | 目前的 effort 等級（low / medium / high） |
| `Ctx:xx%` | Context window 使用百分比 |
| `cache-r / cache-w` | Prompt cache 讀取 / 寫入量 |
| `◈ Ctx █████` | Context 用量進度條 |
| `⏱ 5h █████` | 5 小時 Rate Limit 用量 |
| `📅 7d █████` | 7 天 Rate Limit 用量 |

### 顏色說明

- **綠色**：用量低（< 50%）
- **黃色**：用量中（50–79%）
- **紅色**：用量高（≥ 80%）

---

## 常見問題

### statusline 沒有顯示

1. 確認 `jq` 已正確安裝並可在終端執行
2. 確認腳本路徑正確，Windows 請使用 `/c/Users/xxx/` 格式
3. 確認 `settings.json` 格式正確（合法的 JSON）

### Windows 上顯示亂碼

確認終端機支援 ANSI 色彩輸出。在 Windows Terminal 或 VS Code 內建終端機通常正常，舊版 cmd.exe 可能不支援。

### 執行腳本時出現 `jq: command not found`

請重新執行 jq 安裝步驟，並確認安裝後重新開啟終端機以更新 PATH。
