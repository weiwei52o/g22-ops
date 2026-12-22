# -*- coding: utf-8 -*-
"""持续点击登录服的所有模态弹窗，最多 duration 秒，并记录弹窗文本"""
import ctypes, sys, time, re
from ctypes import wintypes

u = ctypes.windll.user32
pid = int(sys.argv[1])
dur = int(sys.argv[2]) if len(sys.argv) > 2 else 90

seen = []
t0 = time.time()
last_text = None
while time.time() - t0 < dur:
    hits = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(h, l):
        p = wintypes.DWORD()
        u.GetWindowThreadProcessId(h, ctypes.byref(p))
        if p.value == pid:
            cls = ctypes.create_unicode_buffer(128)
            u.GetClassNameW(h, cls, 128)
            if cls.value == '#32770' and u.IsWindowVisible(h):
                hits.append(h)
        return True

    u.EnumWindows(cb, 0)
    for h in hits:
        texts, btns = [], []

        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def fchild(ch, l):
            c = ctypes.create_unicode_buffer(128)
            u.GetClassNameW(ch, c, 128)
            if c.value == 'Static':
                b = ctypes.create_unicode_buffer(512)
                u.GetWindowTextW(ch, b, 512)
                if b.value.strip():
                    texts.append(b.value.strip())
            elif c.value == 'Button':
                btns.append(ch)
            return True

        u.EnumChildWindows(h, fchild, 0)
        txt = ' / '.join(texts)
        seen.append(txt)
        print('点击弹窗:', txt.replace('\n', ' ')[:120], flush=True)
        for b in btns:
            u.SendMessageW(b, 0x00F5, 0, 0)
        time.sleep(0.5)
    time.sleep(0.6)
print('共点击', len(seen), '次弹窗')
uniq = sorted(set(s.replace('\n', ' ') for s in seen))
print('弹窗种类:')
for s in uniq[:20]:
    print('  -', s[:120])
