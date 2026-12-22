import ctypes,sys,time
from ctypes import wintypes
pid=int(sys.argv[1]); u=ctypes.windll.user32
BM_CLICK=0x00F5; WM_CLOSE=0x0010
count=0
start=time.time()
while time.time()-start<240:
    found=None
    @ctypes.WINFUNCTYPE(wintypes.BOOL,wintypes.HWND,wintypes.LPARAM)
    def cb(h,l):
        global found
        p=wintypes.DWORD(); u.GetWindowThreadProcessId(h,ctypes.byref(p))
        if p.value==pid:
            t=ctypes.create_unicode_buffer(256); u.GetWindowTextW(h,t,256)
            if t.value.strip()=='Feature error': found=h
        return True
    u.EnumWindows(cb,0)
    if found:
        # click OK button
        btn=u.FindWindowExW(found,0,'Button',None)
        if btn:
            u.SendMessageW(btn,BM_CLICK,0,0)
        else:
            u.PostMessageW(found,WM_CLOSE,0,0)
        count+=1
        print('dismissed',count)
        time.sleep(0.15)
    else:
        time.sleep(0.15)
print('TOTAL DISMISSED',count)
