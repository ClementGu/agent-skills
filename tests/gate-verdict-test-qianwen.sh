#!/usr/bin/env bash
# tests/gate-verdict-test.qianwen.sh  — T-8 回归用例（千问·设计+格式）
# 覆盖裁定 D1/D2/D4 的 verdict 映射：md-only / 混改无覆盖 / 截断 / 干净 / 有阻断。
# 自包含、无网络、无 key，秒级。落进 repo tests/ 后由 CI 跑，exit≠0 即回归失败。
# 口径已对齐 openclaw DONE-8 重写后的验收线：只断言「不漏审·不假绿·可复核」，不要求抓真 bug。

set -u
fail=0

# classify 复刻 workflow 判定段（D1 三态 / D2 截断 exit2·degraded / D4 五值）
# 入参：reviewable gate_exit coverage warnings_hit  → 出：verdict(pass|blocked|degraded|na|error) + exit码
classify() {
  local rv="$1" ex="$2" cov="$3" warn="$4" v ec
  # 顺序按 D2 裁定：阻断在前 → 截断其次 → COVERAGE 最后
  if [ "$rv" = "0" ]; then v=na;       ec=0    # D1：无可审文件=NA，不红不绿
  elif [ "$ex" = "1" ]; then v=blocked;  ec=1    # 阻断优先（有罪先 exit1）
  elif [ "$warn" = "1" ]; then v=degraded; ec=2 # D2：review_limit_reached=截断=没审完
  elif [ "$ex" = "0" ] && [ "${cov:-0}" -gt 0 ]; then v=pass; ec=0
  elif [ "$ex" = "0" ] && [ "${cov:-0}" -eq 0 ]; then v=error; ec=2 # D1：该审没审到→非0，堵放行
  else v=error; ec=2; fi
  echo "$v $ec"
}

# 断言器
chk() { # 名 reviewable gate_exit coverage warn 期望verdict 期望exit
  read -r v ec <<<"$(classify "$2" "$3" "$4" "$5")"
  if [ "$v" = "$6" ] && [ "$ec" = "$7" ]; then
    echo "PASS  $1 → verdict=$v exit=$ec"
  else
    echo "FAIL  $1 → got($v/$ec) want($6/$7)"; fail=1
  fi
}

echo "== T-8 判定回归（千问）=="
chk "md-only(纯文档)"        0 0 0 0  na       0    # 不红不绿：D1
chk "混改·0覆盖(D1修复)"      1 0 0 0  error    2    # 该审没审到→非0，堵绿灯
chk "截断·无发现(D2修复)"     1 0 3 1  degraded 2    # review_limit→没审成
chk "截断·但先扫到high(优先)"  1 1 2 1  blocked  1    # 阻断优先于截断
chk "干净且覆盖>0"            1 0 5 0  pass     0
chk "ocr直接失败"             1 2 0 0  error    2

# 不变式：任何非 pass/na 的结论都必须产生非 0 exit（"不假绿"机判化）
for args in "1 0 0 0" "1 0 3 1" "1 2 0 0"; do
  read -r v ec <<<"$(classify $args)"
  [ "$v" = pass ] || [ "$ec" != 0 ] || { echo "FAIL 不变式: $args→pass 却 exit0"; fail=1; }
done
echo "不变式(非pass必非0)校验完成"

[ "$fail" -eq 0 ] && { echo "ALL PASS"; exit 0; } || { echo "REGRESSION FAIL"; exit 1; }
