# tmux-session-json

tmux-session-json or tsj is a simple Bash script that automates tmux session creation based on an external JSON configuration. You can define session name, windows, pane splits, commands, and focus settings entirely in JSON—no more hard-coded tmux commands in your scripts.

## Features:

- [x] External JSON config: define your session structure in config.json
- [x] Window & pane management: automatic creation of windows and panes with custom splits and sizes
- [x] Named & custom layouts: supports tmux’s predefined layouts and raw layout strings
- [x] Command execution: send setup commands to each pane
- [x] Focus control: per-window focus_pane and global focus_win options
- [x] Index support: respects your tmux base-index and pane-base-index
- [x] Secure: uses jq here-strings and mapfile to avoid injection
- [ ] Help & usage: --help/-h flags and input validation
- [ ] Create default config in project (session) root

## Installation

```bash
git clone https://example.com/your-repo/tmux-session-json.git
cd tmux-session-json
chmod +x tsj.sh
```

Ensure dependencies are installed:

- tmux (surprisingly)
- jq - json command line processor

## Usage

```bash
./tsj.sh [OPTIONS] [CONFIG_FILE]
```

## Options:

```
    -h, --help
    Show help message and exit
```

## Arguments:

```
    CONFIG_FILE
    Path to JSON configuration file (default: config.json)
```

## Examples:

```bash
# 1. Run with default config.json
./tsj.sh

# 2. Specify a custom config file
./tsj.sh ./tmux/project-config.json

# 3. Display help
./tsj.sh --help
```

## JSON Configuration

Example config.json:

```json
{
  "session": {
    "name": "MySession",
    "focus_win": "main_window"
  },
  "windows": [
    {
      "name": "main_window",
      "focus_pane": "main",
      "panes": [
        {
          "id": "main",
          "commands": ["cd ~/project", "vim ."]
        },
        {
          "id": "terminal",
          "split": "horizontal",
          "size": "30%",
          "commands": ["htop"]
        }
      ]
    },
    {
      "name": "monitor",
      "layout": "tiled",
      "focus_pane": "sys",
      "panes": [
        { "id": "sys", "commands": ["htop"] },
        {
          "id": "net",
          "split": "vertical",
          "size": "50%",
          "commands": ["watch ss -tuln"]
        },
        {
          "id": "log",
          "split": "vertical",
          "size": "50%",
          "commands": ["tail -f /var/log/syslog"]
        }
      ]
    }
  ]
}
```

    session.name: tmux session name
    session.focus_win (optional): window to select at the end
    window.name: window name
    window.layout (optional): tmux layout name or raw layout string
    window.focus_pane (optional): pane to select after splitting
    pane.id: identifier for focus lookup
    pane.split: "horizontal"/"vertical" for custom splits
    pane.size: percentage for split (e.g., "30%")
    pane.commands: array of commands to send to that pane

Script Help

The script supports --help/-h flags for usage information:

```bash
$ ./tsj.sh --help
```

Usage: `tsj.sh [OPTIONS] [CONFIG_FILE]`

Options:
`-h, --help` Show this help message and exit

Arguments:
`CONFIG_FILE` JSON configuration (default: config.json)
