#!/bin/bash
# Claude Code Status Line Script
# 顯示所有可用的 statusLine 資訊欄位（Windows 相容版）

input=$(cat)

# --- Basic Info ---
cwd=$(echo "$input" | jq -r '.cwd // .workspace.current_dir // "?"')
model=$(echo "$input" | jq -r '.model.display_name // .model.id // "?"')
model_id=$(echo "$input" | jq -r '.model.id // empty')
version=$(echo "$input" | jq -r '.version // empty')
session_name=$(echo "$input" | jq -r '.session_name // empty')
session_id=$(echo "$input" | jq -r '.session_id // empty')

# --- System Info ---
username=$(whoami 2>/dev/null || echo "")
# Windows: hostname -s 可能不支援，改用 hostname
hostname=$(hostname 2>/dev/null | tr -d '\r' || echo "")

# Shorten path: 在 Windows 上 HOME 為 /c/Users/xxx，cwd 為 D:\...
# 用 basename 取最後兩層目錄作為顯示（parent/current）
if [ -n "$cwd" ] && [ "$cwd" != "?" ]; then
    parent=$(dirname "$cwd" 2>/dev/null | xargs basename 2>/dev/null || echo "")
    current=$(basename "$cwd" 2>/dev/null || echo "$cwd")
    if [ -n "$parent" ] && [ "$parent" != "." ] && [ "$parent" != "/" ] && [ "$parent" != "$cwd" ]; then
        short_cwd="$parent/$current"
    else
        short_cwd="$current"
    fi
else
    short_cwd="$cwd"
fi

# --- Git Branch (from cwd, Windows 路徑相容) ---
git_branch=""
git_branch=$(git -C "$cwd" --no-optional-locks rev-parse --abbrev-ref HEAD 2>/dev/null | tr -d '\r' || echo "")

# --- Workspace ---
project_dir=$(echo "$input" | jq -r '.workspace.project_dir // empty')
added_dirs=$(echo "$input" | jq -r '.workspace.added_dirs | if length > 0 then join(",") else empty end // empty' 2>/dev/null || echo "")
git_worktree=$(echo "$input" | jq -r '.workspace.git_worktree // empty')

# --- Context Window ---
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
remaining=$(echo "$input" | jq -r '.context_window.remaining_percentage // empty')
total_input=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
total_output=$(echo "$input" | jq -r '.context_window.total_output_tokens // empty')
ctx_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')
cache_write=$(echo "$input" | jq -r '.context_window.current_usage.cache_creation_input_tokens // empty')
cache_read=$(echo "$input" | jq -r '.context_window.current_usage.cache_read_input_tokens // empty')

# --- Output Style ---
output_style=$(echo "$input" | jq -r '.output_style.name // empty')

# --- Effort Level ---
effort=$(echo "$input" | jq -r '.effort.level // empty')

# --- Thinking ---
thinking=$(echo "$input" | jq -r '.thinking.enabled // empty')

# --- Vim Mode ---
vim_mode=$(echo "$input" | jq -r '.vim.mode // empty')

# --- Rate Limits ---
five_hour=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_hour_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
seven_day=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
seven_day_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

# --- Agent ---
agent_name=$(echo "$input" | jq -r '.agent.name // empty')
agent_type=$(echo "$input" | jq -r '.agent.type // empty')

# --- Worktree ---
worktree_name=$(echo "$input" | jq -r '.worktree.name // empty')
worktree_branch=$(echo "$input" | jq -r '.worktree.branch // empty')
worktree_orig_branch=$(echo "$input" | jq -r '.worktree.original_branch // empty')

# ========== Build output segments ==========

parts=""

# 1. 使用者名稱@主機名稱
if [ -n "$username" ] && [ -n "$hostname" ]; then
    parts="${parts}$(printf '\033[32m%s\033[0m\033[90m@\033[0m\033[32m%s\033[0m' "$username" "$hostname")"
elif [ -n "$username" ]; then
    parts="${parts}$(printf '\033[32m%s\033[0m' "$username")"
