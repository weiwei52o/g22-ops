# -*- coding: utf-8 -*-
"""二分定位 PetRaceDesc.xml 中导致加载失败的条（只认 line 105 为失败信号）"""
import os, re, subprocess, time, glob, ctypes, sys
from ctypes import wintypes

LS = r'D:\g22\_extract_g22srv_full\server\LoginServer64'
PET = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml')
FULL = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml.fullbak')
LOG = os.path.join(LS, 'gameserver.crash_handler.log')
TAIL = os.path.join(LS, 'data', 'db', 'Pet', 'PetAgeTable.xml')
TAILBAK = TAIL + '.fullbak'

if os.path.exists(TAILBAK):
    if os.path.exists(TAIL):
        os.remove(TAIL)
    os.rename(TAILBAK, TAIL)
    print('PetAgeTable 已恢复')

raw = open(FULL, 'rb').read()
text = raw[2:].decode('utf-16-le')
head, body = text.split('<PetRaceDesc>', 1)
entries = re.findall(r'<Pet [^>]*/>', body)
print('总条目', len(entries))


def write_subset(n):
    xml = head + '<PetRaceDesc>\r\n' + '\r\n'.join(entries[:n]) + '\r\n</PetRaceDesc>\r\n'
    with open(PET, 'wb') as f:
        f.write(b'\xff\xfe' + xml.encode('utf-16-le'))


def run_once(tag, quiet=True):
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
    u = ctypes.windll.user32
    t0 = time.time()
    line_no = None
    while time.time() - t0 < 40:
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
        if os.path.exists(LOG) and os.path.getsize(LOG) > 0:
            content = open(LOG, encoding='utf-8', errors='replace').read()
            m = re.search(r'line : (\d+)', content)
            if m:
                line_no = int(m.group(1))
                if line_no == 105:
                    break
        if p.poll() is not None:
            break
        time.sleep(2)
    if p.poll() is None:
        subprocess.run('taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
        time.sleep(1)
    # 循环结束后再读一次日志，避免时序问题
    if os.path.exists(LOG):
        content = open(LOG, encoding='utf-8', errors='replace').read()
        m = re.search(r'line : (\d+)', content)
        if m:
            line_no = int(m.group(1))
    print(f'[{tag}] 断言行={line_no}  (105=宠物表加载失败, 其他=本次子集造成的交叉校验失败)')
    return line_no


lo, hi = 0, len(entries)
write_subset(len(entries))
line = run_once(f'全部{len(entries)}')
if line is None:
    print('全部无断言，可能已通过宠物步骤')
else:
    while lo + 1 < hi:
        mid = (lo + hi) // 2
        write_subset(mid)
        ln = run_once(f'前{mid}条')
        if ln == 105:
            hi = mid
        else:
            lo = mid
    print('最大可通过前缀:', lo, '可能异常条目序号(从1起):', hi)
    print(entries[hi - 1][:600])
