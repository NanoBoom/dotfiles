# Kitty 配置

基于 [Oh my kitty!](https://github.com/ttys3/oh-my-kitty)，使用 Gruvbox Dark Hard 主题，默认由 Tmux 或 rodeo 管理分屏。

## 安装

在 macOS 上安装 Kitty 和 Symbols Nerd Font Mono。主字体使用 [Maple Mono](https://github.com/subframe7536/maple-font/releases) 的 `MapleMonoNormalNL-NF-CN` 版本，下载后将字体安装到 `~/Library/Fonts`，也可以在本地配置中改用其他字体。

```bash
brew install --cask kitty font-symbols-only-nerd-font
~/dotfiles/kitty/init.sh
```

重启 Kitty 即可生效。脚本默认将 5 个 `.conf` 文件和 2 个 Python 脚本逐个链接到 `~/.config/kitty`。已设置 `KITTY_CONFIG_DIRECTORY` 时使用该目录。

## 迁移已有配置

如果原目录是独立 Git 仓库，直接安装会将其中的同名文件替换为符号链接，Git 会显示这些变更。若要完整保留旧仓库，可在首次安装时运行以下命令。

```bash
backup="$(mktemp -d "$HOME/.config/kitty.backup.XXXXXX")" &&
  mv "$HOME/.config/kitty" "$backup/kitty" &&
  ~/dotfiles/kitty/init.sh
```

如有本地覆盖文件或会话，可从 `$backup/kitty` 复制回来。普通目录无需手动迁移，安装脚本会把冲突文件移到同级备份目录并打印路径。重复执行会跳过已就位的链接。

## 本地配置

脚本仅在文件缺失时创建 `default.kitty-session` 和 `${USER}.local.conf`。前者用于启动时恢复会话，后者由 `kitty.conf` 最后加载。可在 `~/.config/kitty/${USER}.local.conf` 中覆盖字体或启用 Kitty 分屏。

```conf
font_size 13.0

# 如需使用 Kitty 分屏，取消下面两行的注释
# enabled_layouts splits,stack
# include splits.conf
```

当前配置保留了 `allow_remote_control yes`。如需关闭，在本地配置中添加 `allow_remote_control no` 后重启 Kitty。

## 快捷键

先按 `Ctrl+a`，松开后再按第二个键。大写字母需同时按住 Shift。

| 第二个键 | 操作 |
| --- | --- |
| `R` | 重新加载配置 |
| `E` | 在新标签页用 Neovim 编辑 `~/.config/kitty/kitty.conf` |
| `D` | 查看调试信息 |
| `Space` | 选择并复制路径、文件名或网址 |
| `,` | 修改标签页标题 |
| `Ctrl+a` | 发送原始 `Ctrl+a` |

启用 `splits.conf` 后，同一前缀还支持 `-` 上下分屏、`\` 左右分屏、`h/j/k/l` 切换焦点、`z` 切换窗口最大化，以及 `s` 保存会话到 `~/.config/kitty/default.kitty-session`。
