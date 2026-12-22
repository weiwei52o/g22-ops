import ctypes, sys, time
u=ctypes.windll.user32
pid=int(sys.argv[1]); dur=float(sys.argv[2])
end=time.time()+dur; n=0
def find(h):
    p=ctypes.c_ulong(); u.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value!=pid: return False
    c=ctypes.create_string_buffer(64); u.GetClassNameA(h,c,64)
    return c.value==b'#32770' and u.IsWindowVisible(h)
CB=ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
def cb(h,l):
    if find(h):
        btn=u.FindWindowExW(h,0,None,None)
        # find child button
        b=0; hh=0
        while True:
            hh=u.FindWindowExW(h,hh,None,None)
            if not hh: break
            c=ctypes.create_string_buffer(64); u.GetClassNameA(hh,c,64)
            if c.value==b'Button': b=hh; break
        if b: u.PostMessageW(b,0x00F5,0,0)  # BN_CLICKED
        globals()['n']+=1
    return True
globals()['n']=0
while time.time()<end:
    u.EnumWindows(CB(cb),0)
    time.sleep(0.002)
print("clicks in %.1fs: %d -> %.1f/s" % (dur, globals()['n'], globals()['n']/dur))
