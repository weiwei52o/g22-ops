import ctypes, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
psapi=ctypes.WinDLL('psapi', use_last_error=True)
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
class MODULEINFO(ctypes.Structure): _fields_=[('lpBaseOfDll',ctypes.c_void_p),('SizeOfImage',wintypes.DWORD),('EntryPoint',ctypes.c_void_p)]
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),('dwFlags',wintypes.DWORD)]
pid=int(sys.argv[1])
h=k32.OpenProcess(0x1F0FFF, False, pid)
mods=[]
arr=(ctypes.c_void_p*1024)(); cb=wintypes.DWORD(0)
psapi.EnumProcessModules.argtypes=[wintypes.HANDLE,ctypes.c_void_p,wintypes.DWORD,ctypes.POINTER(wintypes.DWORD)]
psapi.GetModuleInformation.argtypes=[wintypes.HANDLE,ctypes.c_void_p,ctypes.POINTER(MODULEINFO),wintypes.DWORD]
if psapi.EnumProcessModules(h, arr, ctypes.sizeof(arr), ctypes.byref(cb)):
    for i in range(cb.value//8):
        mi=MODULEINFO(); psapi.GetModuleInformation(h, ctypes.c_void_p(arr[i]), ctypes.byref(mi), ctypes.sizeof(mi))
        nm=(ctypes.c_char*260)(); psapi.GetModuleBaseNameA(h, ctypes.c_void_p(arr[i]), nm, 260)
        mods.append((mi.lpBaseOfDll, mi.SizeOfImage, nm.value.decode(errors='ignore')))
def owner(v):
    for base,size,nm in mods:
        if base and base<=v<base+size: return '%s+0x%x'%(nm,v-base)
    return None
snap=k32.CreateToolhelp32Snapshot(0x4, 0)
te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
tids=[]
if k32.Thread32First(snap, ctypes.byref(te)):
    while True:
        if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
        if not k32.Thread32Next(snap, ctypes.byref(te)): break
spin=None
for tid in tids:
    th=k32.OpenThread(0x1F03FF, False, tid)
    ctx=CONTEXT(); ctx.ContextFlags=0x10001B
    if not k32.GetThreadContext(th, ctypes.byref(ctx)): print(tid,'ctx fail'); continue
    o=owner(ctx.Rip)
    print('tid',tid,'rip',hex(ctx.Rip),o)
    if o and o.startswith('GameServer'): spin=(tid,ctx)
print('--- chosen', spin[0] if spin else None)
if spin:
    tid,ctx=spin
    print('rsp',hex(ctx.Rsp))
    depth=0x8000
    buf=(ctypes.c_char*depth)(); n=ctypes.c_size_t(0)
    k32.ReadProcessMemory(h, ctypes.c_void_p(ctx.Rsp), buf, depth, ctypes.byref(n))
    data=buf.raw
    hits=0
    for off in range(0,depth-8,8):
        v=int.from_bytes(data[off:off+8],'little')
        o=owner(v)
        if o:
            print('+%04x %s'%(off,o)); hits+=1
            if hits>50: break

# ---- sampling ----
import time, collections
tally=collections.defaultdict(collections.Counter)
for rnd in range(15):
    for tid in tids:
        th=k32.OpenThread(0x1F03FF, False, tid)
        ctx=CONTEXT(); ctx.ContextFlags=0x10001B
        if k32.GetThreadContext(th, ctypes.byref(ctx)):
            tally[tid][owner(ctx.Rip) or hex(ctx.Rip)]+=1
        k32.CloseHandle(th)
    time.sleep(0.02)
print('=== samples ===')
for tid,c in tally.items():
    print(tid, dict(c))
