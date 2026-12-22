import ctypes,sys,time
from ctypes import wintypes
pid=int(sys.argv[1]); u=ctypes.windll.user32
found=[]
@ctypes.WINFUNCTYPE(wintypes.BOOL,wintypes.HWND,wintypes.LPARAM)
def cb(h,l):
    p=wintypes.DWORD(); u.GetWindowThreadProcessId(h,ctypes.byref(p))
    if p.value==pid:
        t=ctypes.create_unicode_buffer(256); u.GetWindowTextW(h,t,256)
        if 'Feature' in t.value or 'error' in t.value.lower(): found.append(t.value)
    return True
for _ in range(6):
    u.EnumWindows(cb,0); time.sleep(0.5)
print('DIALOG:'+('|'.join(found) if found else 'none'))
