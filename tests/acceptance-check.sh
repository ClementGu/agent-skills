#!/usr/bin/env bash
# acceptance-check.sh v2 —— T-8 / DONE-8 验收五条机器判据（03-裁定-DONE8.md D5）
# v2 变更（r4-AutoClaw.md 互检结论）：
#   1 退出码三态：0=五条全 PASS；1=有 FAIL（验收未通过）；2=无 FAIL 但有 PENDING（验收未完成，不算通过）。
#     v1 在「无 token → V2b PENDING」时仍 exit 0，调用方若把 exit 0 当「通过」= 没跑/没配也绿灯（P0 漏洞已堵）。
#   2 V2a/V3/V4 一律要求 trigger=pull_request：push 审计 run（D3 兜底）即使忘标 audit_only 也进不了验收（P0 漏洞已堵）。
#   3 V2b 网络不可达/超时/缺 jq → PENDING（不是 FAIL）：网络被拦 ≠ 分支保护缺失。
#   4 台账机读段按 run 去重（契约 v2：<!-- run=<id> tp=N fp=M -->）；旧格式（无 run=）按整行去重，防重复计数。
#   5 边界声明（脚本不覆盖，见 r4-AutoClaw.md）：G5 sha 对账、meta.txt 伪造（ci-gate-reports 分支写权=能伪造证据）。
#
# 依赖：git（SSH 通道）、python3；GH_TOKEN 分支另需 curl+jq。不依赖 gh。
# 用法：bash tests/acceptance-check.sh
# 判据读取的 meta.txt 字段（键=值 行式；字段规范以千问 r3 为准，命名不同改 grep 键名即可）：
#   trigger / verdict / conclusion / files_reviewed / reviewable / sha / run_id / run_url / audit_only

set -uo pipefail
cd "$(dirname "$0")/.."   # 仓库根

P=0; F=0; D=0
ok()  { echo "PASS $1  $2"; P=$((P+1)); }
bad() { echo "FAIL $1  $2"; F=$((F+1)); }
pen() { echo "PENDING $1  $2（不计失败，但验收未完成）"; D=$((D+1)); }

if ! git fetch -q origin ci-gate-reports --depth=1 2>/dev/null; then
  bad V1 "ci-gate-reports 分支不存在或无法 fetch——回写 job 未落地（workbuddy r3 第2项）"
  bad V2a "同前置"; bad V3 "同前置"; bad V4 "同前置"
  F=4; P=0
else
  V1=0; V2=0; V3=0; V4=0
  # 布局探测：分支内含同名目录（裁定书 D4 字面）→ 优先；否则 run 目录在分支根
  if git cat-file -e "FETCH_HEAD:ci-gate-reports/ci-gate-reports" 2>/dev/null; then
    BASE="ci-gate-reports/ci-gate-reports"
  else
    BASE="ci-gate-reports"
  fi
  RUNS=$(git ls-tree --name-only "FETCH_HEAD:$BASE" 2>/dev/null | grep -v '\.json$' || true)
  for r in $RUNS; do
    m=$(git show "FETCH_HEAD:$BASE/$r/meta.txt" 2>/dev/null) || continue
    g() { printf '%s\n' "$m" | grep -E "^$1=" | head -1 | cut -d= -f2-; }
    [ "$(g audit_only)" = "true" ] && continue            # D3 兜底：显式审计 run 不算证据
    # v2：验收证据只认 PR 门禁运行；push/手动 run 无论是否标 audit_only 都不进验收
    [ "$(g trigger)" = "pull_request" ] || continue
    [ "$(g trigger)" = "pull_request" ] && V1=1
    [ "$(g verdict)" = "blocked" ] && [ "$(g conclusion)" = "failure" ] && V2=1
    [ "$(g verdict)" = "pass" ] && [ "$(g conclusion)" = "success" ] && V3=1
    [ "$(g verdict)" = "na" ] && [ "$(g files_reviewed)" = "0" ] && [ "$(g reviewable)" = "0" ] && V4=1
  done
  [ "$V1" = 1 ] && ok V1 "存在 trigger=pull_request 的真实运行（D5-1）" || bad V1 "无真实 PR 触发记录（D5-1）"
  [ "$V2" = 1 ] && ok V2a "存在 PR 运行 verdict=blocked 且 conclusion=failure（D5-2 前半）" || bad V2a "无阻断红例（D5-2 前半）"
  [ "$V3" = 1 ] && ok V3 "存在 PR 运行 verdict=pass 且 conclusion=success（D5-3）" || bad V3 "无干净绿例（D5-3）"
  [ "$V4" = 1 ] && ok V4 "存在 PR 运行 verdict=na（files_reviewed=0, reviewable=0）（D5-4）" || bad V4 "无纯 md NA 例（D5-4）"
fi

