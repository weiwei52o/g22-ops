import ctypes, sys
from ctypes import wintypes
u32=ctypes.WinDLL('user32', use_last_error=True)
pid=int(sys.argv[1]) if len(sys.argv)>1 else 0
EnumProc=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def cb(h,l):
    p=wintypes.DWORD()
    u32.GetWindowThreadProcessId(h, ctypes.byref(p))
    if pid and p.value!=pid: return True
    n=ctypes.create_unicode_buffer(512)
    u32.GetWindowTextW(h,n,512)
    c=ctypes.create_unicode_buffer(512)
    u32.GetClassNameW(h,c,512)
    vis=u32.IsWindowVisible(h)
    print(h, p.value, 'vis' if vis else 'hid', c.value, '|', n.value)
    return True
u32.EnumWindows(EnumProc(cb),0)
