import ctypes, sys
from ctypes import wintypes

pid = int(sys.argv[1])
u = ctypes.windll.user32

@ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def cb(h, l):
    p = wintypes.DWORD()
    u.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value == pid:
        t = ctypes.create_unicode_buffer(512)
        u.GetWindowTextW(h, t, 512)
        c = ctypes.create_unicode_buffer(256)
        u.GetClassNameW(h, c, 256)
        print(hex(h), repr(t.value), c.value, 'vis' if u.IsWindowVisible(h) else 'hid')
    return True

u.EnumWindows(cb, 0)
