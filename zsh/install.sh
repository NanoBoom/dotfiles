#!/usr/bin/env bash
# Zsh & Zim 配置安装与管理脚本
# 默认仅链接核心配置（zshrc / zimrc / zshenv）并初始化 Zim，不启用 vfox、kitty 等可选工具。
#
# 用法:
#   ./zsh/install.sh                          # 默认安装（仅核心 Zsh + Zim，不安装可选工具配置）
#   ./zsh/install.sh -i                       # 交互式选择需要启用的可选工具（默认全不选 [y/N]）
#   ./zsh/install.sh --with vfox,kitty        # 启用指定可选工具配置（逗号分隔）
#   ./zsh/install.sh --with-vfox --with-kitty # 启用指定可选工具配置（独立参数）
#   ./zsh/install.sh --with-all               # 启用全部可选工具配置
#   ./zsh/install.sh --without vfox           # 禁用指定可选工具配置
#   ./zsh/install.sh --clean-addons           # 清空所有已启用的可选工具配置，恢复纯净默认状态
#   ./zsh/install.sh --install-packages       # 启用可选工具时，若未安装对应软件则通过 Homebrew 安装
#   ./zsh/install.sh --list                   # 查看所有可选工具及其当前状态

set -euo pipefail

ZSH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ADDONS_DIR="$ZSH_DIR/addons"
CONF_D_DIR="$ZSH_DIR/conf.d"
TARGET_DIR="${ZDOTDIR:-$HOME}"
ZIM_HOME="${ZIM_HOME:-$TARGET_DIR/.zim}"

AVAILABLE_ADDONS=(vfox kitty zoxide codex macism libpq dbx)

info() { printf '\033[32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[warn]\033[0m %s\n' "$*" >&2; }
die() {
  printf '\033[31m[error]\033[0m %s\n' "$*" >&2
  exit 1
}

addon_desc() {
  case "$1" in
    vfox)   echo "vfox 多语言版本管理器 (vfox activate zsh)" ;;
    kitty)  echo "Kitty 终端集成 (icat 别名与智能 kitten ssh)" ;;
    zoxide) echo "zoxide 智能目录跳转 (j 命令与静态缓存)" ;;
    codex)  echo "Codex CLI 快捷别名 (代理与时区预设)" ;;
    macism) echo "macOS 输入法自动切换 (precmd 强制切换英文 ABC)" ;;
    libpq)  echo "Homebrew libpq 客户端工具 PATH (/opt/homebrew/opt/libpq/bin)" ;;
    dbx)    echo "dbx 工具 PATH (~/.dbx/bin)" ;;
    *)      echo "未知模块" ;;
  esac
}

addon_check_installed() {
  case "$1" in
    vfox)   command -v vfox >/dev/null 2>&1 ;;
    kitty)  command -v kitten >/dev/null 2>&1 || [ -d "/Applications/kitty.app" ] ;;
    zoxide) command -v zoxide >/dev/null 2>&1 ;;
    codex)  command -v codex >/dev/null 2>&1 ;;
    macism) command -v macism >/dev/null 2>&1 ;;
    libpq)  [ -d "/opt/homebrew/opt/libpq/bin" ] || command -v psql >/dev/null 2>&1 ;;
    dbx)    [ -d "$HOME/.dbx/bin" ] || command -v dbx >/dev/null 2>&1 ;;
    *)      return 1 ;;
  esac
}

addon_install_pkg() {
  local addon="$1"
  if addon_check_installed "$addon"; then
    info "[$addon] 软件包已存在于系统中，无需安装"
    return 0
  fi

  case "$addon" in
    vfox)
      command -v brew >/dev/null 2>&1 || { warn "未找到 brew，无法自动安装 vfox"; return 1; }
      info "正在通过 Homebrew 安装 vfox..."
      brew install vfox
      ;;
    kitty)
      command -v brew >/dev/null 2>&1 || { warn "未找到 brew，无法自动安装 kitty"; return 1; }
      info "正在通过 Homebrew 安装 kitty..."
      brew install --cask kitty
      ;;
    zoxide)
      command -v brew >/dev/null 2>&1 || { warn "未找到 brew，无法自动安装 zoxide"; return 1; }
      info "正在通过 Homebrew 安装 zoxide..."
      brew install zoxide
      ;;
    macism)
      command -v brew >/dev/null 2>&1 || { warn "未找到 brew，无法自动安装 macism"; return 1; }
      info "正在通过 Homebrew 安装 macism..."
      brew install laishulu/macism/macism || brew install macism
      ;;
    libpq)
      command -v brew >/dev/null 2>&1 || { warn "未找到 brew，无法自动安装 libpq"; return 1; }
      info "正在通过 Homebrew 安装 libpq..."
      brew install libpq
      ;;
    codex|dbx)
      warn "[$addon] 无默认 Homebrew 公式，请按需手动安装对应 CLI 工具"
      ;;
  esac
}

