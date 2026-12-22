import ctypes, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
dbg=ctypes.WinDLL('dbghelp', use_last_error=True)
k32.ReadProcessMemory.argtypes=[wintypes.HANDLE,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_size_t,ctypes.POINTER(ctypes.c_size_t)]

class CONTEXT(ctypes.Structure):
    _fields_=[('P1Home',ctypes.c_uint64),('P2Home',ctypes.c_uint64),('P3Home',ctypes.c_uint64),('P4Home',ctypes.c_uint64),
    ('P5Home',ctypes.c_uint64),('P6Home',ctypes.c_uint64),('ContextFlags',wintypes.DWORD),('MxCsr',wintypes.DWORD),
    ('SegCs',wintypes.WORD),('SegDs',wintypes.WORD),('SegEs',wintypes.WORD),('SegFs',wintypes.WORD),('SegGs',wintypes.WORD),('SegSs',wintypes.WORD),
    ('EFlags',wintypes.DWORD),('Dr0',ctypes.c_uint64),('Dr1',ctypes.c_uint64),('Dr2',ctypes.c_uint64),('Dr3',ctypes.c_uint64),
    ('Dr6',ctypes.c_uint64),('Dr7',ctypes.c_uint64),
    ('Rax',ctypes.c_uint64),('Rcx',ctypes.c_uint64),('Rdx',ctypes.c_uint64),('Rbx',ctypes.c_uint64),
    ('Rsp',ctypes.c_uint64),('Rbp',ctypes.c_uint64),('Rsi',ctypes.c_uint64),('Rdi',ctypes.c_uint64),
    ('R8',ctypes.c_uint64),('R9',ctypes.c_uint64),('R10',ctypes.c_uint64),('R11',ctypes.c_uint64),
    ('R12',ctypes.c_uint64),('R13',ctypes.c_uint64),('R14',ctypes.c_uint64),('R15',ctypes.c_uint64),
    ('Rip',ctypes.c_uint64)]
class ADDRESS64(ctypes.Structure):
    _fields_=[('Offset',ctypes.c_uint64),('Segment',wintypes.WORD),('Mode',wintypes.DWORD)]
class KDHELP64(ctypes.Structure):
    _fields_=[('Thread',ctypes.c_uint64),('ThCallbackStack',ctypes.c_uint32),('ThCallbackBStore',ctypes.c_uint32),
    ('NextCallback',ctypes.c_uint32),('FramePointer',ctypes.c_uint32),('KiCallUserMode',ctypes.c_uint32),('KeUserCallbackDispatcher',ctypes.c_uint32),
    ('SystemRangeStart',ctypes.c_uint64),('KiUserExceptionDispatcher',ctypes.c_uint32),('StackBase',ctypes.c_uint32),('StackLimit',ctypes.c_uint32),
    ('BuildVersion',ctypes.c_uint32),('Reserved0',ctypes.c_uint32),('Reserved1',ctypes.c_uint64),('Misc',ctypes.c_uint64*4)]
class STACKFRAME64(ctypes.Structure):
    _fields_=[('AddrPC',ADDRESS64),('AddrReturn',ADDRESS64),('AddrFrame',ADDRESS64),('AddrStack',ADDRESS64),('AddrBStore',ADDRESS64),
    ('FuncTableEntry',ctypes.c_uint64),('Params',ctypes.c_uint64*4),('Far',ctypes.c_int),('Virtual',ctypes.c_int),
    ('Reserved',ctypes.c_uint64*3),('KdHelp',KDHELP64)]
class MODULEINFO(ctypes.Structure): _fields_=[('lpBaseOfDll',ctypes.c_void_p),('SizeOfImage',wintypes.DWORD),('EntryPoint',ctypes.c_void_p)]
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),('dwFlags',wintypes.DWORD)]

READMEM=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HANDLE, ctypes.c_uint64, ctypes.c_void_p, ctypes.c_uint64, ctypes.POINTER(ctypes.c_size_t))
FTACCESS=ctypes.WINFUNCTYPE(ctypes.c_void_p, wintypes.HANDLE, ctypes.c_uint64)
GETBASE=ctypes.WINFUNCTYPE(ctypes.c_uint64, wintypes.HANDLE, ctypes.c_uint64)

