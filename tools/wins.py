import ctypes, sys
from ctypes import wintypes
u32=ctypes.WinDLL('user32')
pid=int(sys.argv[1])
WNDENUMPROC=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def txt(h):
    b=ctypes.create_unicode_buffer(1024); u32.GetWindowTextW(h,b,1024); return b.value
def cls(h):
    b=ctypes.create_unicode_buffer(256); u32.GetClassNameW(h,b,256); return b.value
def cb(h,l):
    p=wintypes.DWORD(); u32.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value==pid:
        print('HWND', hex(h), 'class=', cls(h), 'title=', repr(txt(h)), 'visible=', u32.IsWindowVisible(h))
    return True
u32.EnumWindows(WNDENUMPROC(cb),0)
