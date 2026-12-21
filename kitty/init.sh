#!/usr/bin/env bash
set -euo pipefail

kitty_dir="$(CDPATH='' cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
config_dir="${KITTY_CONFIG_DIRECTORY:-$HOME/.config/kitty}"
backup_dir=""

mkdir -p "$config_dir"
for file in kitty.conf current-theme.conf diff.conf open-actions.conf splits.conf custom-hints.py zoom_toggle.py; do
  src="$kitty_dir/$file"
  dst="$config_dir/$file"
  if [[ ! -f "$src" ]]; then
    echo "缺少配置文件 $src" >&2
    exit 1
  fi
  if [[ "$dst" -ef "$src" ]]; then
    continue
  fi
  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ -z "$backup_dir" ]]; then
      backup_dir="$(mktemp -d "$config_dir.backup.XXXXXX")"
      echo "原有同名文件备份到 $backup_dir"
    fi
    mv "$dst" "$backup_dir/"
  fi
  ln -s "$src" "$dst"
done

# 本地覆盖和会话文件由 Kitty 使用，重复安装时保留原内容。
for file in default.kitty-session "${USER:-$(id -un)}.local.conf"; do
  if [[ ! -e "$config_dir/$file" && ! -L "$config_dir/$file" ]]; then
    touch "$config_dir/$file"
  fi
done

echo "Kitty 配置已链接到 $config_dir"
