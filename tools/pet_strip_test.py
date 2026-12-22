# -*- coding: utf-8 -*-
"""验证：去掉 ShowType / RebirthType 属性后，完整宠物表能否加载"""
import os, re, subprocess, time, glob, ctypes, sys
from ctypes import wintypes

LS = r'D:\g22\_extract_g22srv_full\server\LoginServer64'
PET = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml')
FULL = PET + '.fullbak'
LOG = os.path.join(LS, 'gameserver.crash_handler.log')

raw = open(FULL, 'rb').read()
text = raw[2:].decode('utf-16-le')
head, body = text.split('<PetRaceDesc>', 1)
entries = re.findall(r'<Pet [^>]*/>', body)
print('总条目', len(entries), '带 ShowType 的:', sum(1 for e in entries if 'ShowType' in e), '带 RebirthType 的:', sum(1 for e in entries if 'RebirthType' in e))

mode = sys.argv[1] if len(sys.argv) > 1 else 'strip'
if mode == 'asis':
    print('原样运行，不改动 PetRaceDesc')
    ents = None
if mode == 'strip':
    ents = [re.sub(r'\s+(ShowType|RebirthType)\s*=\s*"[^"]*"', '', e) for e in entries]
elif mode == 'ai356':
    e = entries[355]
    e = e.replace('aidescdata_pet_cocopo', 'aidescdata_pet_flamemare').replace('aidescdata_pet_bird_idle', 'aidescdata_pet_idle')
    ents = [e]
elif mode == 'full':
    ents = entries
elif mode == 'prune':
    ents = [e for e in entries if 'ID = "490114"' not in e]
elif mode == 'e357':
    ents = [entries[356]]
elif mode == 'id114':
    e = re.sub(r'ID = "[^"]*"', 'ID = "490114"', entries[354], count=1)
    ents = [e]
elif mode == 'pos356':
    e = re.sub(r'position_index = "[^"]*"', 'position_index = "1570"', entries[355], count=1)
    ents = [e]
elif mode == 'idonly':
    e = re.sub(r'ID = "[^"]*"', 'ID = "490113"', entries[355], count=1)
    ents = [e]
elif mode == 'id356':
    e = entries[355]
    e = re.sub(r'ID = "[^"]*"', 'ID = "490113"', e, count=1)
    e = re.sub(r'position_index = "[^"]*"', 'position_index = "1570"', e, count=1)
    ents = [e]
else:
    ents = [entries[355]]

if ents is not None:
    xml = head + '<PetRaceDesc>\r\n' + '\r\n'.join(ents) + '\r\n</PetRaceDesc>\r\n'
    with open(PET, 'wb') as f:
        f.write(b'\xff\xfe' + xml.encode('utf-16-le'))
    print('写入', os.path.getsize(PET), '模式', mode)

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
while time.time() - t0 < 60:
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
    print('进程存活，60 秒内未崩溃（可能已通过宠物步骤）')
    subprocess.run('taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
    time.sleep(1)
content = open(LOG, encoding='utf-8', errors='replace').read() if os.path.exists(LOG) else ''
m = re.search(r'line : (\d+)', content)
print('最终断言行:', m.group(1) if m else '无')
if m:
    print(content[-600:])
