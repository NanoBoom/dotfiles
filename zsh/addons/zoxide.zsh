# zoxide 智能目录跳转配置 (j)
if [[ -f ~/.zoxide_init.zsh ]]; then
  # 静态配置文件存在，直接加载
  zsh-defer source ~/.zoxide_init.zsh
elif (( $+commands[zoxide] )); then
  # 静态配置不存在，动态生成
  zoxide init --cmd j zsh > ~/.zoxide_init.zsh
  zsh-defer source ~/.zoxide_init.zsh
fi
