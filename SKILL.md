---
name: github-push
description: 本地 Git 仓库一键推送到 GitHub。自动通过 GitHub API 创建远端仓库(若不存在)、自动检测并添加 MIT License、自动基于 diff 生成 commit message,然后 git push。Use when the user wants to push code, commit code, submit to GitHub, 一键提交代码, 推代码, 推到 github, 提交到 GitHub, git push, 上传代码, 自动加 MIT License, 加个 License, 一键 push 上去, 把项目推到 GitHub, 创建 GitHub 仓库, 初次推代码, 首次 push。
---

# GitHub 一键推送 (github-push)

把当前目录(必须是 git 仓库)一键推送到 GitHub。如果远端仓库不存在,自动用 GitHub API 创建;首次推送自动添加 MIT License;commit message 由调用方(LLM)基于 `git diff` 分析生成。

## Token 存储(已完成)

脚本从安装目录的 `.github_token` 读取个人访问令牌。首次使用需自行配置，文件权限设为 `600`，且绝不能提交到仓库。

如果要轮换 token:

```bash
read -rs "?GitHub token: " token; echo
printf '%s\n' "$token" > ~/.codex/skills/github-push/.github_token
unset token
chmod 600 ~/.codex/skills/github-push/.github_token
```

> ⚠️ **不要**把 token 写进项目代码、README、或提交到任何仓库。skill 目录已用点前缀隐藏,但仍建议定期轮换。

## 触发词(以下任一即触发)

- "一键提交代码" / "一键推代码" / "一键 push 上去"
- "提交代码" / "推代码" / "推上去" / "上传代码"
- "推到 github" / "提交到 GitHub" / "git push" / "push 到 GitHub"
- "加个 MIT License" / "加个 License" / "补一下 License" / "添加 MIT"
- "帮我建个 GitHub 仓库" / "创建 GitHub 仓库" / "建仓"

## 快速开始

由调用方(LLM)分析 diff 并生成 commit message,然后执行:

```bash
bash ~/.codex/skills/github-push/scripts/push.sh "<commit_message>" [--public|--private] [--repo <name>]
```

参数说明:

| 参数 | 说明 | 默认 |
|------|------|------|
| `<commit_message>` | 必填,本次提交说明(由 LLM 基于 diff 生成) | - |
| `--public` | 远端仓库为 public | ✅ |
| `--private` | 远端仓库为 private | |
| `--repo <name>` | 指定远端仓库名 | 当前目录名 |
| `--no-license` | 跳过 MIT License 自动添加 | |
| `--dry-run` | 只打印动作,不真改 | |

## 标准工作流(LLM 执行)

按以下 8 步顺序执行,逐步向用户回报:

### 1. 确认仓库状态

```bash
git rev-parse --is-inside-work-tree      # 必须在 git 仓库内
git status --short                       # 看变更概览
git log --oneline -5                     # 看历史风格
```

如果**不是 git 仓库**,先问用户是否要 `git init`(默认 yes),再继续。

如果**没有配置 user.name / user.email**,先提示用户:

```bash
git config user.name "Your Name"
git config user.email "you@example.com"
```

### 2. 收集远端仓库元数据

确认以下两点(默认值,允许用户覆盖):

- **仓库名**: `basename $(pwd)`(当前目录名)
- **可见性**: public(默认) / private

如果用户没明说,直接用默认值,不需要问。

### 3. 整理面向开源读者的 README

用户要求开源项目或完善 README 时，先检查项目真实功能和完整使用流程，再整理结构清晰、易读、美观的 README：说明项目解决的问题、安装配置、使用示例、完整工作流程、限制和协议。以完整工作流程串起功能介绍，使用有层次的标题、适量表格和合理留白，做出赏心悦目的页面；具体内容以项目实际能力为准。

- README 应有与项目功能和使用流程对应的视觉内容，不只放文字或徽章：可用醒目的顶部主视觉引出项目，再在关键功能和步骤附近配置多张有说明的图片，数量和版式按项目内容与用户要求调整。
- 对有视觉成品、界面或操作过程的项目，优先采用实际运行截图或真实成品图片，配简短说明，覆盖主要流程；不使用未经验证的截图或杜撰效果。
- 缺少适合截图的界面时，可制作准确的流程图、架构图或示意图，并明确标为示意，不能冒充真实截图。图片放入仓库内，README 使用相对路径引用。
- 图片、截图和说明不得包含令牌、凭据、个人隐私或其他不应公开的信息。逐张打开检查画面、文字和对应关系，检查 README 中引用可用。
- 在实际可行的环境中预览 README 的整体排版和图片，检查文字清晰度、图片与说明的对应关系及窄屏可读性；区分已完成的验证与未经验证的效果。用户明确指定范围时遵从当次要求。

