#!/usr/bin/env bash
# acceptance-check.sh —— T-8 / DONE-8 验收五条机器判据（03-裁定-DONE8.md D5）
#
# 依赖：git（SSH 通道，r1-千问.md L13 已实测）、jq（仅 GH_TOKEN 分支用）、python3；不依赖 gh 与 api.github.com。
# 用法：bash tests/acceptance-check.sh
#   逐项输出 PASS/FAIL/PENDING；退出码 0=无 FAIL，1=有 FAIL。
# 判据读取的字段（meta.txt，键=值 行式；字段规范以千问 r3 交付为准，若有出入以其为准改判据）：
#   trigger / verdict / conclusion / files_reviewed / reviewable / sha / run_id / run_url / audit_only
# 布局兼容：裁定书 D4 字面路径=分支内含同名目录（FETCH_HEAD:ci-gate-reports/<run_id>/meta.txt）；
#   变体=run 目录在分支根。两者都支持。
# 台账机读段：每行尾 <!-- tp=真阳数 fp=假阳数 -->（V5 汇总依据；路径用 LEDGER_PATH 传入）。

set -uo pipefail
cd "$(dirname "$0")/.."   # 仓库根

P=0; F=0; D=0
ok()  { echo "PASS $1  $2"; P=$((P+1)); }
bad() { echo "FAIL $1  $2"; F=$((F+1)); }
pen() { echo "PENDING $1  $2（不计失败）"; D=$((D+1)); }

if ! git fetch -q origin ci-gate-reports --depth=1 2>/dev/null; then
  bad V1 "ci-gate-reports 分支不存在或无法 fetch——回写 job 未落地（workbuddy r3 第2项）"
  bad V2a "同前置"; bad V3 "同前置"; bad V4 "同前置"
  F=4; P=0
else
  V1=0; V2=0; V3=0; V4=0
  # 布局探测：优先裁定书字面（分支内含 ci-gate-reports/ 目录），回退分支根
  if git cat-file -e "FETCH_HEAD:ci-gate-reports/ci-gate-reports" 2>/dev/null; then
    BASE="ci-gate-reports/ci-gate-reports"
  else
    BASE="ci-gate-reports"
  fi
  RUNS=$(git ls-tree --name-only "FETCH_HEAD:$BASE" 2>/dev/null | grep -v '\.json$' || true)
  for r in $RUNS; do
    m=$(git show "FETCH_HEAD:$BASE/$r/meta.txt" 2>/dev/null) || continue
    g() { printf '%s\n' "$m" | grep -E "^$1=" | head -1 | cut -d= -f2-; }
    # D3 兜底：AUDIT_ONLY 运行不构成任何门禁验收证据
    [ "$(g audit_only)" = "true" ] && continue
    [ "$(g trigger)" = "pull_request" ] && V1=1
    [ "$(g verdict)" = "blocked" ] && [ "$(g conclusion)" = "failure" ] && V2=1
    [ "$(g verdict)" = "pass" ] && [ "$(g conclusion)" = "success" ] && V3=1
    [ "$(g verdict)" = "na" ] && [ "$(g files_reviewed)" = "0" ] && [ "$(g reviewable)" = "0" ] && V4=1
  done
  [ "$V1" = 1 ] && ok V1 "存在 trigger=pull_request 的真实运行（D5-1）" || bad V1 "无真实 PR 触发记录（D5-1）"
  [ "$V2" = 1 ] && ok V2a "存在 verdict=blocked 且 conclusion=failure 的运行（D5-2 前半）" || bad V2a "无阻断红例（D5-2 前半）"
  [ "$V3" = 1 ] && ok V3 "存在 verdict=pass 且 conclusion=success 的运行（D5-3）" || bad V3 "无干净绿例（D5-3）"
  [ "$V4" = 1 ] && ok V4 "存在 verdict=na（files_reviewed=0, reviewable=0）的运行（D5-4）" || bad V4 "无纯 md NA 例（D5-4）"
fi

# V2b 分支保护（D5-2 后半「不可合并」的服务端证明）：需 token 或 owner 界面代读
if [ -n "${GH_TOKEN:-}" ]; then
  prot=$(curl -s -H "Authorization: Bearer ${GH_TOKEN}" \
    "https://api.github.com/repos/${GITHUB_REPO:-ClementGu/agent-skills}/branches/main" \
    | jq -r '.protected // "error"' 2>/dev/null)
  [ "$prot" = "true" ] && ok V2b "branches/main protected=true（不可合并由服务端保证）" || bad V2b "protected=$prot（期望 true）"
else
  pen V2b "无 GH_TOKEN：owner 在 Settings→Branches 核对 main require check=「ocr 质量门禁」（名称逐字一致，见千问 r3）"
fi

# V5 假阳率台账（D5-5）：机读段存在且可汇总
LEDGER="${LEDGER_PATH:-02-台账.md}"
if [ -f "$LEDGER" ]; then
  s=$(python3 - "$LEDGER" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
pairs = [(int(a), int(b)) for a, b in re.findall(r'<!--\s*tp=(\d+)\s+fp=(\d+)\s*-->', t)]
tp = sum(p[0] for p in pairs); fp = sum(p[1] for p in pairs)
print(f"{tp} {fp}" if pairs else "")
PY
)
  if [ -n "$s" ]; then
    ok V5 "台账机读段汇总：$(echo "$s" | awk '{printf "真阳=%d 假阳=%d 假阳率=%.0f%%", $1, $2, 100*$2/($1+$2)}')"
  else
    pen V5 "台账存在但无机读段（缺 <!-- tp=N fp=M --> 注释）"
  fi
else
  pen V5 "台账不在当前目录：用 LEDGER_PATH=<02-台账.md 绝对路径> 重跑"
fi

echo "──────"
echo "验收汇总：PASS=$P FAIL=$F PENDING=$D"
[ "$F" -eq 0 ] && exit 0 || exit 1
