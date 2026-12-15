#!/usr/bin/env bash
# Zsh & Zim 配置编译与安装脚本
#
# 工作原理：
#   1. 仓库中的 zsh/zshrc、zsh/zimrc、zsh/zshenv 作为只读纯净源码模板；
#   2. install.sh 将基础模板与按需选择的 addons/*.zsh 编译合并到 zsh/build/ 目录（被 Git 忽略）；
#   3. ~/.zshrc、~/.zimrc、~/.zshenv 软链接指向 zsh/build/ 下的编译副本；
#   4. 默认编译时不包含 vfox、kitty 等可选工具配置，既保持源文件整洁，又避免本地修改污染 Git 仓库。
#
# 用法:
#   ./zsh/install.sh                          # 默认编译并安装纯净版（不安装任何可选工具配置）
#   ./zsh/install.sh -i                       # 交互式选择需要编译进副本的可选工具（默认 [y/N] 全不选）
#   ./zsh/install.sh --with vfox,kitty        # 将指定可选工具编译进 zshrc 副本（逗号分隔）
#   ./zsh/install.sh --with-vfox --with-kitty # 将指定可选工具编译进 zshrc 副本（独立参数）
#   ./zsh/install.sh --with-all               # 将全部可选工具编译进 zshrc 副本
#   ./zsh/install.sh --without vfox           # 从当前已启用列表中移除指定工具并重新编译
#   ./zsh/install.sh --clean-addons           # 清空所有可选工具，重新编译为纯净版
#   ./zsh/install.sh --install-packages       # 启用可选工具时，若未安装对应软件则通过 Homebrew 安装
#   ./zsh/install.sh --list                   # 查看所有可选工具及其在当前编译副本中的启用状态

set -euo pipefail

ZSH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$ZSH_DIR/.." && pwd)"
ADDONS_DIR="$ZSH_DIR/addons"
BUILD_DIR="$ZSH_DIR/build"
STATE_FILE="$BUILD_DIR/.enabled_addons"
TARGET_DIR="${ZDOTDIR:-$HOME}"
ZIM_HOME="${ZIM_HOME:-$TARGET_DIR/.zim}"

AVAILABLE_ADDONS=(vfox kitty zoxide codex agy cage herdr macism libpq dbx)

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
    agy)    echo "agy 快捷别名 (默认跳过权限确认)" ;;
    cage)   echo "Claude Cage CLI 快捷别名 (/Applications/Cage.app/Contents/Resources/cage)" ;;
    herdr)  echo "Herdr & Agent 规则快捷安装命令 (herdr-wt-rule / agent-rule)" ;;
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
    agy)    command -v agy >/dev/null 2>&1 ;;
    cage)   [ -x "/Applications/Cage.app/Contents/Resources/cage" ] || command -v cage >/dev/null 2>&1 ;;
    herdr)  command -v herdr >/dev/null 2>&1 ;;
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
    herdr)
      command -v brew >/dev/null 2>&1 || { warn "未找到 brew，无法自动安装 herdr"; return 1; }
      info "正在通过 Homebrew 安装 herdr..."
      brew install herdr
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
    codex|agy|cage|dbx)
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

is_addon_enabled_in_state() {
  local target="$1"
  [ -f "$STATE_FILE" ] && grep -qx "$target" "$STATE_FILE" 2>/dev/null
}

usage() {
  cat <<EOF
用法: $(basename "$0") [选项]

核心行为:
  将 zsh/zshrc、zsh/zimrc、zsh/zshenv 编译生成到 zsh/build/ 目录下（Git 忽略），
  并将 ~/.zshrc、~/.zimrc、~/.zshenv 软链接指向 zsh/build/ 中的编译副本。
  默认不编译任何可选工具配置（vfox、kitty 等），保持源文件和编译副本纯净。

选项:
  -i, --interactive         交互式选择要编译进副本的可选工具配置（默认每项均为 N）
  --with <tools>            启用并编译指定可选工具配置（逗号分隔，如: --with vfox,kitty,zoxide）
  --with-<tool>             启用并编译单个可选工具配置（如: --with-vfox --with-kitty）
  --with-all                启用并编译所有可选工具配置
  --without <tools>         从当前编译副本中移除指定可选工具配置（如: --without vfox,kitty）
  --without-<tool>          从当前编译副本中移除单个可选工具配置（如: --without-vfox）
  --clean-addons, --pure    清理所有已启用的可选工具，重新编译默认纯净副本
  -p, --install-packages    启用可选工具时，若系统未安装对应软件则通过 Homebrew 自动安装
  -l, --list                列出所有可选工具模块及其在当前编译副本中的状态
  -h, --help                显示本帮助信息

可选工具模块:
EOF
  local addon
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    printf "  %-10s %s\n" "$addon" "$(addon_desc "$addon")"
  done
}

