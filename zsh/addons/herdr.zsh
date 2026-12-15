# Herdr & Agent 规则快捷安装命令
# 依赖 dotfiles/agents/scripts/install-rule.sh（DOTFILES_DIR 由 zsh/install.sh 编译时自动注入）
agent-rule() {
  local script="${DOTFILES_DIR:-$HOME/dotfiles}/agents/scripts/install-rule.sh"
  if [[ ! -f "$script" ]]; then
    print -u2 "[error] 未找到 Agent 规则安装脚本: $script"
    return 1
  fi
  bash "$script" "$@"
}

# 快捷安装/管理当前项目的 Herdr worktree 规则（等价于 agent-rule worktree ...）
herdr-wt-rule() {
  agent-rule worktree "$@"
}
