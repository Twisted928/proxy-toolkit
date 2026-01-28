#!/usr/bin/env python3
"""
本地代理转发服务 - 通过 SOCKS5 代理转发
监听本地 8889 端口，转发到远程 SOCKS5 代理
"""

import socket
import threading
import select
import struct

# 配置
LOCAL_HOST = '127.0.0.1'
LOCAL_PORT = 8889

# SOCKS5 代理配置
SOCKS5_HOST = 'z.i1j.net'
SOCKS5_PORT = 10204
SOCKS5_USER = '448f61bb'
SOCKS5_PASS = 'wUScw8yZhiSepB6g'

def socks5_connect(target_host, target_port):
    """通过 SOCKS5 代理连接目标"""
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.connect((SOCKS5_HOST, SOCKS5_PORT))

    # SOCKS5 握手 - 支持用户名密码认证
    sock.sendall(b'\x05\x02\x00\x02')  # VER=5, 2种认证方式: 无认证(0), 用户名密码(2)

    response = sock.recv(2)
    if response[0] != 0x05:
        raise Exception("SOCKS5 协议错误")

    auth_method = response[1]

    if auth_method == 0x02:  # 需要用户名密码认证
        # 发送用户名密码
        auth_packet = bytes([0x01, len(SOCKS5_USER)]) + SOCKS5_USER.encode()
        auth_packet += bytes([len(SOCKS5_PASS)]) + SOCKS5_PASS.encode()
        sock.sendall(auth_packet)

        auth_response = sock.recv(2)
        if auth_response[1] != 0x00:
            raise Exception("SOCKS5 认证失败")
    elif auth_method == 0xFF:
        raise Exception("SOCKS5 服务器不支持任何认证方式")

    # 发送连接请求
    # VER=5, CMD=1(CONNECT), RSV=0, ATYP=3(域名)
    connect_packet = b'\x05\x01\x00\x03'
    connect_packet += bytes([len(target_host)]) + target_host.encode()
    connect_packet += struct.pack('>H', target_port)
    sock.sendall(connect_packet)

    # 接收响应
    response = sock.recv(4)
    if response[1] != 0x00:
        error_codes = {
            0x01: "一般性失败",
            0x02: "规则不允许",
            0x03: "网络不可达",
            0x04: "主机不可达",
            0x05: "连接被拒绝",
            0x06: "TTL 过期",
            0x07: "不支持的命令",
            0x08: "不支持的地址类型",
        }
        raise Exception(f"SOCKS5 连接失败: {error_codes.get(response[1], '未知错误')}")

    # 读取绑定地址（跳过）
    atyp = response[3]
    if atyp == 0x01:  # IPv4
        sock.recv(4 + 2)
    elif atyp == 0x03:  # 域名
        domain_len = sock.recv(1)[0]
        sock.recv(domain_len + 2)
    elif atyp == 0x04:  # IPv6
        sock.recv(16 + 2)

    return sock

def handle_client(client_socket):
    """处理客户端连接"""
    remote_socket = None
    try:
        # 接收客户端请求
        request = b''
        while True:
            chunk = client_socket.recv(4096)
            request += chunk
            if b'\r\n\r\n' in request or not chunk:
                break

        if not request:
            return

        # 解析 CONNECT 请求
        request_str = request.decode('utf-8', errors='ignore')
        first_line = request_str.split('\r\n')[0]

        if first_line.startswith('CONNECT'):
            # HTTPS CONNECT 请求
            parts = first_line.split()
            host_port = parts[1]
            if ':' in host_port:
                target_host, target_port = host_port.rsplit(':', 1)
                target_port = int(target_port)
            else:
                target_host = host_port
                target_port = 443

            # 通过 SOCKS5 连接目标
            remote_socket = socks5_connect(target_host, target_port)

            # 告诉客户端连接已建立
            client_socket.sendall(b'HTTP/1.1 200 Connection established\r\n\r\n')
        else:
            # 普通 HTTP 请求
            # 解析 Host
            for line in request_str.split('\r\n'):
                if line.lower().startswith('host:'):
                    host_port = line.split(':', 1)[1].strip()
                    if ':' in host_port:
                        target_host, target_port = host_port.rsplit(':', 1)
                        target_port = int(target_port)
                    else:
                        target_host = host_port
                        target_port = 80
                    break
            else:
                return

            remote_socket = socks5_connect(target_host, target_port)
            remote_socket.sendall(request)

        # 双向转发数据
        sockets = [client_socket, remote_socket]
        while True:
            readable, _, exceptional = select.select(sockets, [], sockets, 60)

            if exceptional:
                break

            if not readable:
                break

            for sock in readable:
                other = remote_socket if sock is client_socket else client_socket
                try:
                    data = sock.recv(8192)
                    if data:
                        other.sendall(data)
                    else:
                        return
                except:
                    return

    except Exception as e:
        print(f"错误: {e}")
        try:
            client_socket.sendall(b'HTTP/1.1 502 Bad Gateway\r\n\r\n')
        except:
            pass
    finally:
        try:
            client_socket.close()
        except:
            pass
        try:
            if remote_socket:
                remote_socket.close()
        except:
            pass

def main():
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind((LOCAL_HOST, LOCAL_PORT))
    server.listen(100)

    print(f'[*] Local proxy listening on {LOCAL_HOST}:{LOCAL_PORT}')
    print(f'[*] Forwarding via SOCKS5 {SOCKS5_HOST}:{SOCKS5_PORT}')

    while True:
        client_socket, addr = server.accept()
        thread = threading.Thread(target=handle_client, args=(client_socket,))
        thread.daemon = True
        thread.start()

if __name__ == '__main__':
    main()
