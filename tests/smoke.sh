#!/usr/bin/env bash
# 用于验证 ocr 质量门禁的最小样本（非业务代码）
set -euo pipefail

greet() {
  local name="${1:-world}"
  printf 'hello, %s\n' "$name"
}

greet
