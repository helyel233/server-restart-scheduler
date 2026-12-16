#!/bin/bash
# 时区换算与 cron 生成/反解自检 (需要 GNU date, 在 Linux 下运行: bash test.sh)
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$DIR/restart_scheduler.sh"

# 仅加载时间与计划相关函数，不执行主循环
eval "$(sed -n '/^bj_to_epoch()/,/^# ---------- 界面/p' "$SCRIPT" | sed '$d')"
eval "$(sed -n '/^TYPE_NAMES\[1\]=/,/^# ---------- 安装重启执行脚本/p' "$SCRIPT" | sed '$d')"
err() { echo "[ERR] $*" >&2; }

assert_eq() {
    if [ "$1" != "$2" ]; then
        echo "FAIL: $3" >&2
        echo "  expected: $2" >&2
        echo "  actual  : $1" >&2
        exit 1
    fi
}

assert_has() {
    if ! grep -Fq "$2" <<< "$1"; then
        echo "FAIL: $3 (missing: $2)" >&2
        echo "$1" >&2
        exit 1
    fi
}

# --- UTC 服务器场景: 北京时间 2026-12-17 04:50 (周四) = UTC 2026-12-16 20:50 (周三) ---
export TZ=UTC
FIRST_TIME="2026-12-17 04:50"

build_plan 1; assert_eq "$CRON_EXPR" "50 * * * *" "UTC hourly"
build_plan 2; assert_eq "$CRON_EXPR" "50 2-23/6 * * *" "UTC every 6h"
build_plan 3; assert_eq "$CRON_EXPR" "50 20 * * *" "UTC daily"
build_plan 4; assert_eq "$CRON_EXPR" "50 20 1-31/3 * *" "UTC every 3d"
build_plan 5; assert_eq "$CRON_EXPR" "50 20 * * 3" "UTC weekly"
build_plan 6; assert_eq "$CRON_EXPR" "50 20 16 * *" "UTC every 30d"

assert_has "$(format_plan '50 * * * * /usr/local/bin/restart_runner.sh')" "每小时第 50 分 (北京时间 GMT+8)" "format hourly"
assert_has "$(format_plan '50 2-23/6 * * * /usr/local/bin/restart_runner.sh')" "每天 04:50 / 10:50 / 16:50 / 22:50 (北京时间 GMT+8)" "format 6h"
assert_has "$(format_plan '50 20 * * * /usr/local/bin/restart_runner.sh')" "每天 04:50 (北京时间 GMT+8)" "format daily"
assert_has "$(format_plan '50 20 1-31/3 * * /usr/local/bin/restart_runner.sh')" "每隔 3 天 04:50 (北京时间 GMT+8)" "format 3d"
out_w="$(format_plan '50 20 * * 3 /usr/local/bin/restart_runner.sh')"
assert_has "$out_w" "每周四 04:50 (北京时间 GMT+8)" "format weekly bj rollover"
assert_has "$out_w" "每周三 20:50 (UTC)" "format weekly local"
out_m="$(format_plan '50 20 16 * * /usr/local/bin/restart_runner.sh')"
assert_has "$out_m" "每月 17 日 04:50 (北京时间 GMT+8)" "format 30d bj rollover"
assert_has "$out_m" "每月 16 日 20:50 (UTC)" "format 30d local"
assert_has "$(format_plan '*/15 * * * * /usr/local/bin/restart_runner.sh')" "自定义计划:" "format custom"

# 月底 29~31 号回退到 28 号，防止 2 月跳过
FIRST_TIME="2026-01-31 12:00"
build_plan 6; assert_eq "$CRON_EXPR" "00 4 28 * *" "UTC every 30d clamp to 28"

# --- 北京时区服务器场景 ---
export TZ=Asia/Shanghai
FIRST_TIME="2026-12-17 04:50"
build_plan 5; assert_eq "$CRON_EXPR" "50 4 * * 4" "CST weekly"
assert_has "$(format_plan '50 4 * * 4 /usr/local/bin/restart_runner.sh')" "每周四 04:50 (北京时间 GMT+8)" "CST format weekly"

echo "OK: all cron & timezone checks passed."
