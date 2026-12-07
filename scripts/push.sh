#!/usr/bin/env bash
# push.sh - 一键把本地 git 仓库推送到 GitHub
# 用法:
#   bash push.sh "<commit_message>" [--public|--private] [--repo <name>]
#
# 参数:
#   <commit_message>   必填,本次提交的 commit 信息(由调用方/LLM 生成)
#   --public           远端仓库为 public(默认)
#   --private          远端仓库为 private
#   --repo <name>      远端仓库名(默认用当前目录名)
#   --no-license       跳过 MIT License 自动添加
#   --dry-run          只打印将要执行的命令,不做实际修改
#
# 退出码:
#   0  成功
#   1  参数错误 / 不在 git 仓库 / token 读取失败
#   2  GitHub API 调用失败
#   3  git 命令失败

set -euo pipefail

# ---------- 解析参数 ----------
COMMIT_MSG=""
VISIBILITY="public"
REPO_NAME=""
ADD_LICENSE=1
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --public)   VISIBILITY="public"; shift ;;
    --private)  VISIBILITY="private"; shift ;;
    --repo)     REPO_NAME="$2"; shift 2 ;;
    --no-license) ADD_LICENSE=0; shift ;;
    --dry-run)  DRY_RUN=1; shift ;;
    -h|--help)
      sed -n '2,15p' "$0"
      exit 0
      ;;
    --*) echo "未知参数: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$COMMIT_MSG" ]]; then
        COMMIT_MSG="$1"
      else
        echo "多余的位置参数: $1" >&2; exit 1
      fi
      shift ;;
  esac
done

if [[ -z "$COMMIT_MSG" ]]; then
  echo "错误: 必须提供 commit message 作为第一个参数" >&2
  echo "用法: bash push.sh \"feat: add login page\" [--public|--private] [--repo <name>]" >&2
  exit 1
fi

# ---------- 读取 token ----------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"
TOKEN_FILE="$SKILL_DIR/.github_token"

if [[ ! -f "$TOKEN_FILE" ]]; then
  echo "错误: 找不到 token 文件 $TOKEN_FILE" >&2
  echo "请把你的 GitHub PAT 写入此文件(单行),然后 chmod 600" >&2
  exit 1
fi

GITHUB_TOKEN="$(tr -d '[:space:]' < "$TOKEN_FILE")"
if [[ -z "$GITHUB_TOKEN" ]]; then
  echo "错误: token 文件为空" >&2; exit 1
fi

# ---------- 校验 git 仓库 ----------
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "错误: 当前目录不是 git 仓库,请先 cd 到项目目录或执行 git init" >&2
  exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

# 默认仓库名 = 当前目录名
if [[ -z "$REPO_NAME" ]]; then
  REPO_NAME="$(basename "$REPO_ROOT")"
fi

# ---------- 检测 git user 配置 ----------
if ! git config user.name >/dev/null 2>&1 || ! git config user.email >/dev/null 2>&1; then
  echo "警告: 未配置 git user.name / user.email,commit 会失败" >&2
  echo "  请先执行: git config user.name \"Your Name\" && git config user.email \"you@example.com\"" >&2
  exit 1
fi

# ---------- 取得 GitHub 用户名 ----------
echo "[1/6] 查询 GitHub 账户信息..."
GH_USER_JSON="$(curl -fsS -H "Authorization: Bearer $GITHUB_TOKEN" \
                     -H "Accept: application/vnd.github+json" \
                     -H "X-GitHub-Api-Version: 2022-11-28" \
                     https://api.github.com/user)"
GH_USER="$(echo "$GH_USER_JSON" | python3 -c "import json,sys; print(json.load(sys.stdin)['login'])" 2>/dev/null || echo "")"
if [[ -z "$GH_USER" ]]; then
  echo "错误: 无法从 GitHub API 取得 username,请检查 token 是否有效" >&2
  echo "原始响应: $GH_USER_JSON" >&2
  exit 2
fi
echo "  ✓ 用户: $GH_USER"

# ---------- 检测远端仓库是否存在 ----------
REMOTE_URL="https://github.com/$GH_USER/$REPO_NAME.git"
echo "[2/6] 检测远端仓库 $GH_USER/$REPO_NAME ..."
HTTP_CODE="$(curl -s -o /dev/null -w "%{http_code}" \
                -H "Authorization: Bearer $GITHUB_TOKEN" \
                -H "Accept: application/vnd.github+json" \
                "https://api.github.com/repos/$GH_USER/$REPO_NAME")"

