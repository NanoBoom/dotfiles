# Dotfiles

个人开发环境配置文件集合，包含 Zsh、Kitty、Tmux、herdr、Neovim 等工具的配置。

## 特性

### 🎯 输入法自动切换

在 macOS 开发环境中实现智能输入法切换：

- **Claude Code**：启动时自动切换到中文，退出后恢复英文
- **Neovim**：Insert 模式使用中文，Normal 模式使用英文
- **Tmux Pane 切换**：在 macOS 上切入 Claude Code 时使用系统简体拼音，Vim 和 Neovim 自行管理输入法，其他 pane 使用 ABC

详细配置说明请查看：[macOS 输入法自动切换解决方案](docs/macos下输入法自动切换解决方案.md)

### 🛠️ 工具配置

- **Shell**：Zsh + [Zim](https://github.com/zimfw/zimfw) 框架
- **终端模拟器**：[Kitty](kitty/README.md) + Gruvbox Dark Hard 主题
- **终端工作区**：Tmux + [Gruvbox 主题](https://github.com/egel/tmux-gruvbox)，以及 [herdr](https://github.com/herdr-dev/herdr)
- **编辑器**：Neovim + [LazyVim](https://www.lazyvim.org/)

## 依赖项

### 必需

- **Neovim** - 现代化的 Vim 编辑器
- **Zsh** - Shell 环境
- **Tmux** - 终端复用器
- **herdr** - 终端工作区管理器
- **macism** - macOS 输入法切换工具（仅 macOS）
  ```bash
  brew install macism
  ```

### 可选

- **xdg-open** - 文件打开工具（WSL 环境）

### 相关项目

- [CodeGPT](https://github.com/doodleEsc/CodeGPT.git) - AI 代码助手
- [FastAPI Template](https://github.com/s3rius/FastAPI-template.git) - FastAPI 项目模板

## 配置文件说明

### Shell 配置

- `zsh/zshrc` - Zsh 主配置文件（核心选项、Zim 初始化与基础别名，默认不加载特定工具配置）
- `zsh/zimrc` - Zim 框架插件配置
- `zsh/zshenv` - Zsh 环境变量配置
- `zsh/addons/` - 可选工具特定配置模块（`vfox`、`kitty`、`zoxide`、`codex`、`agy`、`cage`、`herdr`、`macism`、`libpq`、`dbx`）
- `zsh/install.sh` - Zsh & Zim 编译安装脚本（将源码模板与所选模块编译至 `zsh/build/` 副本并关联软链接，不影响 Git 仓库）

### Kitty 配置

在 macOS 上安装 Kitty 和图标字体，然后链接配置。主字体为 `Maple Mono Normal NL NF CN`，需单独安装。

```bash
brew install --cask kitty font-symbols-only-nerd-font
~/dotfiles/kitty/init.sh
```

脚本会备份同名文件，保留已有会话和本地配置。若 `~/.config/kitty` 是独立 Git 仓库，请先阅读 [Kitty 迁移说明](kitty/README.md#迁移已有配置)。Zsh 的 `kitty` 模块只配置 `icat` 和 `ssh` 别名。

### Tmux 配置

- `tmux/tmux.conf` - Tmux 主配置文件
  - 前缀键：`Ctrl+g`
  - Pane 切换输入法自动管理
  - Gruvbox 主题
  - 智能 Vim 导航集成
- `tmux/scripts/im-switch.sh` - Pane 切换时的输入法管理脚本
- `tmux/init.sh` - 建立主配置与辅助脚本的符号链接

### Neovim 配置

使用 LazyVim 配置框架：

- **Starter**: https://github.com/doodleEsc/starter.git
- **Config**: https://github.com/doodleEsc/LazyVim.git

主要插件：
- `im-select.nvim` - 输入法自动切换
- 其他插件请查看 LazyVim 配置仓库

### herdr 配置

[herdr](https://github.com/herdr-dev/herdr) 是面向 AI 编码 agent 的终端工作区管理器，键位整体向 tmux 肌肉记忆对齐（前缀键同样是 `Ctrl+g`）。

- `herdr/config.toml` - 主配置（主题、键位、自定义命令绑定）
- `herdr/scripts/herdr-swap-tab.sh` - 交换 tab 顺序（`Alt+Left/Right`，走 socket API 的 `tab.move`）
- `herdr/init.sh` - 初始化脚本：建立符号链接 + 安装 [herdr-splits](https://github.com/lmilojevicc/herdr-splits.nvim) 插件

```bash
brew install herdr terminal-notifier
~/dotfiles/herdr/init.sh
```

通知使用 `[ui.toast] delivery = "system"`。macOS 上 herdr 优先调用 `terminal-notifier`，不可用或发送失败时回退到 `osascript`。`delay_seconds = 1` 表示 agent 完成或需要输入后等待 1 秒；到期时状态必须仍然相同。终端聚焦或焦点状态未知时，活动 tab 的自动通知会被抑制；手动 `notification show` 不受这一限制。`ui.toast.herdr.position` 仅影响 herdr 内部弹窗。

系统通知由附着的 herdr 客户端发送。只有后台 server 的 session 不会发送通知。在目标 session 的 herdr pane 内测试：

```bash
herdr server reload-config
herdr notification show 'Herdr 通知测试' --body '验证 terminal-notifier' --sound none
```

从外部终端测试命名 session 时，加上 `--session <名称>`，例如 `herdr --session demo notification show 'Herdr 通知测试'`。返回 `shown: false`、`reason: "no_foreground_client"` 表示目标 session 没有附着的客户端。通知权限可用 `terminal-notifier -diagnose` 检查。

插件 `herdr-splits` 提供 `Ctrl+h/j/k/l` 在 herdr pane 与 Neovim 分屏之间无缝跳转，以及 `Alt+h/j/k/l` 直接调整 pane 尺寸。其配置文件由 Neovim 端的 `setup()` 自动生成，无需纳入版本管理。

> 注意：`config.toml` 中 shell 类型的命令绑定使用绝对路径，换用户名或换机器时需同步修改。

### Agent 规则管理

- `agents/rules/worktree.md` - 通过 Herdr 管理 Git worktree 的 Agent 规则（左 Vim、右 `agy`，含 linked worktree 防重入约束）
- `agents/scripts/install-rule.sh` - 项目级规则安装脚本：直接复制规则至目标仓库的 `.agents/rules/<rule>.md`，自动检测 linked worktree 防误装，并在规则未被 Git 忽略时写入仓库私有 `.git/info/exclude`（不修改项目 `.gitignore`）

通过 `zsh/install.sh` 启用 `herdr` addon 后，可在任意项目目录直接使用快捷命令：

```bash
# 启用 zsh herdr addon
~/dotfiles/zsh/install.sh --with herdr
source ~/.zshrc

# 在目标项目主工作区安装/查看/卸载 worktree 规则
herdr-wt-rule                # 直接复制安装并写入 .git/info/exclude
herdr-wt-rule --status       # 查看安装与 Git 忽略状态
herdr-wt-rule --force        # 覆盖已有不同内容的文件时跳过备份
herdr-wt-rule --uninstall    # 卸载并清理本脚本写入的 exclude 记录

# 查看或安装其他通用规则
agent-rule --list
agent-rule <rule-name>
```

### 其他工具

- `gitconfig` - Git 配置
- `clipboard-provider` - 剪贴板工具
- `cert_tools.sh` - 证书管理工具

## 快速开始

### 1. 克隆仓库

```bash
git clone <your-repo-url> ~/dotfiles
cd ~/dotfiles
```

### 2. 安装依赖

```bash
# macOS
brew install neovim tmux herdr macism

# 可选，使用 Kitty 时安装
brew install --cask kitty font-symbols-only-nerd-font

# 安装 Zim 框架
curl -fsSL https://raw.githubusercontent.com/zimfw/install/master/install.zsh | zsh
```

### 3. 创建符号链接

```bash
# Zsh（默认仅链接核心配置并初始化 Zim，不启用 vfox/kitty 等可选工具）
~/dotfiles/zsh/install.sh

# 如需按需启用可选工具配置（交互式或指定模块）
# ~/dotfiles/zsh/install.sh -i
# ~/dotfiles/zsh/install.sh --with vfox,kitty,zoxide

# Kitty（可选，链接终端配置和 Python 脚本）
~/dotfiles/kitty/init.sh

# Tmux（链接主配置与辅助脚本）
~/dotfiles/tmux/init.sh

# Git
ln -sf ~/dotfiles/gitconfig ~/.gitconfig

# herdr（链接配置并安装插件）
~/dotfiles/herdr/init.sh
```

### 4. 配置 Neovim

```bash
# 克隆 LazyVim 配置
git clone https://github.com/doodleEsc/starter.git ~/.config/nvim
git clone https://github.com/doodleEsc/LazyVim.git ~/.config/nvim/lua/lazyvim

# 启动 Neovim 安装插件
nvim
```

### 5. 重新加载配置

```bash
# 重新加载 Zsh
source ~/.zshrc

# 重新加载 Tmux（在 Tmux 会话中）
tmux source-file ~/.tmux.conf
```

## 使用技巧

### Tmux 快捷键

- `Ctrl+g` - 前缀键
- `Ctrl+g -` - 垂直分割
- `Ctrl+g \` - 水平分割
- `Ctrl+h/j/k/l` - 在 pane 间导航（兼容 Vim）
- `Shift+Left/Right` - 切换窗口

### Zsh 别名

- `vim` / `vi` → `nvim`
- `icat` → `kitten icat`（Kitty 终端图片查看）
- `j <path>` → 快速跳转（zoxide）

## 故障排查

如果遇到问题，请查看：

- [输入法自动切换故障排查](docs/macos下输入法自动切换解决方案.md#故障排查)
- 检查依赖工具是否正确安装：`which macism nvim tmux herdr`
- 查看配置文件是否正确链接：`ls -la ~/.zshrc ~/.tmux.conf ~/.config/herdr/config.toml`

## 贡献

欢迎提交 Issue 和 Pull Request！

## 许可证

MIT License
