#!/bin/bash
#
# 代理工具一键安装脚本
# 用法: ./install.sh
#

set -e

echo "======================================"
echo "  代理工具安装程序"
echo "======================================"
echo ""

# 配置目录
CONFIG_DIR="$HOME/.config/proxy-pac"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"

# 创建目录
mkdir -p "$CONFIG_DIR"
mkdir -p "$LAUNCH_AGENTS_DIR"

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "[1/5] 复制配置文件..."
cp "$SCRIPT_DIR/config/proxy.pac" "$CONFIG_DIR/"
cp "$SCRIPT_DIR/config/auth_proxy.py" "$CONFIG_DIR/"

echo "[2/5] 安装 launchd 服务..."
# PAC 服务
cat > "$LAUNCH_AGENTS_DIR/com.user.proxy-pac-server.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.user.proxy-pac-server</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/python3</string>
        <string>-m</string>
        <string>http.server</string>
        <string>8888</string>
        <string>--bind</string>
        <string>127.0.0.1</string>
    </array>
    <key>WorkingDirectory</key>
    <string>CONFIG_DIR_PLACEHOLDER</string>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>CONFIG_DIR_PLACEHOLDER/server.log</string>
    <key>StandardErrorPath</key>
    <string>CONFIG_DIR_PLACEHOLDER/server.log</string>
</dict>
</plist>
EOF
sed -i '' "s|CONFIG_DIR_PLACEHOLDER|$CONFIG_DIR|g" "$LAUNCH_AGENTS_DIR/com.user.proxy-pac-server.plist"

# 代理服务
cat > "$LAUNCH_AGENTS_DIR/com.user.auth-proxy.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.user.auth-proxy</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/python3</string>
        <string>$CONFIG_DIR/auth_proxy.py</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$CONFIG_DIR/auth_proxy.log</string>
    <key>StandardErrorPath</key>
    <string>$CONFIG_DIR/auth_proxy.log</string>
</dict>
</plist>
EOF

echo "[3/5] 启动服务..."
launchctl unload "$LAUNCH_AGENTS_DIR/com.user.proxy-pac-server.plist" 2>/dev/null || true
launchctl unload "$LAUNCH_AGENTS_DIR/com.user.auth-proxy.plist" 2>/dev/null || true
launchctl load "$LAUNCH_AGENTS_DIR/com.user.proxy-pac-server.plist"
launchctl load "$LAUNCH_AGENTS_DIR/com.user.auth-proxy.plist"

sleep 2

echo "[4/5] 配置系统代理..."
# 获取当前网络服务名称
NETWORK_SERVICE=$(networksetup -listallnetworkservices | grep -E "Wi-Fi|以太网|Ethernet" | head -1)
if [ -z "$NETWORK_SERVICE" ]; then
    NETWORK_SERVICE="Wi-Fi"
fi

networksetup -setautoproxyurl "$NETWORK_SERVICE" "http://127.0.0.1:8888/proxy.pac"
networksetup -setautoproxystate "$NETWORK_SERVICE" on

echo "[5/5] 验证安装..."
if curl -s http://127.0.0.1:8888/proxy.pac | grep -q "FindProxyForURL"; then
    echo ""
    echo "======================================"
    echo "  安装成功!"
    echo "======================================"
    echo ""
    echo "代理域名:"
    echo "  - claude.ai / anthropic.com"
    echo "  - chatgpt.com / openai.com"
    echo "  - stripe.com"
    echo ""
    echo "管理命令:"
    echo "  proxy-ctl status  - 查看状态"
    echo "  proxy-ctl restart - 重启服务"
    echo "  proxy-ctl stop    - 停止服务"
    echo "  proxy-ctl edit    - 编辑域名规则"
    echo ""
else
    echo "安装可能存在问题，请检查日志: $CONFIG_DIR/server.log"
    exit 1
fi

# 安装管理命令
cp "$SCRIPT_DIR/proxy-ctl" /usr/local/bin/ 2>/dev/null || {
    echo "提示: 如需使用 proxy-ctl 命令，请手动复制:"
    echo "  sudo cp $SCRIPT_DIR/proxy-ctl /usr/local/bin/"
}

echo "安装完成!"
