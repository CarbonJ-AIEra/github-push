#!/usr/bin/env bash
# ensure_license.sh - 在仓库根目录生成 MIT License
# 用法:
#   bash ensure_license.sh <repo_root> [year] [copyright_holder]
#
# 参数:
#   repo_root          必填,git 仓库根目录
#   year               可选,默认当前年份
#   copyright_holder   可选,默认从 git config user.name / GitHub username 取

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "用法: bash ensure_license.sh <repo_root> [year] [copyright_holder]" >&2
  exit 1
fi

REPO_ROOT="$1"
YEAR="${2:-$(date +%Y)}"
HOLDER="${3:-}"

if [[ -z "$HOLDER" ]]; then
  # 优先从 git config 读,再读 GITHUB_USER 环境变量,最后兜底为 "Anonymous"
  HOLDER="$(git -C "$REPO_ROOT" config user.name 2>/dev/null || true)"
  if [[ -z "$HOLDER" && -n "${GITHUB_USER:-}" ]]; then
    HOLDER="$GITHUB_USER"
  fi
  HOLDER="${HOLDER:-Anonymous}"
fi

LICENSE_FILE="$REPO_ROOT/LICENSE"

cat > "$LICENSE_FILE" <<EOF
MIT License

Copyright (c) $YEAR $HOLDER

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

echo "  → 写入 $LICENSE_FILE (Copyright (c) $YEAR $HOLDER)"
