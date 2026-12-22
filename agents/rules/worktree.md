---
trigger: always_on
description: 通过 rodeo 管理 worktree，默认左侧 Vim、右侧 agy，任务派发到对应 worktree 的 Agent 后即 detach 不再监控
---

# Worktree 管理规范（rodeo）

- **强制隔离**：新功能、缺陷修复、重构等代码变更必须新开独立 worktree 与分支，禁止在主工作区/主分支直接修改。
- **防重入（已处于 linked worktree 时直接执行）**：若当前工作目录本身已是目标分支对应的 linked worktree（可通过 `git rev-parse --git-dir` 与 `--git-common-dir` 不一致确认），直接在此 worktree 内规划、编码与验证，禁止再新建 worktree 或二次派发。
- **统一使用 `rodeo`**：本项目所有 worktree 创建、查看、打开与移除**必须通过 `rodeo worktree` 执行**，禁止直接使用裸 `git worktree add/remove`（保持 rodeo 工作区分组与状态同步）。命令依赖本地运行中的 `hc` daemon（可用 `rodeo workspace list` 或 `hc ls` 检查），未启动时先提示用户，勿静默绕过。

## 创建与复用

```bash
# 查看现有 worktree（输出 JSON，用于获取 workspace ID）
rodeo worktree list --cwd .

# 创建并打开 worktree（分支已存在则直接检出，否则基于 --base 或 HEAD 创建；省略 --path 使用默认目录）
rodeo worktree create --cwd . --branch "$BRANCH" --no-focus

# 已有检出且尚未打开时，跳过 create，改用 open
rodeo worktree open --cwd . --branch "$BRANCH" --no-focus
```

## 新建时默认左 Vim、右 Agent

从 `rodeo worktree list --cwd .` 按目标分支核对检出路径 `path`（下文 `WT`）和 `open_workspace_id`（`WS`）。确认是目标 linked worktree，禁止使用主工作区或依赖当前焦点。以下变量均取实际返回值。

```bash
# 从新工作区的 pane 列表取得初始 shell 的 pane_id，记为 LEFT，确认 cwd 为 WT
rodeo pane list --workspace "$WS"
# 从 split 返回的 .result.pane.pane_id 取得 RIGHT
rodeo pane split --pane "$LEFT" --direction right --cwd "$WT" --no-focus

# 两侧 shell 就绪后，左侧打开 Vim，右侧启动 Agent
rodeo pane run "$LEFT" vim
rodeo agent start "$AGENT_NAME" --kind agy --pane "$RIGHT" -- \
  --settings "$(jq -cn --arg wt "$WT" '{trustedWorkspaces:[$wt]}')"
```

**默认信任当前 worktree**：每次启动或重启 agy 前，核对右侧 pane 的工作目录与本项目目标 worktree 的绝对路径 `WT` 一致。通过 `--settings` 仅在本次会话信任该路径，保留工具权限审批。不要信任整个父目录、写入全局信任列表或使用 `--dangerously-skip-permissions`。

默认 Agent 类型和启动命令均为 `agy`。`--kind agy` 已选择可执行命令 `agy`，无需再运行一次。`AGENT_NAME` 取唯一名称（如 `<repo>-<task>`、`myapp-auth-fix`），须符合 `[a-z][a-z0-9_-]{0,31}`。记录分支、检出路径、工作区 ID 和右侧 pane ID。重新打开或恢复任务时，先检查已有布局和 Agent，复用匹配的会话，只补缺失部分，避免重复分屏或向已有进程输入启动命令。

## 任务派发（派发即脱离）

主目录中的会话只负责创建/定位 worktree 与派发任务，**派发完成后即脱离（detach），不再监控、轮询或管理后续执行**。首次任务及（用户明确要求时的）后续补充，均派发给**对应 worktree 右侧的 Agent**；需要洁净子 Agent 时，由该 Agent 在同一 worktree 内按项目规则（若有）调度。

```bash
# 派发前核对目标工作区、路径、右侧 pane 和 Agent 身份及就绪状态
rodeo pane list --workspace "$WS"
rodeo agent get "$RIGHT"
# 确认就绪后异步提交任务（不加 --wait），提交成功即 detach
rodeo agent prompt "$RIGHT" -- "$TASK"
```

**派发后立即 detach**：`rodeo agent prompt "$RIGHT" -- "$TASK"` 提交成功后，主会话直接向用户回报已派发的目标信息（分支、检出路径 `WT`、工作区 ID `WS`、Agent 名称与右侧 pane ID `RIGHT`）并结束本轮，**禁止**追加 `--wait`、调用 `rodeo agent wait` / `rodeo agent read` 或轮询盯盘，也禁止回退到主目录代为执行。后续交互与验收由用户在目标 rodeo 工作区直接处理，除非用户再次显式要求主会话介入查看或补充派发。

派发前若目标不匹配、Agent 失联或处于 `blocked` 导致提交被拒，先重新定位或提示用户处理，禁止盲目重发。

## 注意事项

- 验收合并后用 `rodeo worktree remove --workspace "$WS"` 清理检出，保留分支。脏目录先检查未保存的改动，勿自动加 `--force`。`rodeo workspace close` 仅关闭 rodeo 面板状态，**不删除**磁盘目录。
- 仅在仓库属主不一致且已确认安全时，为单条命令附加 `--trust-repository`（不修改 Git 配置）。
