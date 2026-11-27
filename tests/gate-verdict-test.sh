#!/usr/bin/env bash
# gate-verdict-test.sh —— ocr 质量门禁判定层回归用例（DONE-8 裁定语义）
#
# 依据：代码门禁落地议题/03-裁定-DONE8.md
#   D1 三态（以 manifest.coverage.selected 为可审文件数分档）：
#     reviewable>0 且 files_reviewed=0 → exit 2 / UNKNOWN（D4 五值映射为 error）
#     reviewable=0（纯 md 改动）       → exit 0 / na（不红不绿，明确标记）
#   D2 截断：检出 review_limit_reached 且无阻断项 → exit 2 / degraded；
#     顺序 = 阻断(1) 在前、截断(2) 其次、COVERAGE 分档最后
#   D4 verdict 五值：pass / blocked / degraded / na / error
# 覆盖裁定书 §三.3 点名的三例（md-only、混改、截断），另加四例锁死裁定语义。
# 特性：无 key、无网络、秒级；测的是仓库真实判定层（从 quality-gate.sh 提取），非副本。
# 用例对「未实现裁定的判定层」应当 FAIL——这是特性不是缺陷（TDD：合入裁定改动后转绿）。

set -uo pipefail
cd "$(dirname "$0")/.."   # 仓库根

JUDGE=$(mktemp)
T=$(mktemp -d)
trap 'rm -f "$JUDGE"; rm -rf "$T"' EXIT

sed -n "/<<'PYCODE'/,/^PYCODE$/p" scripts/quality-gate.sh | sed '1d;$d' > "$JUDGE"
[ -s "$JUDGE" ] || { echo "FAIL: 无法从 scripts/quality-gate.sh 提取判定层"; exit 1; }

# ---------- 用例报表（结构字段与真实 ocr 输出一致） ----------
# 1 md-only（NA）：纯文档改动，ocr 可审文件=0（selected 空）
cat > "$T/md-only.json" <<'EOF'
{"status":"complete","summary":{"files_reviewed":0,"total_tokens":100},"comments":[],
 "manifest":{"coverage":{"selected":[]}}}
EOF
# 2 混改漏审（UNKNOWN→error）：有 2 个可审文件，但一个都没审成却报 complete
cat > "$T/mixed-missed.json" <<'EOF'
{"status":"complete","summary":{"files_reviewed":0,"total_tokens":150},"comments":[],
 "manifest":{"coverage":{"selected":["a.sh","b.yml"]}}}
EOF
# 3 截断（degraded）：审了 3 个、无发现，warnings 明示预算截断
cat > "$T/truncated.json" <<'EOF'
{"status":"complete","summary":{"files_reviewed":3,"total_tokens":350000},"comments":[],
 "warnings":[{"type":"review_limit_reached","message":"reached the aggregate token budget before finishing"}],
 "manifest":{"coverage":{"selected":["a.sh","b.yml","c.py"]}}}
EOF
# 4 截断+阻断：阻断优先于截断（裁定书 D2 顺序硬约束）
cat > "$T/truncated-blocked.json" <<'EOF'
{"status":"complete","summary":{"files_reviewed":3,"total_tokens":350000},
 "comments":[{"severity":"high","path":"a.sh","start_line":9,"content":"planted"}],
 "warnings":[{"type":"review_limit_reached","message":"budget"}],
 "manifest":{"coverage":{"selected":["a.sh","b.yml","c.py"]}}}
EOF
# 5 干净审完（pass）：防截断判定误伤正常通过路径
cat > "$T/clean.json" <<'EOF'
{"status":"complete","summary":{"files_reviewed":2,"total_tokens":200},"comments":[],
 "manifest":{"coverage":{"selected":["a.sh","b.yml"]}}}
EOF
# 6 无产出（error）：结果文件不存在（不另造文件，直接传不存在路径）
# 7 有阻断（blocked）
cat > "$T/blocked.json" <<'EOF'
{"status":"complete","summary":{"files_reviewed":1,"total_tokens":100},
 "comments":[{"severity":"critical","path":"a.sh","start_line":1,"content":"x"}],
 "manifest":{"coverage":{"selected":["a.sh"]}}}
EOF

FAIL=0
check() { # <名> <报表路径> <期望rc> <期望verdict>
  local name="$1" file="$2" erc="$3" ev="$4" out rc verdict
  rc=0; out=$(python3 "$JUDGE" "$file" critical,high 0 2>&1) || rc=$?
  verdict=$(printf '%s\n' "$out" | grep -o 'verdict=[a-z-]*' | head -1 | cut -d= -f2 || true)
  if [ "$rc" = "$erc" ] && [ "$verdict" = "$ev" ]; then
    echo "PASS $name (rc=$rc verdict=$verdict)"
  else
    echo "FAIL $name: 期望 rc=$erc verdict=$ev，实测 rc=$rc verdict=${verdict:-<none>}"
    FAIL=1
  fi
}

check "md-only(NA)"           "$T/md-only.json"           0 na
check "mixed-missed(UNKNOWN)" "$T/mixed-missed.json"      2 error
check "truncated(degraded)"   "$T/truncated.json"         2 degraded
check "truncated+blocked"     "$T/truncated-blocked.json" 1 blocked
check "clean(pass)"           "$T/clean.json"             0 pass
check "no-report(error)"      "$T/no-such-file.json"      2 error
check "blocked"               "$T/blocked.json"           1 blocked

if [ "$FAIL" -ne 0 ]; then
  echo "── 回归用例未全过：判定层与 DONE-8 裁定语义不一致（见上 FAIL 行；若裁定改动尚未合入属预期）"
  exit 1
fi
echo "── 全部 7 例通过：判定层符合 DONE-8（D1 三态 / D2 degraded / D4 五值）"
