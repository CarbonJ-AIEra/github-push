<div align="center">

# GitHub Push

**让 AI 帮你整理提交，把本地项目推上 GitHub。**

一个面向 Codex 等支持 Agent Skills 的助手技能：检查仓库、拟定提交说明、按需创建 GitHub 仓库和添加 MIT 协议，再执行推送。

[快速开始](#快速开始) · [工作流程](#工作流程) · [参数说明](#参数说明) · [使用前须知](#使用前须知)

![MIT License](https://img.shields.io/badge/license-MIT-276749) ![Shell](https://img.shields.io/badge/shell-bash-2f855a) ![Agent Skill](https://img.shields.io/badge/Agent-Skill-1f5541)

</div>

![GitHub Push 从检查到推送的流程示意图](assets/workflow.svg)

## 能帮你做什么

| 你想完成的事 | Skill 的处理方式 |
| --- | --- |
| 看看本地改了什么 | 检查 Git 状态和差异，由 AI 拟定提交说明 |
| 第一次推送项目 | 远端不存在时，在当前认证用户下创建仓库 |
| 补充开源协议 | 未找到 LICENSE 时添加 MIT 协议，也可跳过 |
| 确认后推送 | 展示提交内容并等待确认，再提交和推送当前分支 |

## 快速开始

### 1. 安装 Skill

需要 Git、Bash、curl、Python 3 和一个 GitHub 个人访问令牌。克隆后将仓库复制到 Codex 的技能目录；若目标已存在，请先检查并备份，避免覆盖已有配置。

```bash
git clone https://github.com/CarbonJ-AIEra/github-push.git
mkdir -p ~/.codex/skills
cp -R github-push ~/.codex/skills/github-push
```

重新加载技能后，在你的 Git 项目目录中对助手说：

> 帮我把这个项目推到 GitHub，开源并添加 MIT 协议。

### 2. 配置令牌

在 [GitHub 设置](https://github.com/settings/tokens)创建有目标仓库访问和创建权限的令牌。按需配置最小权限；不要将令牌提交到 Git、发给他人或放进截图。

```bash
cd ~/.codex/skills/github-push
read -rs "?GitHub token: " token; echo
printf '%s\n' "$token" > .github_token
unset token
chmod 600 .github_token
```

上例适用于 macOS 默认的 zsh；Bash 可使用 `read -rs -p 'GitHub token: ' token; echo`。令牌存放在 Skill 安装目录的 `.github_token`，该文件已被忽略。

### 3. 检查并确认

助手会先检查仓库和提交内容，并在推送前请你确认。也可以直接运行脚本，例如：

```bash
cd /path/to/your-project
bash ~/.codex/skills/github-push/scripts/push.sh "feat: add initial project" --dry-run
```

试运行会访问 GitHub API 查询账户和仓库，但不会创建仓库或修改 Git 状态；它不会输出令牌。去掉 `--dry-run` 才会执行。脚本本身不会生成提交说明，AI 助手负责分析和拟定。

## 工作流程

1. **检查**：读取 Git 状态和差异，确认当前项目及分支。
2. **确认**：AI 拟定提交说明，展示提交内容并等待用户同意。
3. **准备**：检查 GitHub 仓库；不存在时按指定可见性创建，并在缺少协议时添加 MIT。
4. **推送**：配置 `origin`、暂存全部变更、提交并推送当前分支。

流程图为功能示意；具体行为请以 [Skill 指令](SKILL.md) 和 [脚本](scripts/push.sh) 为准。

## 参数说明

| 参数 | 作用 |
| --- | --- |
| `"<commit_message>"` | 必填，提交说明 |
| `--public` / `--private` | 创建公开 / 私有仓库，默认公开；不修改已有仓库可见性 |
| `--repo <name>` | 指定当前 GitHub 用户下的仓库名，默认项目目录名 |
| `--no-license` | 不自动添加 MIT 协议 |
| `--dry-run` | 查询并预览操作，不执行写入 |

## 使用前须知

- 脚本会执行 `git add -A`，包含未跟踪文件和已有暂存内容。运行前请检查密钥、大文件和所有变更；不要在不希望全部提交的工作区直接运行。
- 脚本会将 `origin` 设置为当前令牌所属用户和指定仓库的 HTTPS 地址；已有不同的 `origin` 会被替换。请先检查远端。
- 创建仓库默认公开；私有项目请明确使用 `--private`。已有仓库不会因此改变可见性。
- 脚本只支持 GitHub，不处理 Git LFS 或 Pull Request。远端历史冲突时不会自动强推。
- 令牌通过临时 Git credential helper 传递，不写入远端 URL；请保护本机进程环境和日志。

更多示例与排错请查看 [详细工作流](references/workflow.md)。

## 项目结构

```text
github-push/
├── SKILL.md                 # Agent 工作指令
├── scripts/
│   ├── push.sh              # GitHub API 与 Git 推送
│   └── ensure_license.sh    # MIT 协议生成
├── references/workflow.md   # 工作流与排错
├── assets/workflow.svg      # 流程示意图
└── LICENSE
```

## License

[MIT](LICENSE) © CarbonJ-AIEra
