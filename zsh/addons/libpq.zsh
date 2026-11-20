# Homebrew libpq (PostgreSQL 客户端工具) PATH
if [[ -d "/opt/homebrew/opt/libpq/bin" ]]; then
  path=("/opt/homebrew/opt/libpq/bin" $path)
  export PATH
fi
