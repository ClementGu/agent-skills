#!/usr/bin/env bash
# probe-protection.sh —— 用真实推送探测 main 的保护状态（不需要 GitHub API）
# 原理：对受保护分支做 force-push，GitHub 会在 pre-receive 阶段拒绝并回一段 remote: 说明。
#       拒绝 = 保护生效；成功 = 没保护（此时会改动 main，脚本会立即用普通推送把原 sha 推回）。
# 产出：tests/protection-evidence.txt（机读，供 acceptance-check.sh 的 V2b 使用）
set -uo pipefail
cd "$(dirname "$0")/.."

OUT="tests/protection-evidence.txt"
CHECK_NAME="${CHECK_NAME:-ocr 质量门禁}"
BASE="${1:-main}"

git fetch -q origin "$BASE" || { echo "fetch $BASE 失败" >&2; exit 2; }
TIP=$(git rev-parse "origin/$BASE")
# 关键：探测提交必须「非快进」。挂在 TIP 上就是快进，管理员可被放行（实测踩过一次）。
# 挂在 TIP~1 上则必须 force 才能落到 main，受保护分支会直接拒绝，且不改变任何内容。
PARENT=$(git rev-parse "origin/$BASE~1" 2>/dev/null || git rev-parse "origin/$BASE")
PROBE=$(git commit-tree "$(git rev-parse "origin/$BASE^{tree}")" -p "$PARENT" -m "protection probe (non-ff)" 2>/dev/null)
[ -n "$PROBE" ] || { echo "建探测提交失败" >&2; exit 2; }

MSG=$(git push --force origin "$PROBE:refs/heads/$BASE" 2>&1)
RC=$?

TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
if [ "$RC" -ne 0 ]; then
  echo "result=protected" > "$OUT"
  echo "method=force-push-probe" >> "$OUT"
  echo "branch=$BASE" >> "$OUT"
  echo "expected_check=$CHECK_NAME" >> "$OUT"
  echo "ts=$TS" >> "$OUT"
  echo "--- 服务端原话 ---" >> "$OUT"
  printf "%s\n" "$MSG" | sed -n "s/^remote: *//p" | sed "/^$/d" >> "$OUT"
  if printf "%s" "$MSG" | grep -q "expected"; then
    echo "check_seen=yes" >> "$OUT"
  else
    echo "check_seen=no" >> "$OUT"
  fi
  echo "PROTECTED（已写入 $OUT）"
  sed -n "1,12p" "$OUT"
  exit 0
fi

# 没被拒：说明没保护，立刻把 main 推回原 sha
echo "WARN: $BASE 未被保护，force-push 成功了；正在回滚到 $TIP" >&2
git push --force origin "$TIP:refs/heads/$BASE" >/dev/null 2>&1 || echo "回滚失败，需要人工处理" >&2
echo "result=unprotected" > "$OUT"
echo "method=force-push-probe" >> "$OUT"
echo "ts=$TS" >> "$OUT"
exit 1

