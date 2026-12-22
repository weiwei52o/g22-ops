import ctypes, sys, time
from ctypes import wintypes

pid = int(sys.argv[1])
rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 30
u = ctypes.windll.user32

for i in range(rounds):
    hits = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(h, l):
        p = wintypes.DWORD()
        u.GetWindowThreadProcessId(h, ctypes.byref(p))
        if p.value == pid:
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
        txt = []
        u.EnumChildWindows(h, fbtn, 0)
        for b in btns:
            u.SendMessageW(b, 0x00F5, 0, 0)
        print(f'[{i}] closed dialog {hex(h)} buttons={len(btns)}')
    time.sleep(2)

print('done')
