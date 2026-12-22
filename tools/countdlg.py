import ctypes, sys
u=ctypes.windll.user32
pid=int(sys.argv[1])
n=[0]
def cb(h,l):
    p=ctypes.c_ulong()
    u.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value==pid and u.IsWindowVisible(h):
        cls=ctypes.create_string_buffer(256); u.GetClassNameA(h,cls,256)
        if cls.value==b'#32770': n[0]+=1
    return True
CB=ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
u.EnumWindows(CB(cb),0)
print("dialogs:", n[0])
