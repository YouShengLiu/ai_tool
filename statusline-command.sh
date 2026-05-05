#!/bin/bash
# Read JSON input once
input=$(cat)

# Helper functions for common extractions
get_model_name() { echo "$input" | jq -r '.model.display_name'; }
get_current_dir() { echo "$input" | jq -r '.workspace.current_dir'; }
get_project_dir() { echo "$input" | jq -r '.workspace.project_dir'; }
get_version() { echo "$input" | jq -r '.version'; }
get_ctx_used_pct() { echo "$input" | jq -r '.context_window.used_percentage'; }
get_ctx_exceeds() { echo "$input" | jq -r '.exceeds_200k_tokens'; }
get_rl_5h_pct() { echo "$input" | jq -r '.rate_limits.five_hour.used_percentage'; }
get_rl_7d_pct() { echo "$input" | jq -r '.rate_limits.seven_day.used_percentage'; }

# Get user info
USER_NAME="$(git config user.name 2>/dev/null)[$(whoami)]"

# Show git info if in a git repo
GIT_INFO=""
if git rev-parse --git-dir > /dev/null 2>&1; then
    BRANCH=$(git branch --show-current 2>/dev/null)
    if [ -n "$BRANCH" ]; then
        if git diff-index --quiet HEAD -- 2>/dev/null; then
            GIT_STATUS=""
        else
            GIT_STATUS="*"
        fi
        GIT_INFO=" | 🌿 $BRANCH$GIT_STATUS"
    fi
fi

# Get project name (if different from current dir)
PROJECT_DIR=$(get_project_dir)
CURRENT_DIR=$(get_current_dir)
PROJECT_NAME=""
if [ "$PROJECT_DIR" != "null" ] && [ "$PROJECT_DIR" != "$CURRENT_DIR" ]; then
    PROJECT_NAME="[${PROJECT_DIR##*/}] "
fi

# Use the helpers
MODEL=$(get_model_name)
DIR=$(get_current_dir)
VERSION=$(get_version)
CTX_USED_PCT=$(get_ctx_used_pct)
CTX_EXCEEDS=$(get_ctx_exceeds)
RL_5H_PCT=$(get_rl_5h_pct)
RL_7D_PCT=$(get_rl_7d_pct)

# Format context window usage
CTX_DISPLAY=""
if [ "$CTX_USED_PCT" != "null" ] && [ "$CTX_USED_PCT" != "0" ]; then
    PCT=$(printf "%.0f" "$CTX_USED_PCT")
    if [ "$CTX_EXCEEDS" = "true" ]; then
        CTX_DISPLAY=" | ⚠️  >200k"
    elif [ "$PCT" -ge 80 ]; then
        CTX_DISPLAY=" | 🔴 ctx ${PCT}%"
    elif [ "$PCT" -ge 50 ]; then
        CTX_DISPLAY=" | 🟡 ctx ${PCT}%"
    else
        CTX_DISPLAY=" | 🧠 ctx ${PCT}%"
    fi
fi

# Format rate limits (only show when >= 50%)
RL_DISPLAY=""
if [ "$RL_5H_PCT" != "null" ] && [ "$RL_5H_PCT" != "0" ]; then
    PCT5=$(printf "%.0f" "$RL_5H_PCT")
    if [ "$PCT5" -ge 80 ]; then
        RL_DISPLAY="$RL_DISPLAY 🔴 5h:${PCT5}%"
    elif [ "$PCT5" -ge 50 ]; then
        RL_DISPLAY="$RL_DISPLAY 🟡 5h:${PCT5}%"
    fi
fi
if [ "$RL_7D_PCT" != "null" ] && [ "$RL_7D_PCT" != "0" ]; then
    PCT7=$(printf "%.0f" "$RL_7D_PCT")
    if [ "$PCT7" -ge 80 ]; then
        RL_DISPLAY="$RL_DISPLAY 🔴 7d:${PCT7}%"
    elif [ "$PCT7" -ge 50 ]; then
        RL_DISPLAY="$RL_DISPLAY 🟡 7d:${PCT7}%"
    fi
fi
if [ -n "$RL_DISPLAY" ]; then
    RL_DISPLAY=" |$RL_DISPLAY"
fi

# Build status line
echo "👤 $USER_NAME | [$MODEL v$VERSION] ${PROJECT_NAME}📁 ${DIR##*/}$GIT_INFO$CTX_DISPLAY$RL_DISPLAY"
