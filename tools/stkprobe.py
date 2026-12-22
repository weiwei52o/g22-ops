import ctypes, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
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
psapi=ctypes.WinDLL('psapi', use_last_error=True)
pid=int(sys.argv[1]); depth=int(sys.argv[2]) if len(sys.argv)>2 else 0x6000
h=k32.OpenProcess(0x1F0FFF, False, pid)
# 线程
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),('dwFlags',wintypes.DWORD)]
snap=k32.CreateToolhelp32Snapshot(0x4, 0)
te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
tid=None
if k32.Thread32First(snap, ctypes.byref(te)):
    while True:
        if te.th32OwnerProcessID==pid:
            if tid is None: tid=te.th32ThreadID
        if not k32.Thread32Next(snap, ctypes.byref(te)): break
th=k32.OpenThread(0x1F03FF, False, tid)
ctx=CONTEXT(); ctx.ContextFlags=0x10001B
k32.GetThreadContext(th, ctypes.byref(ctx))
rsp=ctx.Rsp
buf=(ctypes.c_char*depth)()
n=ctypes.c_size_t(0)
k32.ReadProcessMemory(h, ctypes.c_void_p(rsp), buf, depth, ctypes.byref(n))
mods=[]
class MODULEINFO(ctypes.Structure): _fields_=[('lpBaseOfDll',ctypes.c_void_p),('SizeOfImage',wintypes.DWORD),('EntryPoint',ctypes.c_void_p)]
psapi.GetModuleInformation.argtypes=[wintypes.HANDLE,ctypes.c_void_p,ctypes.POINTER(MODULEINFO),wintypes.DWORD]
psapi.EnumProcessModules.argtypes=[wintypes.HANDLE,ctypes.c_void_p,wintypes.DWORD,ctypes.POINTER(wintypes.DWORD)]
arr=(ctypes.c_void_p*1024)(); cb=wintypes.DWORD(0)
if psapi.EnumProcessModules(h, arr, ctypes.sizeof(arr), ctypes.byref(cb)):
    for i in range(cb.value//ctypes.sizeof(wintypes.HMODULE)):
        mi=MODULEINFO()
        psapi.GetModuleInformation(h, ctypes.c_void_p(arr[i]), ctypes.byref(mi), ctypes.sizeof(mi))
        name=(ctypes.c_char*260)()
        psapi.GetModuleBaseNameA(h, ctypes.c_void_p(arr[i]), name, 260)
        mods.append((mi.lpBaseOfDll, mi.SizeOfImage, name.value.decode(errors='ignore')))
print('tid',tid,'rip',hex(ctx.Rip),'rsp',hex(rsp),'mods',len(mods))
data=buf.raw
hits=0
for off in range(0, depth-8, 8):
    v=int.from_bytes(data[off:off+8],'little')
    for base,size,nm in mods:
        if base and base<=v<base+size:
            print('+%04x %016x %s+0x%x' % (off,v,nm,v-base)); hits+=1; break
    if hits>40: break


