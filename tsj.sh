#!/usr/bin/env bash
set -euo pipefail

# --help|-h
usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS] [CONFIG_FILE]

Manage a tmux session based on a JSON configuration.

Arguments:
  CONFIG_FILE         Path to JSON config file (default: tsj.json)

Options:
  -h, --help          Show this help message and exit
EOF
}

CONF_FILE_NAME='tsj.json'

CONFIG_FILE='
{
  "session": {
    "name": "MySession",
    "focus_win": "main"
  },
  "windows": [
    {
      "name": "main",
      "focus_pane": "main",
      "panes": [
        {
          "id": "main",
          "commands": ["clear", "pwd"]
        },
        {
          "id": "terminal",
          "split": "horizontal",
          "size": "16%",
          "commands": ["clear", "pwd"]
        }
      ]
    },
    {
      "name": "w2",
      "focus_pane": "main",
      "panes": [
        {
          "id": "main",
          "commands": ["clear", "pwd"]
        },
        {
          "id": "w2p2",
          "split": "horizontal",
          "size": "16%",
          "commands": ["echo", "pwd"]
        }
      ]
    }
  ]
}'

parse_args() {
    CONFIG_FILE="$CONF_FILE_NAME"
    while [[ $# -gt 0 ]]; do
        case "$1" in
        -h | --help)
            usage
            exit 0
            ;;
        -*)
            echo "Unknown option: $1" >&2
            usage
            exit 1
            ;;
        *)
            CONFIG_FILE="$1"
            shift
            ;;
        esac
    done
}

find_config_file() {
    local config_file="$1"

    # If explicitly specified, use that
    [[ -n "$config_file" && "$config_file" != "$CONF_FILE_NAME" ]] && {
        [[ -f "$config_file" ]] && {
            echo "$config_file"
            return 0
        }
        echo "Specified config file not found: $config_file" >&2
        return 1
    }

    # Current directory (for project-specific usage)
    [[ -f "./$CONF_FILE_NAME" ]] && {
        echo "./$CONF_FILE_NAME"
        return 0
    }

    # XDG user config directory
    local xdg_config="${XDG_CONFIG_HOME:-$HOME/.config}/tsj/$CONF_FILE_NAME"
    [[ -f "$xdg_config" ]] && {
        echo "$xdg_config"
        return 0
    }

    # XDG system config directory
    local sys_config="/etc/xdg/tsj/$CONF_FILE_NAME"
    [[ -f "$sys_config" ]] && {
        echo "$sys_config"
        return 0
    }

    return 1
}

create_default_config() {
    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/tsj"
    local config_file="$config_dir/$CONF_FILE_NAME"

    [[ -f "$config_file" ]] && return 0

    mkdir -p "$config_dir" || {
        echo "Failed to create config directory: $config_dir" >&2
        return 1
    }

    cat >"$config_file" <<'EOF'
{
  "session": {
    "name": "MySession",
    "focus_win": "main"
  },
  "windows": [
    {
      "name": "main",
      "focus_pane": "main",
      "panes": [
        {
          "id": "main",
          "commands": ["clear", "pwd"]
        },
        {
          "id": "terminal",
          "split": "horizontal",
          "size": "16%",
          "commands": ["clear", "pwd"]
        }
      ]
    },
    {
      "name": "w2",
      "focus_pane": "main",
      "panes": [
        {
          "id": "main",
          "commands": ["clear", "pwd"]
        },
        {
          "id": "w2p2",
          "split": "horizontal",
          "size": "16%",
          "commands": ["echo", "pwd"]
        }
      ]
    }
  ]
}
EOF

    echo "Created default config: $config_file" >&2
}

# JSON extractors
SESSION_NAME() { jq -r '.session.name // "default"' "$CONFIG_FILE"; }
FIRST_WINDOW() { jq -r '.windows[0].name' "$CONFIG_FILE"; }
FOCUS_WIN() { jq -r '.session.focus_win // empty' "$CONFIG_FILE"; }

