import sys, time, ctypes
from ctypes import wintypes
u=ctypes.windll.user32
pid=int(sys.argv[1])
def is_alive(p):
    h=ctypes.windll.kernel32.OpenProcess(0x1000, False, p)
    if not h: return False
    code=wintypes.DWORD()
    ok=ctypes.windll.kernel32.GetExitCodeProcess(h, ctypes.byref(code))
    ctypes.windll.kernel32.CloseHandle(h)
    return ok and code.value==259
def click_dialogs():
    n=0
    while True:
        hw=u.FindWindowW('#32770', None)
        if not hw: break
        tid=ctypes.windll.kernel32.GetWindowThreadProcessId(hw, None)
        if tid!=pid:
            # not ours; try enumerate
            break
        b=u.FindWindowExW(hw,0,'Button',None)
        if b: u.PostMessageW(b,0x00F5,0,0)
        n+=1
        time.sleep(0.05)
    return n
cnt=0
while is_alive(pid):
    # enumerate top-level windows of this pid
    found=[]
    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(hw, l):
        t=ctypes.create_unicode_buffer(256); c=ctypes.create_unicode_buffer(256)
        u.GetWindowTextW(hw,t,256); u.GetClassNameW(hw,c,256)
        if c.value=='#32770':
            p=wintypes.DWORD(); ctypes.windll.kernel32.GetWindowThreadProcessId(hw, ctypes.byref(p))
            if p.value==pid: found.append((hw,t.value))
        return True
    u.EnumWindows(cb,0)
    for hw,t in found:
        b=u.FindWindowExW(hw,0,'Button',None)
        if b: u.PostMessageW(b,0x00F5,0,0); cnt+=1
    time.sleep(0.15)
print('clicked',cnt)