fi

# 2. Current working directory
parts="${parts}$(printf '  \033[36m%s\033[0m' "$short_cwd")"

# 3. Git 分支
if [ -n "$git_branch" ]; then
    parts="${parts}$(printf '  \033[33m(%s)\033[0m' "$git_branch")"
fi

# 4. Git worktree (workspace)
if [ -n "$git_worktree" ]; then
    parts="${parts}$(printf '  \033[33m(worktree:%s)\033[0m' "$git_worktree")"
fi

# 5. Worktree session info
if [ -n "$worktree_name" ]; then
    if [ -n "$worktree_branch" ]; then
        parts="${parts}$(printf '  \033[33m[wt:%s@%s]\033[0m' "$worktree_name" "$worktree_branch")"
    else
        parts="${parts}$(printf '  \033[33m[wt:%s]\033[0m' "$worktree_name")"
    fi
    if [ -n "$worktree_orig_branch" ]; then
        parts="${parts}$(printf '  \033[90m(from:%s)\033[0m' "$worktree_orig_branch")"
    fi
fi

# 6. Added directories
if [ -n "$added_dirs" ]; then
    parts="${parts}$(printf '  \033[90m+dir:%s\033[0m' "$added_dirs")"
fi

# 7. Session name / ID
if [ -n "$session_name" ]; then
    parts="${parts}$(printf '  \033[97m[%s]\033[0m' "$session_name")"
elif [ -n "$session_id" ]; then
    short_id="${session_id:0:8}"
    parts="${parts}$(printf '  \033[90m[sid:%s]\033[0m' "$short_id")"
fi

# 換行 - 第二列開始
parts="${parts}\n"

# 8. Model + version
if [ -n "$version" ]; then
    parts="${parts}$(printf '  \033[35m%s\033[0m \033[90mv%s\033[0m' "$model" "$version")"
else
    parts="${parts}$(printf '  \033[35m%s\033[0m' "$model")"
fi

