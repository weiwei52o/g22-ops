import ctypes,sys,time
from ctypes import wintypes
pid=int(sys.argv[1]); u=ctypes.windll.user32
out=[]
@ctypes.WINFUNCTYPE(wintypes.BOOL,wintypes.HWND,wintypes.LPARAM)
def cb(h,l):
    p=wintypes.DWORD(); u.GetWindowThreadProcessId(h,ctypes.byref(p))
    if p.value==pid:
        t=ctypes.create_unicode_buffer(512); u.GetWindowTextW(h,t,512)
        if t.value.strip(): out.append(t.value.strip())
    return True
for i in range(8):
    u.EnumWindows(cb,0)
    if out: break
    time.sleep(0.5)
print('WINDOWS:', ' || '.join(out))
