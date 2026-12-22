import sys, time, ctypes
from ctypes import wintypes
u=ctypes.windll.user32
k=ctypes.windll.kernel32
pid=int(sys.argv[1]); dur=float(sys.argv[2]) if len(sys.argv)>2 else 60
def alive(p):
    h=k.OpenProcess(0x1000, False, p)
    if not h: return False
    c=wintypes.DWORD()
    ok=k.GetExitCodeProcess(h, ctypes.byref(c))
    k.CloseHandle(h)
    return ok and c.value==259
CB=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
cnt=0; t0=time.time()
while time.time()-t0<dur and alive(pid):
    found=[]
    def cb(hw,l):
        c=ctypes.create_unicode_buffer(64)
        u.GetClassNameW(hw,c,64)
        if c.value=='#32770':
            p=wintypes.DWORD(); u.GetWindowThreadProcessId(hw, ctypes.byref(p))
            if p.value==pid: found.append(hw)
        return True
    u.EnumWindows(CB(cb),0)
    for hw in found:
        b=u.FindWindowExW(hw,0,'Button',None)
        if b: u.PostMessageW(b,0x00F5,0,0); cnt+=1
    time.sleep(0.01)
print('fast clicked',cnt)
