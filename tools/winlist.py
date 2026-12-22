import ctypes, sys, time
from ctypes import wintypes
u32=ctypes.WinDLL('user32', use_last_error=True)
u32.EnumWindows.argtypes=[ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM), wintypes.LPARAM]
u32.GetWindowThreadProcessId.argtypes=[wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
u32.GetWindowTextLengthW.argtypes=[wintypes.HWND]
u32.GetWindowTextW.argtypes=[wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
u32.GetClassNameW.argtypes=[wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
u32.IsWindowVisible.argtypes=[wintypes.HWND]
pid=int(sys.argv[1])
res=[]
@ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def cb(h,l):
    p=wintypes.DWORD(0); u32.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value==pid:
        n=u32.GetWindowTextLengthW(h)+1
        b=ctypes.create_unicode_buffer(n); u32.GetWindowTextW(h,b,n)
        c=ctypes.create_unicode_buffer(256); u32.GetClassNameW(h,c,256)
        res.append((h, bool(u32.IsWindowVisible(h)), c.value, b.value))
    return True
u32.EnumWindows(cb, 0)
print('窗口数:', len(res))
for h,v,c,t in res: print('  hwnd=%s visible=%s class=%s text=%r' % (h,v,c,t))
