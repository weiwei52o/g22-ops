import ctypes
from ctypes import wintypes
u=ctypes.windll.user32
out=[]
@ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def cb(hw,l):
    t=ctypes.create_unicode_buffer(256); c=ctypes.create_unicode_buffer(256)
    u.GetWindowTextW(hw,t,256); u.GetClassNameW(hw,c,256)
    p=wintypes.DWORD(); ctypes.windll.kernel32.GetWindowThreadProcessId(hw, ctypes.byref(p))
    if t.value or c.value=='#32770':
        out.append((p.value,c.value,t.value[:80]))
    return True
u.EnumWindows(cb,0)
for o in out:
    if o[1]=='#32770' or 'LoginServer' in o[2]: print(o)
print('total',len(out))
