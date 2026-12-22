# Kitty 终端特定配置
zsh-defer alias icat="kitten icat"

# 智能判断 SSH Alias
if [[ -n "$TMUX" || -n "$HERDR_PANE_ID" || -n "$RODEO_CTL_SOCKET" ]]; then
  # 如果在 Tmux 或 rodeo 内部，直接使用原生 ssh
  zsh-defer alias ssh="ssh"
else
  # 如果不在 Tmux 或 rodeo 内部，使用 kitten ssh（利用其 terminfo 自动分发功能）
  zsh-defer alias ssh="kitten ssh"
fi
