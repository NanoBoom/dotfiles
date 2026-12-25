#!/usr/bin/env bash
# Agent 规则项目级安装脚本
# 将 dotfiles/agents/rules/<rule>.md 安装到目标 Git 仓库的 .agents/rules/<rule>.md
#
# 特性：
#   - 默认直接复制规则文件到目标仓库，各项目独立维护、互不影响
#   - 默认检查 Git 忽略状态，未忽略时写入仓库私有 .git/info/exclude，不污染项目 .gitignore
#   - 自动检测 linked worktree，避免误装到子 worktree（可用 --main 自动定位主工作区）
#   - 幂等执行，覆盖内容不同的已有文件前自动备份（可用 --force 跳过备份）
set -euo pipefail

resolve_script_dir() {
  local src="${BASH_SOURCE[0]}" dir
  while [ -L "$src" ]; do
    dir="$(cd -P "$(dirname "$src")" && pwd)"
    src="$(readlink "$src")"
    [[ "$src" != /* ]] && src="$dir/$src"
  done
  cd -P "$(dirname "$src")" && pwd
}

SCRIPT_DIR="$(resolve_script_dir)"
RULES_DIR="$(cd "$SCRIPT_DIR/../rules" && pwd)"

info() { printf '\033[32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[warn]\033[0m %s\n' "$*" >&2; }
die() {
  printf '\033[31m[error]\033[0m %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<EOF
用法: $(basename "$0") [选项] <规则名> [目标目录]
      $(basename "$0") --list

说明:
  将 dotfiles 中的 Agent 规则直接复制到目标 Git 仓库的 .agents/rules/<规则名>.md。
  若规则未被 Git 忽略，默认写入 .git/info/exclude（不修改项目 .gitignore）。

选项:
  -l, --list        列出所有可用的规则文件
  -s, --status      查看目标仓库中该规则的安装与 Git 忽略状态
  -u, --uninstall   卸载目标仓库中的该规则，并清理本脚本写入的 .git/info/exclude
  -f, --force       覆盖已有不同内容的文件时跳过备份
      --no-exclude  不自动写入 .git/info/exclude（适合计划提交到项目 Git 时使用）
      --main        当处于 linked worktree 时，自动定位到对应的主工作区
  -h, --help        显示本帮助信息

示例:
  $(basename "$0") --list
  $(basename "$0") worktree
  $(basename "$0") worktree --status
  $(basename "$0") worktree --no-exclude /path/to/repo
  $(basename "$0") worktree --uninstall
EOF
}

list_rules() {
  info "可用规则目录：$RULES_DIR"
  local f name desc found="false"
  for f in "$RULES_DIR"/*.md; do
    [ -e "$f" ] || continue
    found="true"
    name="$(basename "$f" .md)"
    desc="$(awk '
      NR==1 && $0=="---" { in_fm=1; next }
      in_fm && $0=="---" { exit }
      in_fm && $0 ~ /^description:[[:space:]]*/ {
        sub(/^description:[[:space:]]*/, "")
        print
        exit
      }
    ' "$f")"
    if [ -n "$desc" ]; then
      printf "  - %-16s %s\n" "$name" "$desc"
    else
      printf "  - %s\n" "$name"
    fi
  done
  if [ "$found" = "false" ]; then
    warn "规则目录中暂无 .md 规则文件"
  fi
}

exclude_marker() {
  printf '# dotfiles-agent-rule: %s' "$1"
}

ensure_exclude() {
  local repo_root="$1" git_common_dir="$2" rel_path="$3" rule_name="$4"
  local exclude_file="$git_common_dir/info/exclude"
  local marker
  marker="$(exclude_marker "$rule_name")"

  if git -C "$repo_root" check-ignore -q "$rel_path" 2>/dev/null; then
    info "已由 Git 忽略（${rel_path}），无需修改 .git/info/exclude"
    return 0
  fi

  mkdir -p "$(dirname "$exclude_file")"
  if [ -f "$exclude_file" ] && grep -qxF "$rel_path" "$exclude_file"; then
    info ".git/info/exclude 中已包含 $rel_path"
    return 0
  fi

  # 若文件非空且末尾无换行，先补一个换行
  if [ -s "$exclude_file" ] && [ -n "$(tail -c 1 "$exclude_file" 2>/dev/null || true)" ]; then
    printf '\n' >> "$exclude_file"
  fi

  printf '%s\n%s\n' "$marker" "$rel_path" >> "$exclude_file"
  info "已写入仓库私有忽略：$exclude_file -> $rel_path"
}

remove_exclude() {
  local git_common_dir="$1" rel_path="$2" rule_name="$3"
  local exclude_file="$git_common_dir/info/exclude"
  local marker tmp_file
  marker="$(exclude_marker "$rule_name")"

  [ -f "$exclude_file" ] || return 0
  grep -qxF "$marker" "$exclude_file" || return 0

  tmp_file="$(mktemp "${TMPDIR:-/tmp}/agent-rule-exclude.XXXXXX")"
  awk -v marker="$marker" -v rel="$rel_path" '
    skip_next {
      skip_next = 0
      if ($0 == rel) next
    }
    $0 == marker {
      skip_next = 1
      next
    }
    { print }
  ' "$exclude_file" > "$tmp_file"
  mv "$tmp_file" "$exclude_file"
  info "已清理 .git/info/exclude 中的规则记录：$rel_path"
}

MODE="install"
FORCE="false"
NO_EXCLUDE="false"
USE_MAIN="false"
POSITIONAL=()

while [ $# -gt 0 ]; do
  case "$1" in
    -l|--list)
      list_rules
      exit 0
      ;;
    -s|--status)
      MODE="status"
      shift
      ;;
    -u|--uninstall)
      MODE="uninstall"
      shift
      ;;
    -f|--force)
      FORCE="true"
      shift
      ;;
    --no-exclude)
      NO_EXCLUDE="true"
      shift
      ;;
    --main)
      USE_MAIN="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      while [ $# -gt 0 ]; do
        POSITIONAL+=("$1")
        shift
      done
      ;;
    -*)
      die "未知参数: $1（使用 --help 查看帮助）"
      ;;
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

