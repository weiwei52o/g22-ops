# -*- coding: utf-8 -*-
"""G22 涂鸦聊天：把 127.0.0.1:80 透明转发到 IIS 的 18085。
原因：客户端 pack 内 db\\urls.xml 的 UploadAvatarPage/UploadUIPage 写死
http://127.0.0.1/upload_visualchat.cs（80 端口），而站点只监听 18085。
用法：python vchat_proxy80.py   （前台运行，Ctrl+C 结束）
"""
import socket, threading, sys

LISTEN = ("0.0.0.0", 80)
TARGET = ("127.0.0.1", 18085)


def pump(src, dst):
    try:
        while True:
            b = src.recv(65536)
            if not b:
                break
            dst.sendall(b)
    except Exception:
        pass
    finally:
        try:
            dst.shutdown(socket.SHUT_WR)
        except Exception:
            pass


def handle(conn):
    try:
        up = socket.create_connection(TARGET, timeout=30)
    except Exception as e:
        try:
            conn.sendall(b"HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n")
        except Exception:
            pass
        conn.close()
        return
    threading.Thread(target=pump, args=(conn, up), daemon=True).start()
    threading.Thread(target=pump, args=(up, conn), daemon=True).start()


def main():
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(LISTEN)
    s.listen(64)
    print("listening :%d -> %s:%d" % (LISTEN[1], TARGET[0], TARGET[1]), flush=True)
    while True:
        conn, addr = s.accept()
        threading.Thread(target=handle, args=(conn,), daemon=True).start()


if __name__ == "__main__":
    main()