pid=int(sys.argv[1])
psapi=ctypes.WinDLL('psapi', use_last_error=True)
psapi.GetModuleInformation.argtypes=[wintypes.HANDLE,ctypes.c_void_p,ctypes.POINTER(MODULEINFO),wintypes.DWORD]
psapi.EnumProcessModules.argtypes=[wintypes.HANDLE,ctypes.c_void_p,wintypes.DWORD,ctypes.POINTER(wintypes.DWORD)]
h=k32.OpenProcess(0x1F0FFF, False, pid)
mods=[]
arr=(ctypes.c_void_p*1024)(); cb=wintypes.DWORD(0)
psapi.EnumProcessModules(h, arr, ctypes.sizeof(arr), ctypes.byref(cb))
for i in range(cb.value//8):
    mi=MODULEINFO(); psapi.GetModuleInformation(h, ctypes.c_void_p(arr[i]), ctypes.byref(mi), ctypes.sizeof(mi))
    nm=(ctypes.c_char*260)(); psapi.GetModuleBaseNameA(h, ctypes.c_void_p(arr[i]), nm, 260)
    mods.append((mi.lpBaseOfDll, mi.SizeOfImage, nm.value.decode(errors='ignore')))
def owner(v):
    for base,size,nm in mods:
        if base and base<=v<base+size: return '%s+0x%x'%(nm,v-base)
    return None
snap=k32.CreateToolhelp32Snapshot(0x4,0); te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
tids=[]
if k32.Thread32First(snap, ctypes.byref(te)):
    while True:
        if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
        if not k32.Thread32Next(snap, ctypes.byref(te)): break
target=None
for t in tids:
    th=k32.OpenThread(0x1F03FF, False, t)
    if not th: continue
    k32.SuspendThread(th)
    ctx=CONTEXT(); ctx.ContextFlags=0x0010000B
    ok=k32.GetThreadContext(th, ctypes.byref(ctx))
    o=owner(ctx.Rip) if ok else None
    print('tid',t,hex(ctx.Rip),o)
    if o and o.startswith('GameServer'):
        target=(t,th,ctx)
    else:
        k32.ResumeThread(th)
if not target:
    print('no spinner found'); sys.exit(0)
tid,th,ctx=target
dbg.SymSetOptions(4)
dbg.SymInitialize.argtypes=[wintypes.HANDLE, ctypes.c_char_p, wintypes.BOOL]
dbg.SymInitialize(h, None, False)
def readmem(hp, addr, buf, size, pn):
    n=ctypes.c_size_t(0)
    ok=k32.ReadProcessMemory(hp, ctypes.c_void_p(int(addr)), buf, ctypes.c_size_t(int(size)), ctypes.byref(n))
    if pn: pn[0]=n.value
    return wintypes.BOOL(bool(ok))
rm=READMEM(readmem)
dbg.SymFunctionTableAccess64.restype=ctypes.c_void_p
dbg.SymFunctionTableAccess64.argtypes=[wintypes.HANDLE, ctypes.c_uint64]
ft=FTACCESS(lambda hp,base: dbg.SymFunctionTableAccess64(wintypes.HANDLE(hp), int(base)))
dbg.SymGetModuleBase64.restype=ctypes.c_uint64
dbg.SymGetModuleBase64.argtypes=[wintypes.HANDLE, ctypes.c_uint64]
gb=GETBASE(lambda hp,addr: dbg.SymGetModuleBase64(wintypes.HANDLE(hp), int(addr)))
sf=STACKFRAME64()
sf.AddrPC.Offset=ctx.Rip; sf.AddrPC.Mode=3
sf.AddrFrame.Offset=ctx.Rbp; sf.AddrFrame.Mode=3
sf.AddrStack.Offset=ctx.Rsp; sf.AddrStack.Mode=3
print('== spinner tid',tid,'rip',hex(ctx.Rip),'rsp',hex(ctx.Rsp),'rbp',hex(ctx.Rbp))
for i in range(30):
    if not dbg.StackWalk64(0x8664, h, th, ctypes.byref(sf), ctypes.byref(ctx), rm, ft, gb, None): break
    pc=sf.AddrPC.Offset
    print('%2d %016x %s'%(i,pc,owner(pc)))
k32.ResumeThread(th)