if [[ "$HTTP_CODE" == "200" ]]; then
  echo "  ✓ 远端仓库已存在"
elif [[ "$HTTP_CODE" == "404" ]]; then
  echo "  → 远端仓库不存在,准备创建($VISIBILITY)..."
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [dry-run] POST https://api.github.com/user/repos name=$REPO_NAME visibility=$VISIBILITY"
  else
    CREATE_JSON="$(curl -fsS -X POST \
      -H "Authorization: Bearer $GITHUB_TOKEN" \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      -d "$(python3 -c 'import json,sys; print(json.dumps({"name":sys.argv[1], "private":sys.argv[2] == "private", "auto_init":False}))' "$REPO_NAME" "$VISIBILITY")" \
      https://api.github.com/user/repos)"
    echo "  ✓ 仓库已创建: $(echo "$CREATE_JSON" | python3 -c "import json,sys; print(json.load(sys.stdin)['html_url'])" 2>/dev/null || echo "$REMOTE_URL")"
  fi
else
  echo "错误: 查询远端仓库失败 HTTP $HTTP_CODE" >&2
  exit 2
fi

# ---------- 配置 origin 远端 ----------
echo "[3/6] 配置 origin 远端..."
if git remote get-url origin >/dev/null 2>&1; then
  EXISTING="$(git remote get-url origin)"
  if [[ "$EXISTING" != "$REMOTE_URL" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "  [dry-run] git remote set-url origin $REMOTE_URL  (当前: $EXISTING)"
    else
      git remote set-url origin "$REMOTE_URL"
      echo "  ✓ 已更新 origin: $EXISTING -> $REMOTE_URL"
    fi
  else
    echo "  ✓ origin 已正确指向 $REMOTE_URL"
  fi
else
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [dry-run] git remote add origin $REMOTE_URL"
  else
    git remote add origin "$REMOTE_URL"
    echo "  ✓ 已添加 origin: $REMOTE_URL"
  fi
fi

# ---------- MIT License 自动添加 ----------
if [[ "$ADD_LICENSE" -eq 1 ]]; then
  echo "[4/6] 检查 LICENSE 文件..."
  HAS_LICENSE=0
  for f in LICENSE LICENSE.md LICENSE.txt; do
    if [[ -f "$REPO_ROOT/$f" ]]; then HAS_LICENSE=1; echo "  ✓ 已存在 $f,跳过"; break; fi
  done
  if [[ "$HAS_LICENSE" -eq 0 ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "  [dry-run] bash $SCRIPT_DIR/ensure_license.sh $REPO_ROOT"
    else
      YEAR="$(date +%Y)"
      bash "$SCRIPT_DIR/ensure_license.sh" "$REPO_ROOT" "$YEAR" "$GH_USER"
      echo "  ✓ 已添加 MIT License"
    fi
  fi
else
  echo "[4/6] 跳过 License 检查(--no-license)"
fi

# ---------- git add + commit ----------
echo "[5/6] 暂存并提交..."
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "  [dry-run] git add -A"
  echo "  [dry-run] git commit -m \"$COMMIT_MSG\""
else
  git add -A
  if git diff --cached --quiet; then
    echo "  → 工作区无新变更,跳过 commit(将直接 push 已有提交)"
  else
    git commit -m "$COMMIT_MSG"
    echo "  ✓ commit 完成"
  fi
fi

# ---------- git push ----------
echo "[6/6] 推送到 origin..."
BRANCH="$(git symbolic-ref --short HEAD 2>/dev/null || echo main)"

# 用 inline credential helper 把 token 临时传给 git,避免 token 写进 .git/config
# 也避免 GitHub 2021-08 后不再支持的 HTTPS basic auth
GIT_PUSH_CMD=(git -c credential.helper= -c credential.helper='!f() { echo username=x-access-token; echo password='"$GITHUB_TOKEN"'; }; f' push -u origin "$BRANCH")

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "  [dry-run] git push -u origin $BRANCH (凭据已隐藏)"
else
  if "${GIT_PUSH_CMD[@]}"; then
    echo ""
    echo "✅ 推送成功: https://github.com/$GH_USER/$REPO_NAME"
  else
    echo "错误: git push 失败(可能是 token 权限不足 / 仓库已存在但远端历史不兼容)" >&2
    echo "  尝试 1: 检查远端是否有冲突提交 -> git pull --rebase origin $BRANCH" >&2
    echo "  尝试 2: 强制覆盖(慎用)         -> git push -u origin $BRANCH --force" >&2
    exit 3
  fi
fi
