import ctypes,sys,hashlib,struct,time
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32')
k32.OpenProcess.restype=ctypes.c_void_p; k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
class ME(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p; k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
k32.Module32First.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
pid=int(sys.argv[1]); h=k32.OpenProcess(0x1F0FFF,False,pid)
hs=k32.CreateToolhelp32Snapshot(0x18,pid); me=ME(); me.dwSize=ctypes.sizeof(me)
k32.Module32First(hs,ctypes.byref(me)); base=me.modBaseAddr
def snap():
    out=[]
    for lo,n in ((0x10000,0x190000),):
        step=0x4000
        for o in range(lo, lo+n, step):
            b=(ctypes.c_char*step)(); g=ctypes.c_size_t(0)
            if k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(base+o), b, step, ctypes.byref(g)):
                out.append(hashlib.md5(b.raw[:g.value]).hexdigest())
            else:
                out.append('err')
    return hashlib.md5(''.join(out).encode()).hexdigest(), sum(1 for x in out if x=='err')
a=snap(); time.sleep(15); b=snap()
print('cdata hash t0', a); print('cdata hash t1', b); print('SAME' if a==b else 'CHANGED')