is_valid_addon() {
  local target="$1" item
  for item in "${AVAILABLE_ADDONS[@]}"; do
    if [ "$item" = "$target" ]; then
      return 0
    fi
  done
  return 1
}

usage() {
  cat <<EOF
用法: $(basename "$0") [选项]

核心行为:
  默认将 zsh/zshrc、zsh/zimrc、zsh/zshenv 软链接到 ~/.zshrc、~/.zimrc、~/.zshenv，
  并下载及初始化 Zim 框架。默认不启用任何可选工具配置，保持 zshrc 纯净。

选项:
  -i, --interactive         交互式选择要启用的可选工具配置（默认每项均为 N）
  --with <tools>            启用指定可选工具配置（逗号分隔，如: --with vfox,kitty,zoxide）
  --with-<tool>             启用单个可选工具配置（如: --with-vfox --with-kitty）
  --with-all                启用所有可选工具配置
  --without <tools>         禁用指定可选工具配置（逗号分隔，如: --without vfox,kitty）
  --without-<tool>          禁用单个可选工具配置（如: --without-vfox）
  --clean-addons            清理所有已启用的可选工具配置，恢复默认纯净状态
  -p, --install-packages    启用可选工具时，若系统未安装对应软件则通过 Homebrew 自动安装
  -l, --list                列出所有可选工具模块及其当前启用/安装状态
  -h, --help                显示本帮助信息

可选工具模块:
EOF
  local addon
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    printf "  %-10s %s\n" "$addon" "$(addon_desc "$addon")"
  done
}

list_addons() {
  info "可选工具配置状态 (目录: $CONF_D_DIR)："
  local addon status_cfg status_bin
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    if [ -L "$CONF_D_DIR/$addon.zsh" ] || [ -f "$CONF_D_DIR/$addon.zsh" ]; then
      status_cfg="\033[32m已启用\033[0m"
    else
      status_cfg="\033[90m未启用(默认)\033[0m"
    fi
    if addon_check_installed "$addon"; then
      status_bin="工具已安装"
    else
      status_bin="工具未安装"
    fi
    printf "  - %-8s [%b] (%s) : %s\n" "$addon" "$status_cfg" "$status_bin" "$(addon_desc "$addon")"
  done
}

# link_file <源文件路径> <目标符号链接路径>
link_file() {
  local src="$1" dst="$2" backup
  [ -e "$src" ] || die "缺少源文件: $src"

  if [ -L "$dst" ]; then
    if [ "$(readlink "$dst")" = "$src" ]; then
      info "已链接：$dst -> $src"
      return 0
    fi
    rm -f "$dst"
  elif [ -e "$dst" ]; then
    backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
    warn "$dst 已存在且非符号链接，备份为 $backup"
    mv "$dst" "$backup"
  fi

  ln -sfn "$src" "$dst"
  info "链接：$dst -> $src"
}

enable_addon() {
  local addon="$1" install_pkg="$2"
  is_valid_addon "$addon" || die "未知的可选工具模块: $addon（支持: ${AVAILABLE_ADDONS[*]}）"
  local src="$ADDONS_DIR/$addon.zsh"
  local dst="$CONF_D_DIR/$addon.zsh"
  [ -f "$src" ] || die "缺少模块文件: $src"

  mkdir -p "$CONF_D_DIR"
  ln -sfn "$src" "$dst"
  info "已启用可选配置 [$addon] -> $dst"

  if [ "$install_pkg" = "true" ]; then
    addon_install_pkg "$addon" || true
  fi
}

disable_addon() {
  local addon="$1"
  is_valid_addon "$addon" || die "未知的可选工具模块: $addon（支持: ${AVAILABLE_ADDONS[*]}）"
  local dst="$CONF_D_DIR/$addon.zsh"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    rm -f "$dst"
    info "已禁用可选配置 [$addon]"
  else
    info "可选配置 [$addon] 当前未启用，跳过"
  fi
}

