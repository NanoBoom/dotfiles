# macOS 输入法自动切换：每次终端打印 prompt 提示符前强制切换为英文 ABC
if (( $+commands[macism] )); then
  autoload -Uz add-zsh-hook
  _macism_precmd_english() {
    macism com.apple.keylayout.ABC
  }
  add-zsh-hook precmd _macism_precmd_english
fi
