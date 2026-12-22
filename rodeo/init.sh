#!/usr/bin/env bash
# rodeo 初始化：把本目录的配置链接到 ~/.config/rodeo，并校验配置。
# 可重复执行（幂等）：已存在的正确链接会跳过，非链接的旧文件会先备份。
#
# 用法: ./init.sh
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${RODEO_CONFIG_DIR:-$HOME/.config/rodeo}"

info() { printf '\033[32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[warn]\033[0m %s\n' "$*" >&2; }
die() {
  printf '\033[31m[error]\033[0m %s\n' "$*" >&2
  exit 1
}

command -v rodeo >/dev/null 2>&1 || warn "未找到 rodeo，请先安装或编译 rodeo 至 PATH"

# link <本目录内的相对路径> <目标绝对路径>
link() {
  local src="$DOTFILES_DIR/$1" dst="$2" backup
  [ -e "$src" ] || die "缺少 $src"

  if [ -L "$dst" ]; then
    if [ "$(readlink "$dst")" = "$src" ]; then
      info "已链接：$dst"
      return
    fi
    rm -f "$dst"
  elif [ -e "$dst" ]; then
    backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
    warn "$dst 已存在，备份为 $backup"
    mv "$dst" "$backup"
  fi

  ln -sfn "$src" "$dst"
  info "链接：$dst -> $src"
}

info "配置目录：$CONFIG_DIR"
mkdir -p "$CONFIG_DIR"

link config.toml "$CONFIG_DIR/config.toml"

if command -v rodeo >/dev/null 2>&1; then
  rodeo config check
fi

if [ ! -x "$HOME/.local/bin/rodeo-nav.sh" ] || [ ! -x "$HOME/.local/bin/rodeo-resize.sh" ]; then
  info "提示：~/.local/bin/rodeo-{nav,resize}.sh 将由 NanoBoom/rodeo-splits.nvim 在 setup() 时自动安装"
fi

info "完成"
