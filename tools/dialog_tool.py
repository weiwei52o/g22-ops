import ctypes, sys, time
from ctypes import wintypes

pid = int(sys.argv[1])
action = sys.argv[2] if len(sys.argv) > 2 else 'read'
u = ctypes.windll.user32

targets = []

@ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def cb(h, l):
    p = wintypes.DWORD()
    u.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value == pid:
        t = ctypes.create_unicode_buffer(256)
        u.GetWindowTextW(h, t, 256)
        cls = ctypes.create_unicode_buffer(128)
        u.GetClassNameW(h, cls, 128)
        if cls.value == '#32770':
            targets.append(h)
    return True

u.EnumWindows(cb, 0)

for h in targets:
    txt = []
    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cc(ch, l):
        t = ctypes.create_unicode_buffer(512)
        u.GetWindowTextW(ch, t, 512)
        c = ctypes.create_unicode_buffer(128)
        u.GetClassNameW(ch, c, 128)
        txt.append(f'{c.value}:{t.value!r}')
        return True
    u.EnumChildWindows(h, cc, 0)
    print('DIALOG', hex(h), '|'.join(txt))
    if action == 'close':
        u.SendMessageW(h, 0x0010, 0, 0)  # WM_CLOSE
        print('sent WM_CLOSE')
    elif action == 'ok':
        # click the 确定 button
        ok = []
        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def find_btn(ch, l):
            c = ctypes.create_unicode_buffer(128)
            u.GetClassNameW(ch, c, 128)
            if c.value == 'Button':
                ok.append(ch)
            return True
        u.EnumChildWindows(h, find_btn, 0)
        if ok:
            u.SendMessageW(ok[0], 0x00F5, 0, 0)  # BM_CLICK
            print('clicked button', hex(ok[0]))
        else:
            print('no button found')
