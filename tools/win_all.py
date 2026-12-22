import ctypes, sys
u=ctypes.windll.user32
pid=int(sys.argv[1])
rows=[]
def cb(h,l):
    p=ctypes.c_ulong(); u.GetWindowThreadProcessId(h, ctypes.byref(p))
    if p.value==pid:
        t=ctypes.create_string_buffer(512); u.GetWindowTextA(h,t,512)
        c=ctypes.create_string_buffer(256); u.GetClassNameA(h,c,256)
        rows.append((u.IsWindowVisible(h), c.value.decode('latin1'), t.value.decode('gbk','ignore')))
    return True
CB=ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
u.EnumWindows(CB(cb),0)
for r in rows: print(r)
print("total windows:", len(rows))
