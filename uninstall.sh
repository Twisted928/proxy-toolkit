#!/bin/bash
#
# 代理工具卸载脚本
#

set -e

echo "======================================"
echo "  代理工具卸载程序"
echo "======================================"
echo ""

CONFIG_DIR="$HOME/.config/proxy-pac"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"

echo "[1/4] 停止服务..."
launchctl unload "$LAUNCH_AGENTS_DIR/com.user.proxy-pac-server.plist" 2>/dev/null || true
launchctl unload "$LAUNCH_AGENTS_DIR/com.user.auth-proxy.plist" 2>/dev/null || true

echo "[2/4] 关闭系统代理..."
NETWORK_SERVICE=$(networksetup -listallnetworkservices | grep -E "Wi-Fi|以太网|Ethernet" | head -1)
if [ -z "$NETWORK_SERVICE" ]; then
    NETWORK_SERVICE="Wi-Fi"
fi
networksetup -setautoproxystate "$NETWORK_SERVICE" off
networksetup -setwebproxystate "$NETWORK_SERVICE" off
networksetup -setsecurewebproxystate "$NETWORK_SERVICE" off

echo "[3/4] 删除服务配置..."
rm -f "$LAUNCH_AGENTS_DIR/com.user.proxy-pac-server.plist"
rm -f "$LAUNCH_AGENTS_DIR/com.user.auth-proxy.plist"

echo "[4/4] 删除配置文件..."
read -p "是否删除配置文件 $CONFIG_DIR? [y/N] " confirm
if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
    rm -rf "$CONFIG_DIR"
    echo "配置文件已删除"
else
    echo "配置文件已保留"
fi

# 删除管理命令
rm -f /usr/local/bin/proxy-ctl 2>/dev/null || true

echo ""
echo "======================================"
echo "  卸载完成!"
echo "======================================"
