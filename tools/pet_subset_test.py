# -*- coding: utf-8 -*-
"""单次测试指定条数的 PetRaceDesc 子集，输出断言行号"""
import os, re, subprocess, time, glob, ctypes, sys
from ctypes import wintypes

LS = r'D:\g22\_extract_g22srv_full\server\LoginServer64'
PET = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml')
FULL = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml.fullbak')
LOG = os.path.join(LS, 'gameserver.crash_handler.log')
u = ctypes.windll.user32

n = int(sys.argv[1])
raw = open(FULL, 'rb').read()
text = raw[2:].decode('utf-16-le')
head, body = text.split('<PetRaceDesc>', 1)
entries = re.findall(r'<Pet [^>]*/>', body)
xml = head + '<PetRaceDesc>\r\n' + '\r\n'.join(entries[:n]) + '\r\n</PetRaceDesc>\r\n'
with open(PET, 'wb') as f:
    f.write(b'\xff\xfe' + xml.encode('utf-16-le'))

subprocess.run('taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
time.sleep(1)
for pat in ('errorlog.txt', 'exceptionlog.txt', 'gameserver.crash_handler.log', '*.mdmp', '*.callstack.log'):
    for fp in glob.glob(os.path.join(LS, pat)):
        try:
            os.remove(fp)
        except Exception:
            pass

p = subprocess.Popen([os.path.join(LS, 'LoginServer2.exe'), 'setting:file://data/features.xml=Regular, China'],
                     cwd=LS, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(f'测试前 {n} 条, PID {p.pid}')
t0 = time.time()
while time.time() - t0 < 90:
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
    if p.poll() is not None:
        break
    time.sleep(2)

alive = p.poll() is None
if alive:
    subprocess.run('taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
    time.sleep(1)
content = open(LOG, encoding='utf-8', errors='replace').read() if os.path.exists(LOG) else ''
m = re.search(r'line : (\d+)', content)
print('退出=', not alive, '存活=', alive, '断言行=', m.group(1) if m else None, '用时', int(time.time() - t0))
