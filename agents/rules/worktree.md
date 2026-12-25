---
trigger: always_on
description: 强制通过独立 worktree 隔离代码变更，防重入，并统一按 /dev:worktree Skill 执行编排
---

# Worktree 隔离规范

- **强制隔离**：代码变更必须在独立 linked worktree 与分支内完成，禁止在主工作区或主分支直接修改、或代 Worker 改代码。
- **防重入**：若当前目录已是目标分支的 linked worktree（`git rev-parse --git-dir` 与 `--git-common-dir` 不一致），直接就地执行（`/dev:dev-orchestrator`），禁止再新建 worktree 或向外二次派发。
- **统一委托 `/dev:worktree`**：后端选择（优先 `rodeo`，`hc` 未启动先询问用户不静默绕过，无 `rodeo` 回退原生 `git worktree`）、默认非 detach 协调模式、显式 detach 模式（左 Vim、右 Agent）、多 Agent 选择（`agy` / `codex` / `claude` / `pi`）、监控防竞态、合流门禁与清理均严格按 `/dev:worktree` Skill 执行。
