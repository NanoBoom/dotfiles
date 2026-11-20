# dbx 工具 PATH
if [[ -d "$HOME/.dbx/bin" ]]; then
  path=("$HOME/.dbx/bin" $path)
  export PATH
fi
