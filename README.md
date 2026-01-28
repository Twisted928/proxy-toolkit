# Proxy Toolkit

macOS 代理工具，支持 SOCKS5 代理自动认证和域名分流。

## 功能

- 域名分流：只有指定域名走代理，其他直连
- 自动认证：无需手动输入代理用户名密码
- SOCKS5 支持：支持 SOCKS5 代理协议
- 开机自启：服务随系统启动
- 一键管理：提供便捷的管理命令

## 安装

```bash
cd proxy-toolkit
chmod +x install.sh
./install.sh
```

## 配置

安装前，请修改 `config/auth_proxy.py` 中的代理配置：

```python
SOCKS5_HOST = 'your-proxy-host'
SOCKS5_PORT = 10204
SOCKS5_USER = 'your-username'
SOCKS5_PASS = 'your-password'
```

修改 `config/proxy.pac` 添加需要代理的域名。

## 管理命令

```bash
proxy-ctl status      # 查看服务状态
proxy-ctl start       # 启动服务
proxy-ctl stop        # 停止服务
proxy-ctl restart     # 重启服务
proxy-ctl edit        # 编辑域名规则
proxy-ctl config      # 编辑代理配置
proxy-ctl log         # 查看实时日志
proxy-ctl global-on   # 开启全局代理
proxy-ctl global-off  # 关闭全局代理
proxy-ctl test        # 测试代理连接
```

## 卸载

```bash
./uninstall.sh
```

## 目录结构

```
proxy-toolkit/
├── install.sh          # 安装脚本
├── uninstall.sh        # 卸载脚本
├── proxy-ctl           # 管理命令
├── README.md           # 说明文档
└── config/
    ├── proxy.pac       # 域名分流规则
    └── auth_proxy.py   # SOCKS5 代理转发服务
```

## 默认代理域名

- claude.ai / anthropic.com
- chatgpt.com / openai.com / oaistatic.com / oaiusercontent.com
- stripe.com / stripecdn.com

## 工作原理

```
浏览器 → PAC 规则判断 → 本地代理 (8889) → SOCKS5 代理 → 目标网站
                              ↓
                        自动注入认证
```
