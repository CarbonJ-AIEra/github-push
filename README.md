<div align="center">

# GitHub Push

**让 AI 帮你整理项目，把好作品分享出去。**

[快速开始](#快速开始) · [工作流程](#工作流程) · [使用示例](#使用示例) · [参数说明](#参数说明) · [使用前须知](#使用前须知)

![MIT License](https://img.shields.io/badge/License-MIT-4b8060?style=flat-square) ![Agent Skill](https://img.shields.io/badge/Agent-Skill-766ba0?style=flat-square)

</div>

![GitHub Push 功能示意：从 AI 项目到 GitHub 分享](assets/hero.svg)

## 从好想法，到一个可以分享的项目

你用 AI 做出了一个网页、工具或 Skill，想把它分享给更多人，却发现还要整理文件、创建仓库、写项目介绍、选择开源协议……这些步骤容易让人卡在最后一公里。

**GitHub Push** 是给 Codex 等 AI 助手使用的 Skill。你用自然语言说明想发布什么，助手帮你检查项目、准备内容，再在确认后推送到 GitHub。第一次使用需要安装 Skill 并配置 GitHub 授权。

## 它能帮你做什么？

![两项功能示意：项目推送与 README 整理](assets/two-outcomes.svg)

### 01 · 把项目推到 GitHub

检查本地变更，拟定提交说明；目标仓库不存在时按需创建，支持选择**公开或私有**。如果项目没有协议，可以按需添加 MIT。确认后提交并推送当前分支。

### 02 · 让别人看懂你的作品

根据项目实际能力，整理一份结构清楚的 README，介绍它解决什么问题、如何安装和使用，并按需加入真实截图或标注清楚的示意图。

> README 内容由 AI 助手结合项目整理；配图和最终内容需要按项目实际情况检查。

## 工作流程

![GitHub Push 检查、确认、准备和推送的流程示意](assets/workflow.svg)

1. **检查**：查看 Git 状态和项目变更，确认要分享的内容。
2. **准备**：整理 README 和协议；AI 拟定提交说明供你确认。
3. **建仓**：需要时创建公开或私有 GitHub 仓库。
4. **推送**：提交并推送当前分支，返回项目地址。

流程图为功能示意；具体操作取决于仓库状态、权限和你的选择。

## 使用示例

> 帮我把这个项目整理好，写一份有图片、结构清楚的 README，加上 MIT 协议，然后开源到我的 GitHub。

也可以说：“帮我把项目推到 GitHub，创建一个**私有仓库**。”助手会先检查并展示准备提交的内容，确认后执行。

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
├── assets/                  # 项目配图与流程示意
└── LICENSE
```

## License

[MIT](LICENSE) © CarbonJ-AIEra