list_addons() {
  info "可选工具编译状态 (编译副本: $BUILD_DIR/zshrc)："
  local addon status_cfg status_bin
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    if is_addon_enabled_in_state "$addon"; then
      status_cfg="\033[32m已编译启用\033[0m"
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
  [ -e "$src" ] || die "缺少编译产物: $src"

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

# compile_configs <enabled_addon_1> <enabled_addon_2> ...
compile_configs() {
  mkdir -p "$BUILD_DIR"

  # 记录当前编译启用的模块状态
  : > "$STATE_FILE"
  local addon
  if [ $# -gt 0 ]; then
    for addon in "$@"; do
      [ -n "$addon" ] && echo "$addon" >> "$STATE_FILE"
    done
  fi

  # 1. 编译生成 zsh/build/zshrc
  local build_zshrc="$BUILD_DIR/zshrc"
  local enabled_str="none (pure default)"
  if [ $# -gt 0 ]; then
    enabled_str="$*"
  fi

  {
    echo "# ============================================================================="
    echo "# AUTO-GENERATED FILE - DO NOT EDIT source templates directly if testing locally"
    echo "# Compiled by: zsh/install.sh"
    echo "# Source:      zsh/zshrc"
    echo "# Addons:      $enabled_str"
    echo "# ============================================================================="
    echo ""
    local escaped_dotfiles_dir="${DOTFILES_DIR//\'/\'\\\'\'}"
    echo "[[ -n \"\${DOTFILES_DIR:-}\" ]] || DOTFILES_DIR='${escaped_dotfiles_dir}'"
    echo ""
    cat "$ZSH_DIR/zshrc"

    if [ $# -gt 0 ]; then
      echo ""
      echo "# ============================================================================="
      echo "# Compiled Optional Tool Addons"
      echo "# ============================================================================="
      for addon in "$@"; do
        [ -z "$addon" ] && continue
        local addon_file="$ADDONS_DIR/$addon.zsh"
        [ -f "$addon_file" ] || die "缺少模块源文件: $addon_file"
        echo ""
        echo "# >>> addon: $addon >>>"
        cat "$addon_file"
        echo "# <<< addon: $addon <<<"
      done
    fi
  } > "$build_zshrc"

  # 2. 编译生成 zsh/build/zimrc 与 zsh/build/zshenv 副本
  {
    echo "# AUTO-GENERATED COPY by zsh/install.sh (Source: zsh/zimrc)"
    cat "$ZSH_DIR/zimrc"
  } > "$BUILD_DIR/zimrc"

  {
    echo "# AUTO-GENERATED COPY by zsh/install.sh (Source: zsh/zshenv)"
    cat "$ZSH_DIR/zshenv"
  } > "$BUILD_DIR/zshenv"

  info "已编译配置副本 -> $BUILD_DIR/{zshrc,zimrc,zshenv} (Addons: $enabled_str)"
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
HAS_ADDON_ARGS="false"
ENABLE_LIST=()
DISABLE_LIST=()

while [ $# -gt 0 ]; do
  case "$1" in
    -i|--interactive)
      INTERACTIVE="true"
      HAS_ADDON_ARGS="true"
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
      HAS_ADDON_ARGS="true"
      shift
      ;;
    --with-all)
      HAS_ADDON_ARGS="true"
      for a in "${AVAILABLE_ADDONS[@]}"; do
        ENABLE_LIST+=("$a")
      done
      shift
      ;;
    --with)
      [ $# -ge 2 ] || die "--with 需要指定模块名称（如 --with vfox,kitty）"
      HAS_ADDON_ARGS="true"
      IFS=',' read -r -a items <<< "$2"
      for a in "${items[@]}"; do
        [ -n "$a" ] && ENABLE_LIST+=("$a")
      done
      shift 2
      ;;
    --with-*)
      HAS_ADDON_ARGS="true"
      addon_name="${1#--with-}"
      ENABLE_LIST+=("$addon_name")
      shift
      ;;
    --without|--disable)
      [ $# -ge 2 ] || die "$1 需要指定模块名称（如 --without vfox,kitty）"
      HAS_ADDON_ARGS="true"
      IFS=',' read -r -a items <<< "$2"
      for a in "${items[@]}"; do
        [ -n "$a" ] && DISABLE_LIST+=("$a")
      done
      shift 2
      ;;
    --without-*|--disable-*)
      HAS_ADDON_ARGS="true"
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

# 校验用户传入的模块名合法性
if [ ${#ENABLE_LIST[@]} -gt 0 ]; then
  for addon in "${ENABLE_LIST[@]}"; do
    is_valid_addon "$addon" || die "未知的可选工具模块: $addon（支持: ${AVAILABLE_ADDONS[*]}）"
  done
fi
if [ ${#DISABLE_LIST[@]} -gt 0 ]; then
  for addon in "${DISABLE_LIST[@]}"; do
    is_valid_addon "$addon" || die "未知的可选工具模块: $addon（支持: ${AVAILABLE_ADDONS[*]}）"
  done
fi

# 计算本次需要编译启用的模块集合（按 AVAILABLE_ADDONS 固定顺序排列）
FINAL_ADDONS=()

if [ "$INTERACTIVE" = "true" ]; then
  info "进入可选工具配置向导（直接回车默认为 N 不安装）："
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    desc="$(addon_desc "$addon")"
    printf "  是否将 [%s] (%s) 编译进 zshrc? [y/N]: " "$addon" "$desc"
    read -r ans </dev/tty || ans="n"
    case "$ans" in
      [yY]|[yY][eE][sS])
        FINAL_ADDONS+=("$addon")
        pkg_ans="n"
        if ! addon_check_installed "$addon"; then
          case "$addon" in
            vfox|kitty|zoxide|herdr|macism|libpq)
              printf "    检测到系统中未安装 %s，是否通过 Homebrew 安装? [y/N]: " "$addon"
              read -r pkg_ans </dev/tty || pkg_ans="n"
              ;;
          esac
        fi
        case "$pkg_ans" in
          [yY]|[yY][eE][sS]) addon_install_pkg "$addon" || true ;;
          *)
            if [ "$INSTALL_PACKAGES" = "true" ]; then
              addon_install_pkg "$addon" || true
            fi
            ;;
        esac
        ;;
    esac
  done
elif [ "$HAS_ADDON_ARGS" = "false" ] || [ "$CLEAN_ADDONS" = "true" ]; then
  # 默认无参数执行或显式 --clean-addons：保持纯净，不编译任何可选工具
  FINAL_ADDONS=()
else
  # 基于已有状态进行增量 --with / --without 更新
  for addon in "${AVAILABLE_ADDONS[@]}"; do
    keep="false"
    if is_addon_enabled_in_state "$addon"; then
      keep="true"
    fi
    if [ ${#ENABLE_LIST[@]} -gt 0 ]; then
      for e in "${ENABLE_LIST[@]}"; do
        [ "$e" = "$addon" ] && keep="true"
      done
    fi
    if [ ${#DISABLE_LIST[@]} -gt 0 ]; then
      for d in "${DISABLE_LIST[@]}"; do
        [ "$d" = "$addon" ] && keep="false"
      done
    fi
    if [ "$keep" = "true" ]; then
      FINAL_ADDONS+=("$addon")
    fi
  done

  if [ "$INSTALL_PACKAGES" = "true" ] && [ ${#FINAL_ADDONS[@]} -gt 0 ]; then
    for addon in "${FINAL_ADDONS[@]}"; do
      addon_install_pkg "$addon" || true
    done
  fi
fi

info "开始编译并安装 Zsh & Zim 配置..."
if [ ${#FINAL_ADDONS[@]} -gt 0 ]; then
  compile_configs "${FINAL_ADDONS[@]}"
else
  compile_configs
fi

link_file "$BUILD_DIR/zshrc"  "$TARGET_DIR/.zshrc"
link_file "$BUILD_DIR/zimrc"  "$TARGET_DIR/.zimrc"
link_file "$BUILD_DIR/zshenv" "$TARGET_DIR/.zshenv"

init_zim

echo ""
list_addons
echo ""
info "Zsh 配置编译与关联完成！"
echo "  - 当前软链接指向编译副本: $BUILD_DIR/zshrc (Git 已忽略，不影响仓库)"
echo "  - 按需编译可选工具: ./zsh/install.sh -i 或 ./zsh/install.sh --with vfox,kitty"
echo "  - 重新加载配置: source ~/.zshrc"
