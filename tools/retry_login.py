# -*- coding: utf-8 -*-
"""重试启动登录服：自动点掉弹窗，最多 N 次，直到 11000 监听"""
import os, re, subprocess, time, glob, socket, ctypes, sys
from ctypes import wintypes

LS = r'D:\g22\_extract_g22srv_full\server\LoginServer64'
LOG = os.path.join(LS, 'gameserver.crash_handler.log')
attempts = int(sys.argv[1]) if len(sys.argv) > 1 else 5
u = ctypes.windll.user32


def port_open(port=11000):
    s = socket.socket()
    s.settimeout(0.5)
    try:
        s.connect(('127.0.0.1', port))
        return True
    except Exception:
        return False
    finally:
        s.close()


for attempt in range(1, attempts + 1):
    subprocess.run('taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
    time.sleep(2)
    for pat in ('errorlog.txt', 'exceptionlog.txt', 'gameserver.crash_handler.log', '*.mdmp', '*.callstack.log'):
        for fp in glob.glob(os.path.join(LS, pat)):
            try:
                os.remove(fp)
            except Exception:
                pass
    print(f'==== 第 {attempt} 次启动 ====', flush=True)
    p = subprocess.Popen([os.path.join(LS, 'LoginServer2.exe'), 'setting:file://data/features.xml=Regular, China'],
                         cwd=LS, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    t0 = time.time()
    result = 'timeout'
    while time.time() - t0 < 180:
        hits = []

        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def cb(h, l):
            pp = wintypes.DWORD()
            u.GetWindowThreadProcessId(h, ctypes.byref(pp))
            if pp.value == p.pid:
                cls = ctypes.create_unicode_buffer(128)
                u.GetClassNameW(h, cls, 128)
                if cls.value == '#32770':
                    hits.append(h)
            return True

        u.EnumWindows(cb, 0)
        for h in hits:
            btns = []

            @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
            def fbtn(ch, l):
                c = ctypes.create_unicode_buffer(128)
                u.GetClassNameW(ch, c, 128)
                if c.value == 'Button':
                    btns.append(ch)
                return True

            u.EnumChildWindows(h, fbtn, 0)
            for b in btns:
                u.SendMessageW(b, 0x00F5, 0, 0)
            print(f'  关闭弹窗 {hex(h)}', flush=True)
        if port_open():
            result = 'LISTENING'
            break
        if p.poll() is not None:
            result = f'退出 code={p.returncode}'
            break
        if os.path.exists(LOG) and os.path.getsize(LOG) > 0:
            content = open(LOG, encoding='utf-8', errors='replace').read()
            m = re.search(r'line : (\d+)', content)
            if m:
                result = f'断言 line={m.group(1)}'
                break
        time.sleep(2)
    print(f'  结果: {result}  用时 {int(time.time() - t0)}s', flush=True)
    if result == 'LISTENING':
        print('登录服已监听 11000，进程保留运行', flush=True)
        break
    if p.poll() is None:
        subprocess.run('taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
