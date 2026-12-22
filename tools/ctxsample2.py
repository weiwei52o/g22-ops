import ctypes, sys, struct
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)

class CTX(ctypes.Structure):
    _pack_=8
    _fields_=[('P1',ctypes.c_ulonglong,6),('ContextFlags',wintypes.DWORD),('MxCsr',wintypes.DWORD),
              ('SegCs',wintypes.WORD),('SegDs',wintypes.WORD),('SegEs',wintypes.WORD),('SegFs',wintypes.WORD),
              ('SegGs',wintypes.WORD),('SegSs',wintypes.WORD),('EFlags',wintypes.DWORD),
              ('Dr0',ctypes.c_ulonglong),('Dr1',ctypes.c_ulonglong),('Dr2',ctypes.c_ulonglong),('Dr3',ctypes.c_ulonglong),
              ('Dr6',ctypes.c_ulonglong),('Dr7',ctypes.c_ulonglong),
              ('Rax',ctypes.c_ulonglong),('Rcx',ctypes.c_ulonglong),('Rdx',ctypes.c_ulonglong),('Rbx',ctypes.c_ulonglong),
              ('Rsp',ctypes.c_ulonglong),('Rbp',ctypes.c_ulonglong),('Rsi',ctypes.c_ulonglong),('Rdi',ctypes.c_ulonglong),
              ('R8',ctypes.c_ulonglong),('R9',ctypes.c_ulonglong),('R10',ctypes.c_ulonglong),('R11',ctypes.c_ulonglong),
              ('R12',ctypes.c_ulonglong),('R13',ctypes.c_ulonglong),('R14',ctypes.c_ulonglong),('R15',ctypes.c_ulonglong),
              ('Rip',ctypes.c_ulonglong),(('Tail',ctypes.c_byte*(0x4D0-0x100)))]
print('sizeof CTX', ctypes.sizeof(CTX))

k32.OpenThread.restype=ctypes.c_void_p
k32.OpenThread.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.SuspendThread.argtypes=[ctypes.c_void_p]
k32.ResumeThread.argtypes=[ctypes.c_void_p]

class TE(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),
              ('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',wintypes.LONG),('tpDeltaPri',wintypes.LONG),('dwFlags',wintypes.DWORD)]
class ME(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p
k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
k32.Module32First.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
k32.Module32Next.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
k32.Thread32First.argtypes=[ctypes.c_void_p,ctypes.POINTER(TE)]
k32.Thread32Next.argtypes=[ctypes.c_void_p,ctypes.POINTER(TE)]
k32.GetThreadContext.argtypes=[ctypes.c_void_p,ctypes.c_void_p]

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
    return None
hs2=k32.CreateToolhelp32Snapshot(0x4,0); te=TE(); te.dwSize=ctypes.sizeof(te)
tids=[]
k32.Thread32First(hs2,ctypes.byref(te))
while True:
    if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
    if not k32.Thread32Next(hs2,ctypes.byref(te)): break
print('threads',tids)
for tid in tids:
    h=k32.OpenThread(0x1F03FF,False,tid)
    if not h: print(' open fail',tid); continue
    for k in range(3):
        k32.SuspendThread(ctypes.c_void_p(h))
        ctx=CTX()
        # 强制 16 字节对齐
        addr=ctypes.addressof(ctx); pad=(-addr)%16
        if pad:
            ctx=(ctypes.c_byte*0x4D0+0x10)()
        c=ctypes.cast(ctx, ctypes.POINTER(CTX)).contents
        c.ContextFlags=0x00100001
        ok=k32.GetThreadContext(ctypes.c_void_p(h), ctypes.byref(c))
        print('  tid %-6d ok=%s rip=%s rsp=%s rbp=%s rax=%x' % (tid, ok, res(c.Rip), hex(c.Rsp), hex(c.Rbp), c.Rax))
        k32.ResumeThread(ctypes.c_void_p(h))