BASE_INDEX=0
PANE_BASE_INDEX=0

create_or_attach() {
    local s=$1 first_win=$2
    if tmux has-session -t "$s" 2>/dev/null; then
        tmux attach-session -t "$s"
        exit 0
    fi
    tmux new-session -d -s "$s" -n "$first_win"
}

fetch_base_indices() {
    BASE_INDEX=$(tmux show-option -gv base-index)
    PANE_BASE_INDEX=$(tmux show-option -gv pane-base-index)
}

process_windows() {
    local session=$1
    mapfile -t WINS < <(jq -c '.windows[]' "$CONFIG_FILE")
    for i in "${!WINS[@]}"; do
        local win_idx=$((BASE_INDEX + i))
        local win_json=${WINS[i]}
        local layout
        layout=$(jq -r '.layout // empty' <<<"$win_json")

        if ((i > 0)); then
            tmux new-window -t "$session:$win_idx" -n "$(jq -r '.name' <<<"$win_json")"
        else
            tmux rename-window -t "$session:$win_idx" "$(jq -r '.name' <<<"$win_json")"
        fi
        process_panes "$session" "$win_idx" "$win_json" "$layout"
    done

    # focus window logic...
}

process_panes() {
    local session=$1 win_idx=$2 win_json=$3 layout=$4

    mapfile -t PANES < <(jq -c '.panes[]' <<<"$win_json")

    local is_custom=false
    case $layout in
    "" | main-horizontal | main-vertical | tiled | even-horizontal | even-vertical) ;;
    *) is_custom=true ;;
    esac

    # 1) Create/split panes
    for j in "${!PANES[@]}"; do
        if ((j > 0)); then
            if [[ $is_custom == true ]]; then
                tmux split-window -t "$session:$win_idx"
            else
                split=$(jq -r '.split // empty' <<<"${PANES[j]}")
                size=$(jq -r '.size // "50%"' <<<"${PANES[j]}")
                case $split in
                horizontal | h) tmux split-window -t "$session:$win_idx" -v -p "${size%\%}" ;;
                vertical | v) tmux split-window -t "$session:$win_idx" -h -p "${size%\%}" ;;
                esac
            fi
        fi
    done

    # 2) Apply layout (named or custom)
    if [[ -n $layout ]]; then
        tmux select-layout -t "$session:$win_idx" "$layout"
    fi

    # 3) Send commands to every pane
    for j in "${!PANES[@]}"; do
        target="$session:$win_idx.$((PANE_BASE_INDEX + j))"
        mapfile -t CMDS < <(jq -r '.commands[]?' <<<"${PANES[j]}")
        for cmd in "${CMDS[@]}"; do
            tmux send-keys -t "$target" "$cmd" C-m
        done
    done

    # 4) Finally, focus the requested pane (or first by default)
    focus=$(jq -r '.focus_pane // empty' <<<"$win_json")
    if [[ -n $focus ]]; then
        for j in "${!PANES[@]}"; do
            if [[ $(jq -r '.id' <<<"${PANES[j]}") == "$focus" ]]; then
                tmux select-pane -t "$session:$win_idx.$((PANE_BASE_INDEX + j))"
                break
            fi
        done
    else
        # default first pane
        tmux select-pane -t "$session:$win_idx.$PANE_BASE_INDEX"
    fi
}

main() {

    parse_args "$@"

    [[ -f $CONFIG_FILE ]] || {
        echo "Missing $CONFIG_FILE"
        exit 1
    }
    jq empty "$CONFIG_FILE" 2>/dev/null || {
        echo "Invalid JSON"
        exit 1
    }

    local s first
    s=$(SESSION_NAME)
    first=$(FIRST_WINDOW)

    create_or_attach "$s" "$first"
    fetch_base_indices
    process_windows "$s"
    tmux attach-session -t "$s"
}

main "$@"
