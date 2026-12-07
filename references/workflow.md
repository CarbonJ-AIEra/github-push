# GitHub 一键推送 — 详细工作流

## 完整工作流时序图

```
用户说"一键提交" 
       │
       ▼
LLM 确认 git 状态 ───── 失败 ─→ 提示 git init
       │ 成功
       ▼
LLM 收集元数据(仓库名/可见性)── 默认值,无需询问
       │
       ▼
LLM 分析 git diff 生成 commit message
       │
       ▼
LLM 展示给用户确认 ───── 拒绝 ─→ 让用户修改 commit message
       │ 同意
       ▼
执行 push.sh
  ├─ 读取 token
  ├─ 验证 git 仓库
  ├─ GitHub API: GET /user (拿 username)
  ├─ GitHub API: GET /repos/{user}/{repo} (检查存在)
  │     └─ 404 → POST /user/repos (创建)
  ├─ 配置 origin
  ├─ 检查 LICENSE → 不存在则添加 MIT
  ├─ git add -A
  ├─ git commit -m "..."
  └─ git push -u origin <branch>
       │
       ▼
报告结果
  ├─ 成功 → 展示 URL + 首次推送提示
  └─ 失败 → 透传错误 + 修复建议
```

## Commit Message 生成规则

调用方(LLM)按 Conventional Commits 1.0.0 规范生成:

```
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

允许的 type:

| type | 适用场景 |
|------|---------|
| `feat` | 新功能 |
| `fix` | bug 修复 |
| `docs` | 仅文档变更 |
| `style` | 不影响代码含义的格式(空格、分号等) |
| `refactor` | 既不是新增功能也不是修复 bug 的代码变更 |
| `perf` | 性能优化 |
| `test` | 添加/修正测试 |
| `chore` | 构建过程、辅助工具、依赖更新、License 等 |

subject 要求:

- 不超过 50 字符
- 首字母小写
- 不用句号结尾
- 祈使语气("add" 而不是 "added" / "adds")

## GitHub API 错误码对照表

脚本会用 `curl` 调用 GitHub API,以下是常见响应:

| HTTP | 含义 | 建议 |
|------|------|------|
| 200 / 201 | 成功 | 继续 |
| 401 | Token 无效 / 过期 / 权限不足 | 重新生成 token,确认勾选了 `repo` scope |
| 403 | rate limit(每小时 5000 次) | 等 1 小时,或换 token |
| 404 | 资源不存在 | 检查仓库名拼写、用户名大小写 |
| 422 | 字段校验失败 | 仓库名包含非法字符(只允许字母数字 . _ -) |
| 500+ | GitHub 服务故障 | 重试 |

## 故障排查

### 1. `git push` 失败:`rejected non-fast-forward`

**原因**: 远端有你本地没有的 commit(可能 GitHub 自动 init 了一个 README)。

**解决** (二选一):

```bash
# 方案 A: 把远端拉下来 rebase
git pull --rebase origin <branch>
git push -u origin <branch>

# 方案 B: 强制覆盖(慎用,会丢远端历史)
git push -u origin <branch> --force-with-lease
```

如果脚本默认行为满足不了,在 `push.sh` 后面加 `--force-with-lease` 需要扩展脚本——目前请手动执行。

### 2. `git commit` 失败: `Please tell me who you are`

**原因**: 没配 `user.name` / `user.email`。

**解决**:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

(用 `--global` 只配一次,所有仓库通用)

### 3. 创建远端仓库失败 422

**原因**: 仓库名非法。

GitHub 仓库名规则:

- 只能包含字母、数字、`.`、`_`、`-`
- 不能以 `.` 或 `-` 开头
- 长度 ≤ 100

**解决**: 用 `--repo <合法名>` 显式指定。

### 4. Token 已泄露,怎么紧急撤销

1. 打开 https://github.com/settings/tokens
2. 找到对应的 token(可以从前缀识别,例如本 skill 的 token 是 `[令牌前缀已省略]`)
3. 点击 **Revoke** 立即失效
4. 生成新 token,执行:

```bash
read -rs "?GitHub token: " token; echo
printf '%s\n' "$token" > ~/.codex/skills/github-push/.github_token
unset token
chmod 600 ~/.codex/skills/github-push/.github_token
```

### 5. 误把 LICENSE 推到了不该有的仓库

`ensure_license.sh` 不会删除已有 LICENSE,只会在缺失时添加。如果要**移除**:

```bash
git rm LICENSE
git commit -m "chore: remove MIT License"
git push
```

### 6. 想换 License(从 MIT 改成 Apache 2.0 等)

目前 skill 只支持 MIT。要换 License:

1. 手动 `rm LICENSE`
2. 从 https://choosealicense.com/ 复制新 License 文本到 LICENSE
3. 重新 `git add LICENSE && git commit -m "chore: switch to Apache-2.0 License" && git push`

## 高级用法

### Dry-run(试运行)

```bash
bash ~/.codex/skills/github-push/scripts/push.sh "feat: prototype login" --dry-run
```

会打印所有要执行的命令,**不**真改任何东西。适合第一次在新仓库试运行。

### 创建私有仓库

```bash
bash ~/.codex/skills/github-push/scripts/push.sh "Initial commit" --private
```

### 自定义仓库名

```bash
bash ~/.codex/skills/github-push/scripts/push.sh "feat: add utils" --repo my-cool-utils
```

目录叫 `xxx`,但远端仓库名想叫 `my-cool-utils`,用这个。

### 跳过 License 自动添加

```bash
bash ~/.codex/skills/github-push/scripts/push.sh "chore: init" --no-license
```

适用场景: 已有 License、推到 fork 不想污染上游、企业内部仓库有合规要求等。

## 与 git 配置的交互

- **项目级 user.name/email** 优先于全局配置
- **HTTPS 认证**: 不需要 `git credential helper`,脚本使用临时 credential helper；远端 URL 不包含 token
- **SSH 切换**: 如果你之前用 SSH(`git@github.com:...`),脚本会把 origin 改成 HTTPS。如果想保留 SSH,改 push.sh 里的 `REMOTE_URL` 拼接方式为 `git@github.com:$GH_USER/$REPO_NAME.git`,并配置 SSH key + 把 token 改成 SSH passphrase 管理方式——但这超出本 skill 默认设计,建议保持 HTTPS

## 安全审计 checklist

- [ ] `.github_token` 文件权限是 `-rw-------`(`ls -la ~/.codex/skills/github-push/.github_token`)
- [ ] token 在 GitHub 上的 scope 只勾了 `repo`,没勾 `admin:org` / `delete_repo` / `workflow`
- [ ] 项目目录的 `.gitignore` 里**没有**把 token 文件排除——因为它本来就不在项目目录
- [ ] 没在任何 commit / issue / PR / 截图里露出过 token 前缀 `[令牌前缀已省略]`