# 9. Effort level
if [ -n "$effort" ]; then
    case "$effort" in
        low)    eff_color="\033[90m" ;;
        medium) eff_color="\033[33m" ;;
        high)   eff_color="\033[91m" ;;
        xhigh|max) eff_color="\033[31m" ;;
        *)      eff_color="\033[90m" ;;
    esac
    parts="${parts}$(printf "  ${eff_color}effort:%s\033[0m" "$effort")"
fi

# 10. Thinking mode
if [ "$thinking" = "true" ]; then
    parts="${parts}$(printf '  \033[94mthinking\033[0m')"
fi

# 11. Output style (only if not default)
if [ -n "$output_style" ] && [ "$output_style" != "default" ] && [ "$output_style" != "Default" ]; then
    parts="${parts}$(printf '  \033[90mstyle:%s\033[0m' "$output_style")"
fi

# 12. Vim mode
if [ -n "$vim_mode" ]; then
    case "$vim_mode" in
        INSERT)      vim_color="\033[92m" ;;
        NORMAL)      vim_color="\033[94m" ;;
        VISUAL*)     vim_color="\033[95m" ;;
        *)           vim_color="\033[90m" ;;
    esac
    parts="${parts}$(printf "  ${vim_color}[VIM:%s]\033[0m" "$vim_mode")"
fi

# 13. Agent
if [ -n "$agent_name" ]; then
    if [ -n "$agent_type" ]; then
        parts="${parts}$(printf '  \033[96magent:%s(%s)\033[0m' "$agent_name" "$agent_type")"
    else
        parts="${parts}$(printf '  \033[96magent:%s\033[0m' "$agent_name")"
    fi
fi

# 14. Context window usage
if [ -n "$used" ]; then
    used_int=$(printf "%.0f" "$used")
    if [ "$used_int" -ge 80 ]; then
        ctx_color="\033[31m"
    elif [ "$used_int" -ge 50 ]; then
        ctx_color="\033[33m"
    else
        ctx_color="\033[32m"
    fi
    if [ -n "$total_input" ] && [ -n "$ctx_size" ]; then
        total_k=$(echo "$ctx_size" | awk '{printf "%.0fk", $1/1000}')
        used_k=$(echo "$total_input" | awk '{printf "%.0fk", $1/1000}')
        ctx_label=$(printf "  ${ctx_color}Ctx:%s%%%s/%s\033[0m" "$used_int" "$used_k" "$total_k")
        parts="${parts}${ctx_label}"
    else
        ctx_label=$(printf "  ${ctx_color}Ctx:%s%%\033[0m" "$used_int")
        parts="${parts}${ctx_label}"
    fi
    # Cache read/write info
    if [ -n "$cache_read" ] && [ "$cache_read" -gt 0 ] 2>/dev/null; then
        cache_r_k=$(echo "$cache_read" | awk '{printf "%.0fk", $1/1000}')
        parts="${parts}$(printf '  \033[90mcache-r:%s\033[0m' "$cache_r_k")"
    fi
    if [ -n "$cache_write" ] && [ "$cache_write" -gt 0 ] 2>/dev/null; then
        cache_w_k=$(echo "$cache_write" | awk '{printf "%.0fk", $1/1000}')
        parts="${parts}$(printf '  \033[90mcache-w:%s\033[0m' "$cache_w_k")"
    fi
else
    parts="${parts}  \033[90mCtx:--\033[0m"
fi

# 換行 - 第三列開始（用量資訊）
parts="${parts}\n"

# 15. 用量顯示區（圖示版）
# 用量圖示函數：根據百分比選擇區塊填充圖示
usage_bar() {
    local pct=$1
    local pct_int=$(printf "%.0f" "$pct")
    if [ "$pct_int" -ge 80 ]; then
        echo "\033[31m█████\033[0m"
    elif [ "$pct_int" -ge 60 ]; then
        echo "\033[31m████░\033[0m"
    elif [ "$pct_int" -ge 40 ]; then
        echo "\033[33m███░░\033[0m"
    elif [ "$pct_int" -ge 20 ]; then
        echo "\033[33m██░░░\033[0m"
    elif [ "$pct_int" -gt 0 ]; then
        echo "\033[32m█░░░░\033[0m"
    else
        echo "\033[90m░░░░░\033[0m"
    fi
}

# 用量顏色函數
usage_color() {
    local pct_int=$(printf "%.0f" "$1")
    if [ "$pct_int" -ge 80 ]; then
        echo "\033[31m"
    elif [ "$pct_int" -ge 50 ]; then
        echo "\033[33m"
    else
        echo "\033[32m"
    fi
}

# 15a. 目前 Context 用量
if [ -n "$used" ]; then
    used_int=$(printf "%.0f" "$used")
    ctx_bar=$(usage_bar "$used")
    ctx_col=$(usage_color "$used")
    ctx_num=$(printf "${ctx_col} %s%%\033[0m" "$used_int")
    parts="${parts}$(printf "  \033[90m◈ Ctx \033[0m")${ctx_bar}${ctx_num}"
else
    parts="${parts}$(printf '  \033[90m◈ Ctx ░░░░░ --\033[0m')"
fi

# 15b. 5小時用量
if [ -n "$five_hour" ]; then
    five_int=$(printf "%.0f" "$five_hour")
    five_bar=$(usage_bar "$five_hour")
    five_col=$(usage_color "$five_hour")
    five_num=$(printf "${five_col} %s%%\033[0m" "$five_int")
    parts="${parts}$(printf "    \033[90m⏱ 5h \033[0m")${five_bar}${five_num}"
fi

# 15c. 7天用量
if [ -n "$seven_day" ]; then
    seven_int=$(printf "%.0f" "$seven_day")
    seven_bar=$(usage_bar "$seven_day")
    seven_col=$(usage_color "$seven_day")
    seven_num=$(printf "${seven_col} %s%%\033[0m" "$seven_int")
    parts="${parts}$(printf "    \033[90m📅 7d \033[0m")${seven_bar}${seven_num}"
fi

printf "%b" "$parts"
