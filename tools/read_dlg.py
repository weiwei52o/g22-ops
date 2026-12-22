import sys, ctypes
from ctypes import wintypes
u=ctypes.windll.user32
pid=int(sys.argv[1])
out=[]
CB=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def cb(hw,l):
    c=ctypes.create_unicode_buffer(64); u.GetClassNameW(hw,c,64)
    if c.value=='#32770':
        p=wintypes.DWORD(); u.GetWindowThreadProcessId(hw, ctypes.byref(p))
        if p.value==pid:
            texts=[]
            def cb2(h,l2):
                t=ctypes.create_unicode_buffer(512); u.GetWindowTextW(h,t,512)
                if t.value.strip(): texts.append(t.value)
                return True
            u.EnumChildWindows(hw, CB(cb2), 0)
            out.append((hw, texts))
    return True
u.EnumWindows(CB(cb),0)
for hw,t in out: print(hw, t)
print('dialogs',len(out))