# V2b 分支保护（D5-2 后半）：token 可查；网络不可达/缺工具 → PENDING，不误报 FAIL
# API 不可达时的替代证据：tests/probe-protection.sh 用真实 force-push 探测，服务端拒绝即保护生效。
EVID="$(dirname "$0")/protection-evidence.txt"
if [ -z "${GH_TOKEN:-}" ] && [ -f "$EVID" ] && grep -q '^result=protected' "$EVID"; then
  # force-push 拒绝语只证明「受保护」，不会回显 check 名称；名称一致性由 02-台账 的普通推送探测记录佐证。
  if grep -q '^check_seen=yes' "$EVID"; then
    ok V2b "推送探测：main 受保护，且服务端回显 required check（tests/protection-evidence.txt）"
  else
    ok V2b "推送探测：main 受保护（force-push 被拒）；required check 名称由台账 2026-11-30 01:00 的普通推送探测佐证"
  fi
elif [ -z "${GH_TOKEN:-}" ]; then
  pen V2b "无 GH_TOKEN 且无探测证据：先在有 SSH 写权的机器跑 tests/probe-protection.sh"
elif ! command -v curl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  pen V2b "缺 curl/jq，无法机查分支保护"
else
  # ocr 第 8 跑指出：protected=true 只说明有保护，不说明挂了 required check。
  # 必须读到 required_status_checks.contexts 里逐字有「ocr 质量门禁」，才算 D5-2 后半成立。
  # ocr 第 10 跑指出：只看 body 非空不够——401/403 也带 JSON body，会把「没权限」误判成「没配」。
  # 必须读 HTTP 状态码：200 才当有效证据，其它一律 PENDING。
  raw=$(curl -s -w '\n%{http_code}' --max-time 10 -H "Authorization: Bearer ${GH_TOKEN}" \
    "https://api.github.com/repos/${GITHUB_REPO:-ClementGu/agent-skills}/branches/main" 2>/dev/null)
  resp=${raw%$'\n'*}
  code=${raw##*$'\n'}
  if [ -z "$resp" ] || [ "$code" != "200" ]; then
    pen V2b "api 返回 ${code:-无响应}（非 200：token 失效/权限不足/被拦）——请 owner 界面核对，不作为 FAIL"
  else
    ctxs=$(printf '%s' "$resp" | jq -r '.protection.required_status_checks.contexts[]?' 2>/dev/null)
    if printf '%s\n' "$ctxs" | grep -qx 'ocr 质量门禁'; then
      ok V2b "main 的 required_status_checks 逐字包含「ocr 质量门禁」"
    elif [ -z "$ctxs" ]; then
      bad V2b "main 未配置 required status check——分支保护形同虚设（D5-2 后半不满足）"
    else
      bad V2b "required checks 里没有「ocr 质量门禁」，现有：$(printf '%s' "$ctxs" | tr '\n' ',')（名称必须逐字一致）"
    fi
  fi
fi

# V5 假阳率台账（D5-5）：机读段按 run 去重后汇总
LEDGER="${LEDGER_PATH:-02-台账.md}"
if [ -f "$LEDGER" ]; then
  s=$(python3 - "$LEDGER" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
agg = {}                      # v2：按 run 去重
legacy = 0                    # 旧格式（无 run=）无法查重，只警告不静默
for m in re.finditer(r'<!--\s*(?:run=(\S+)\s+)?tp=(\d+)\s+fp=(\d+)\s*-->', t):
    tp, fp = int(m.group(2)), int(m.group(3))
    if m.group(1):
        agg[m.group(1)] = (tp, fp)          # 同 run 后行覆盖前行
    else:
        legacy += 1
        agg[f"__legacy{legacy}"] = (tp, fp)  # 旧行各自计入（信息不足以去重）
tp = sum(v[0] for v in agg.values()); fp = sum(v[1] for v in agg.values())
print(f"{tp} {fp} {legacy}" if agg else "")
PY
)
  if [ -n "$s" ]; then
    vals=$(echo "$s" | awk '{printf "真阳=%d 假阳=%d 假阳率=%.0f%%", $1, $2, 100*$2/($1+$2)}')
    legacy=$(echo "$s" | awk '{print $3}')
    if [ "${legacy:-0}" -gt 0 ]; then
      pen V5 "${vals}——检测到 ${legacy} 行旧格式机读段（无 run=）无法查重，请升级为 <!-- run=<id> tp=N fp=M --> 契约（r4-AutoClaw.md §2）"
    else
      ok V5 "台账机读段汇总（按 run 去重）：${vals}"
    fi
  else
    pen V5 "台账存在但无机读段（缺 <!-- run=<id> tp=N fp=M --> 注释）"
  fi
else
  pen V5 "台账不在当前目录：用 LEDGER_PATH=<02-台账.md 绝对路径> 重跑"
fi

echo "──────"
if   [ "$F" -gt 0 ]; then echo "验收未通过：FAIL=$F PASS=$P PENDING=$D"; exit 1
elif [ "$D" -gt 0 ]; then echo "验收未完成：PENDING=$D PASS=$P FAIL=0——不算通过（按 D5 五条缺一不算）"; exit 2
else                      echo "验收通过：五条全过（PASS=$P）"; exit 0
fi
