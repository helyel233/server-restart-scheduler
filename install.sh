#!/bin/bash
# ============================================================
#  服务器定时重启脚本 - 一键安装并打开设置菜单 (小白版)
#
#  在服务器上复制执行这一条命令即可完成安装并直接进入设置菜单
#  (之后再次执行同一条命令也会更新脚本并打开菜单):
#
#    curl -fsSL https://raw.githubusercontent.com/helyel233/server-restart-scheduler/main/install.sh | sudo bash
#
#  安装内容:
#    1. 两个脚本下载到 /usr/local/bin/
#    2. 创建本地快捷命令 restart (也可用 sudo restart 直接打开菜单)
#    3. 自动打开交互设置菜单
# ============================================================
set -e

BASE="https://raw.githubusercontent.com/helyel233/server-restart-scheduler/main"
BIN_DIR="/usr/local/bin"

# ---------- 必须 root ----------
if [ "$(id -u)" -ne 0 ]; then
    echo "[错误] 安装需要 root 权限, 请在命令前加 sudo 后重试。"
    exit 1
fi

# ---------- 下载函数 (curl 优先, 退化 wget) ----------
fetch() {
    local tmp="${2}.tmp"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$1" -o "$tmp" || { rm -f "$tmp"; return 1; }
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$tmp" "$1" || { rm -f "$tmp"; return 1; }
    else
        echo "[错误] 系统缺少 curl 和 wget, 无法下载脚本。" >&2
        exit 1
    fi
    mv -f "$tmp" "$2"
}

echo "[1/3] 下载主脚本 restart_scheduler.sh ..."
fetch "$BASE/restart_scheduler.sh" "$BIN_DIR/restart_scheduler.sh"

if [ ! -f "$BIN_DIR/restart_runner.sh" ]; then
    echo "[2/3] 下载执行脚本 restart_runner.sh ..."
    fetch "$BASE/restart_runner.sh" "$BIN_DIR/restart_runner.sh"
else
    echo "[2/3] 保留已有执行脚本 restart_runner.sh ..."
fi

echo "[3/3] 创建快捷命令 restart ..."
cat > "$BIN_DIR/restart" <<'EOF'
#!/bin/bash
# 服务器定时重启管理菜单快捷命令
exec bash /usr/local/bin/restart_scheduler.sh
EOF
chmod 755 "$BIN_DIR/restart_scheduler.sh" "$BIN_DIR/restart_runner.sh" "$BIN_DIR/restart"

# 通过 curl | sudo bash 运行时 stdin 是管道, 切回 /dev/tty 才能交互
if ( : < /dev/tty ) 2>/dev/null; then
    exec bash "$BIN_DIR/restart_scheduler.sh" < /dev/tty
fi

echo ""
echo "=================================================="
echo " 安装完成! (当前为非交互终端, 未自动打开菜单)"
echo "=================================================="
echo " 请在交互终端中再次执行本命令, 或运行: sudo restart"