[ ${#POSITIONAL[@]} -ge 1 ] || {
  usage >&2
  die "请指定规则名（可用 --list 查看可用规则）"
}
[ ${#POSITIONAL[@]} -le 2 ] || die "参数过多：最多接受 <规则名> 和 [目标目录]"

RULE_NAME="${POSITIONAL[0]%.md}"
TARGET_INPUT="${POSITIONAL[1]:-$PWD}"

if [[ -z "$RULE_NAME" || "$RULE_NAME" == *"/"* || "$RULE_NAME" == *".."* ]]; then
  die "非法规则名: ${POSITIONAL[0]}"
fi

SRC_FILE="$RULES_DIR/${RULE_NAME}.md"
if [ ! -f "$SRC_FILE" ]; then
  warn "未找到规则: $RULE_NAME"
  list_rules >&2
  exit 1
fi

[ -d "$TARGET_INPUT" ] || die "目标目录不存在: $TARGET_INPUT"
TARGET_ABS="$(cd -P "$TARGET_INPUT" && pwd)"

command -v git >/dev/null 2>&1 || die "未找到 git 命令"

REPO_ROOT="$(git -C "$TARGET_ABS" rev-parse --show-toplevel 2>/dev/null)" \
  || die "目标目录不在 Git 仓库内: $TARGET_ABS"
REPO_ROOT="$(cd -P "$REPO_ROOT" && pwd)"

GIT_DIR_RAW="$(git -C "$TARGET_ABS" rev-parse --git-dir)"
GIT_COMMON_RAW="$(git -C "$TARGET_ABS" rev-parse --git-common-dir)"
GIT_DIR_ABS="$(cd -P "$TARGET_ABS" && cd -P "$GIT_DIR_RAW" && pwd)"
GIT_COMMON_ABS="$(cd -P "$TARGET_ABS" && cd -P "$GIT_COMMON_RAW" && pwd)"

IS_LINKED_WT="false"
MAIN_ROOT="$REPO_ROOT"
if [ "$GIT_DIR_ABS" != "$GIT_COMMON_ABS" ]; then
  IS_LINKED_WT="true"
  if [ "$(basename "$GIT_COMMON_ABS")" = ".git" ]; then
    MAIN_ROOT="$(dirname "$GIT_COMMON_ABS")"
  else
    MAIN_ROOT=""
  fi
fi

if [ "$IS_LINKED_WT" = "true" ]; then
  if [ "$USE_MAIN" = "true" ]; then
    [ -n "$MAIN_ROOT" ] && [ -d "$MAIN_ROOT" ] || die "无法从 bare 仓库推断主工作区路径，请显式传入目标工作区目录"
    info "检测到当前位于 linked worktree，已自动切换到主工作区：$MAIN_ROOT"
    REPO_ROOT="$MAIN_ROOT"
  elif [ "$MODE" = "install" ]; then
    if [ -n "$MAIN_ROOT" ]; then
      die "当前目录位于 linked worktree ($REPO_ROOT)。为避免子 worktree 中的 Worker Agent 重复触发规则，请在主工作区 ($MAIN_ROOT) 执行，或追加 --main 自动安装到主工作区。"
    else
      die "当前目录位于 linked worktree ($REPO_ROOT)，请显式传入主工作区路径。"
    fi
  else
    if [ -n "$MAIN_ROOT" ]; then
      warn "当前目录位于 linked worktree，本次操作针对当前目录；如需操作主工作区 ($MAIN_ROOT)，请追加 --main"
    fi
  fi
fi

REL_PATH=".agents/rules/${RULE_NAME}.md"
DST_FILE="$REPO_ROOT/$REL_PATH"

case "$MODE" in
  status)
    info "仓库目录：$REPO_ROOT"
    info "规则源：  $SRC_FILE"
    if [ -L "$DST_FILE" ]; then
      link_target="$(readlink "$DST_FILE")"
      if [ ! -e "$DST_FILE" ]; then
        echo "  规则状态: 已安装（失效软链接 -> ${link_target}）"
      elif [ "$link_target" = "$SRC_FILE" ]; then
        echo "  规则状态: 已安装（软链接 -> ${link_target}）"
      else
        echo "  规则状态: 已安装（软链接指向其他路径 -> ${link_target}）"
      fi
    elif [ -f "$DST_FILE" ]; then
      if cmp -s "$SRC_FILE" "$DST_FILE"; then
        echo "  规则状态: 已安装（独立副本，与源文件内容一致）"
      else
        echo "  规则状态: 已安装（独立副本，与源文件存在差异）"
      fi
    else
      echo "  规则状态: 未安装 ($DST_FILE)"
    fi

    if ignore_info="$(git -C "$REPO_ROOT" check-ignore -v "$REL_PATH" 2>/dev/null)"; then
      echo "  Git 忽略: 已忽略 ($ignore_info)"
    else
      echo "  Git 忽略: 未忽略"
    fi
    ;;

  uninstall)
    if [ -L "$DST_FILE" ] || [ -e "$DST_FILE" ]; then
      rm -f "$DST_FILE"
      info "已移除规则：$DST_FILE"
      rmdir "$REPO_ROOT/.agents/rules" 2>/dev/null || true
      rmdir "$REPO_ROOT/.agents" 2>/dev/null || true
    else
      info "目标规则不存在，跳过删除：$DST_FILE"
    fi
    remove_exclude "$GIT_COMMON_ABS" "$REL_PATH" "$RULE_NAME"
    info "卸载完成"
    ;;

  install)
    mkdir -p "$(dirname "$DST_FILE")"

    if [ -L "$DST_FILE" ]; then
      rm -f "$DST_FILE"
      cp "$SRC_FILE" "$DST_FILE"
      info "已将软链接替换为文件副本：$DST_FILE"
    elif [ -e "$DST_FILE" ]; then
      if cmp -s "$SRC_FILE" "$DST_FILE"; then
        info "规则文件已是最新，跳过：$DST_FILE"
      else
        if [ "$FORCE" != "true" ]; then
          backup="${DST_FILE}.bak.$(date +%Y%m%d%H%M%S)"
          warn "$DST_FILE 已存在且内容不同，备份为 $backup"
          mv "$DST_FILE" "$backup"
        fi
        cp "$SRC_FILE" "$DST_FILE"
        info "已复制规则文件：$DST_FILE"
      fi
    else
      cp "$SRC_FILE" "$DST_FILE"
      info "已复制规则文件：$DST_FILE"
    fi

    if [ "$NO_EXCLUDE" = "true" ]; then
      info "已指定 --no-exclude，跳过 .git/info/exclude 配置"
    else
      ensure_exclude "$REPO_ROOT" "$GIT_COMMON_ABS" "$REL_PATH" "$RULE_NAME"
    fi

    info "安装完成"
    ;;
esac