### 4. 分析 diff 并生成 commit message

执行 `git diff --cached` 和 `git diff` 看所有未暂存+已暂存的变更,生成符合 [Conventional Commits](https://www.conventionalcommits.org/) 规范的 commit message:

格式: `<type>(<scope>): <subject>`,例如:

- `feat: add user login endpoint`
- `fix(api): handle null pointer in token validator`
- `docs: update README with installation steps`
- `chore: bump dependencies`
- `refactor(utils): extract date formatting helper`

如果变更**只是**添加 License,用 `chore: add MIT License`。

### 5. 把 commit message 展示给用户确认

在执行 push 前,**必须**用 1-2 句话展示将要 commit 的内容,等用户确认(或用户说"直接推"、"go"等明确指令)。

### 6. 执行推送

```bash
bash ~/.codex/skills/github-push/scripts/push.sh "<生成的 commit message>" --public
```

(或 `--private` / `--repo <name>` 根据用户要求)

### 7. 报告结果

成功:

```
✅ 推送成功
  仓库:   https://github.com/<user>/<repo>
  分支:   main
  Commit: <hash> <message>
  License: MIT (已添加)
```

失败: 透传脚本错误,提示用户怎么修复(参见 [references/workflow.md](references/workflow.md) 的故障排查章节)。

### 8. 首次推送的提醒

如果这是该仓库**首次推送到 GitHub**,且脚本自动创建了仓库 + 添加了 License,在最后给一条提醒:

```
💡 提示: 这是首次推送。脚本自动创建了远端仓库并添加了 MIT License。
   - 在 GitHub 仓库页面 → About 右侧齿轮 → "Use MIT License" 可被自动识别
   - 如果你想换 License 类型(Apache 2.0 / GPL-3.0),告诉我
```

## 安全设计

1. **Token 不进 git**: 存储在 `~/.codex/skills/github-push/.github_token`,**永远**不进入项目目录、commit、README。
2. **Token 权限最小化**: 建议用户在 GitHub 上生成 token 时只勾选 `repo`(完全控制私有仓库)即可,不要勾选 `admin:org` / `delete_repo` / `workflow` 等高危权限。
3. **脚本幂等**: 远端仓库已存在就跳过创建;LICENSE 已存在就跳过添加;origin 已配置正确就跳过重设。
4. **支持 dry-run**: `--dry-run` 只打印动作,适合第一次在新仓库试运行。

## 边界情况

| 情况 | 处理 |
|------|------|
| 当前不是 git 仓库 | 提示用户 `git init`,等确认 |
| `git config user.name/email` 未设置 | 阻止 commit,提示设置 |
| Token 文件不存在 | 报错,提示重新写入 |
| Token 无效 / 过期 | GitHub API 返回 401,透传错误并提示轮换 |
| 远端仓库已存在但 origin 指向别处 | 用 GitHub API 验证的 URL 覆盖 origin |
| 远端有本地没有的 commit | `git push` 会失败,提示用户 `git pull --rebase` 或 `git push --force`(后者需用户明确同意) |
| LICENSE 已存在(LICENSE.md / LICENSE.txt) | 跳过添加,不覆盖 |
| 用户说"强制覆盖" | 脚本不支持强推；取得明确同意后另行审查并手动处理 |
| commit message 含未转义引号 | 用双引号包裹,内部 `\` `\"` 转义,或建议用单引号 |

## 不适用场景(请改用其他方式)

- ❌ 想推送到 Gitee / GitLab / Bitbucket: token 和 API endpoint 都不一样,需要单独的 skill
- ❌ 已经有大量 commit 历史的旧仓库首次 push:脚本会失败在 fast-forward 检查,需要 `git pull --rebase` 手动处理
- ❌ 想创建 Pull Request / Issue / Release:超出本 skill 范围
- ❌ 推送二进制大文件(LFS):需要在仓库里先 `git lfs track`

## Resources

- `scripts/push.sh` — 主推送脚本(参数解析 + 6 步执行)
- `scripts/ensure_license.sh` — MIT License 文件生成器
- `references/workflow.md` — 详细工作流 + 故障排查 + 常见错误码对照表
