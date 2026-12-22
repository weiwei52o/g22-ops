import ctypes, sys, struct
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
k32.OpenThread.restype=ctypes.c_void_p
k32.OpenThread.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.SuspendThread.argtypes=[ctypes.c_void_p]
k32.ResumeThread.argtypes=[ctypes.c_void_p]
k32.GetThreadContext.argtypes=[ctypes.c_void_p,ctypes.c_void_p]
k32.GetThreadContext.restype=wintypes.BOOL
class TE(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),
              ('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',wintypes.LONG),('tpDeltaPri',wintypes.LONG),('dwFlags',wintypes.DWORD)]
class ME(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p
k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
for f in (k32.Module32First,k32.Module32Next): f.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
for f in (k32.Thread32First,k32.Thread32Next): f.argtypes=[ctypes.c_void_p,ctypes.POINTER(TE)]
pid=int(sys.argv[1])
hs=k32.CreateToolhelp32Snapshot(0x18,pid); me=ME(); me.dwSize=ctypes.sizeof(me)
mods=[]
k32.Module32First(hs,ctypes.byref(me))
while True:
    mods.append((me.modBaseAddr or 0, me.modBaseSize, me.szModule.decode()))
    if not k32.Module32Next(hs,ctypes.byref(me)): break
def res(v):
    for b,s,n in mods:
        if b<=v<b+s: return '%s+0x%x'%(n,v-b)
    return 'unknown'
hs2=k32.CreateToolhelp32Snapshot(0x4,0); te=TE(); te.dwSize=ctypes.sizeof(te)
tids=[]; k32.Thread32First(hs2,ctypes.byref(te))
while True:
    if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
    if not k32.Thread32Next(hs2,ctypes.byref(te)): break
print('threads',tids)
for tid in tids:
    h=k32.OpenThread(0x1F03FF,False,tid)
    if not h: continue
    seen=[]
    for k in range(4):
        k32.SuspendThread(ctypes.c_void_p(h))
        raw=(ctypes.c_byte*(0x4D0+16))()
        a=ctypes.addressof(raw); al=(a+15)&~15
        ctypes.memmove(al+0x30, struct.pack('<I',0x00100001), 4)
        ok=k32.GetThreadContext(ctypes.c_void_p(h), ctypes.c_void_p(al))
        b=bytes(raw)
        off=al-a
        rip=struct.unpack('<Q', b[off+0xF8:off+0x100])[0]
        rsp=struct.unpack('<Q', b[off+0x98:off+0xA0])[0]
        rbp=struct.unpack('<Q', b[off+0xA0:off+0xA8])[0]
        seen.append((ok, rip, rsp, rbp))
        k32.ResumeThread(ctypes.c_void_p(h))
    print('tid %-6d'%tid)
    for ok,rip,rsp,rbp in seen:
        print('   ok=%d rip=%-30s rsp=%x rbp=%x'%(ok,res(rip),rsp,rbp))