clean_all_addons() {
  if [ -d "$CONF_D_DIR" ]; then
    rm -f "$CONF_D_DIR"/*.zsh
  fi
  info "已清空所有可选工具配置，zshrc 保持默认纯净状态"
}

init_zim() {
  if [ ! -e "$ZIM_HOME/zimfw.zsh" ]; then
    info "下载 zimfw 插件管理器到 $ZIM_HOME/zimfw.zsh ..."
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL --create-dirs -o "$ZIM_HOME/zimfw.zsh" \
        https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh
    elif command -v wget >/dev/null 2>&1; then
      mkdir -p "$ZIM_HOME"
      wget -nv -O "$ZIM_HOME/zimfw.zsh" \
        https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh
    else
      warn "未找到 curl 或 wget，跳过 zimfw 下载"
      return 0
    fi
  fi

  if command -v zsh >/dev/null 2>&1 && [ -f "$ZIM_HOME/zimfw.zsh" ]; then
    info "检查并初始化 Zim 模块..."
    ZDOTDIR="$TARGET_DIR" ZIM_HOME="$ZIM_HOME" ZIM_CONFIG_FILE="$TARGET_DIR/.zimrc" \
      zsh "$ZIM_HOME/zimfw.zsh" install -q 2>/dev/null || true
    ZDOTDIR="$TARGET_DIR" ZIM_HOME="$ZIM_HOME" ZIM_CONFIG_FILE="$TARGET_DIR/.zimrc" \
      zsh "$ZIM_HOME/zimfw.zsh" init -q 2>/dev/null || true
  fi
}

INTERACTIVE="false"
INSTALL_PACKAGES="false"
CLEAN_ADDONS="false"
LIST_ONLY="false"
ENABLE_LIST=()
DISABLE_LIST=()

while [ $# -gt 0 ]; do
  case "$1" in
    -i|--interactive)
      INTERACTIVE="true"
      shift
      ;;
    -p|--install-packages)
      INSTALL_PACKAGES="true"
      shift
      ;;
    -l|--list)
      LIST_ONLY="true"
      shift
      ;;
    --clean-addons|--pure)
      CLEAN_ADDONS="true"
      shift
      ;;
    --with-all)
      for a in "${AVAILABLE_ADDONS[@]}"; do
        ENABLE_LIST+=("$a")
      done
      shift
      ;;
    --with)
      [ $# -ge 2 ] || die "--with 需要指定模块名称（如 --with vfox,kitty）"
      IFS=',' read -r -a items <<< "$2"
      for a in "${items[@]}"; do
        [ -n "$a" ] && ENABLE_LIST+=("$a")
      done
      shift 2
      ;;
    --with-*)
      addon_name="${1#--with-}"
      ENABLE_LIST+=("$addon_name")
      shift
      ;;
    --without|--disable)
      [ $# -ge 2 ] || die "$1 需要指定模块名称（如 --without vfox,kitty）"
      IFS=',' read -r -a items <<< "$2"
      for a in "${items[@]}"; do
        [ -n "$a" ] && DISABLE_LIST+=("$a")
      done
      shift 2
      ;;
    --without-*|--disable-*)
      addon_name="${1#--without-}"
      addon_name="${addon_name#--disable-}"
      DISABLE_LIST+=("$addon_name")
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "未知参数: $1（使用 --help 查看帮助）"
      ;;
  esac
done

if [ "$LIST_ONLY" = "true" ]; then
  list_addons
  exit 0
fi

command -v zsh >/dev/null 2>&1 || die "未找到 zsh，请先安装 zsh"

info "开始安装 Zsh & Zim 核心配置..."
mkdir -p "$CONF_D_DIR"

link_file "$ZSH_DIR/zshrc"  "$TARGET_DIR/.zshrc"
link_file "$ZSH_DIR/zimrc"  "$TARGET_DIR/.zimrc"
link_file "$ZSH_DIR/zshenv" "$TARGET_DIR/.zshenv"

init_zim

if [ "$CLEAN_ADDONS" = "true" ]; then
  clean_all_addons
fi

if [ ${#DISABLE_LIST[@]} -gt 0 ]; then
  for addon in "${DISABLE_LIST[@]}"; do
    disable_addon "$addon"
  done
fi

if [ ${#ENABLE_LIST[@]} -gt 0 ]; then
  for addon in "${ENABLE_LIST[@]}"; do
    enable_addon "$addon" "$INSTALL_PACKAGES"
  done
fi

if [ "$INTERACTIVE" = "true" ]; then
  info "进入可选工具配置向导（直接回车默认为 N 不安装）："
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    desc="$(addon_desc "$addon")"
    printf "  是否启用 [%s] (%s)? [y/N]: " "$addon" "$desc"
    read -r ans </dev/tty || ans="n"
    case "$ans" in
      [yY]|[yY][eE][sS])
        pkg_ans="n"
        if ! addon_check_installed "$addon"; then
          case "$addon" in
            vfox|kitty|zoxide|macism|libpq)
              printf "    检测到系统中未安装 %s，是否通过 Homebrew 安装? [y/N]: " "$addon"
              read -r pkg_ans </dev/tty || pkg_ans="n"
              ;;
          esac
        fi
        case "$pkg_ans" in
          [yY]|[yY][eE][sS]) enable_addon "$addon" "true" ;;
          *)                 enable_addon "$addon" "$INSTALL_PACKAGES" ;;
        esac
        ;;
      *)
        disable_addon "$addon" >/dev/null
        ;;
    esac
  done
fi

echo ""
list_addons
echo ""
info "Zsh 配置安装完成！提示："
echo "  - 默认不启用 vfox、kitty 等工具特定配置。"
echo "  - 如需按需启用，可运行: ./zsh/install.sh -i 或 ./zsh/install.sh --with vfox,kitty"
echo "  - 重新加载配置: source ~/.zshrc"
