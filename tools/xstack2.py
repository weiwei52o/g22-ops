import ctypes, struct, sys
from ctypes import wintypes
k32 = ctypes.WinDLL('kernel32', use_last_error=True)
ntdll = ctypes.WinDLL('ntdll')

pid = int(sys.argv[1]) if len(sys.argv)>1 else 0
TH32CS_SNAPTHREAD=0x4; TH32CS_SNAPMODULE=0x8|0x10
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),
              ('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',wintypes.LONG),('tpDeltaPri',wintypes.LONG),('dwFlags',wintypes.DWORD)]
class MODULEENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
class TIB_BI(ctypes.Structure):
    _fields_=[('ExitStatus',wintypes.LONG),('pad',wintypes.LONG),('TebBaseAddress',ctypes.c_void_p),
              ('uPid',ctypes.c_void_p),('uTid',ctypes.c_void_p),('Affinity',ctypes.c_ulonglong),
              ('Priority',wintypes.LONG),('BasePriority',wintypes.LONG)]

k32.OpenProcess.restype=ctypes.c_void_p
k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
hProc=k32.OpenProcess(0x1F0FFF, False, pid)
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p
hSnap=k32.CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, pid)
k32.Module32First.argtypes=[ctypes.c_void_p, ctypes.POINTER(MODULEENTRY32)]
k32.Module32Next.argtypes=[ctypes.c_void_p, ctypes.POINTER(MODULEENTRY32)]
k32.Thread32First.argtypes=[ctypes.c_void_p, ctypes.POINTER(THREADENTRY32)]
k32.Thread32Next.argtypes=[ctypes.c_void_p, ctypes.POINTER(THREADENTRY32)]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.ReadProcessMemory.restype=wintypes.BOOL
k32.OpenThread.restype=ctypes.c_void_p
k32.OpenThread.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.GetThreadTimes.argtypes=[ctypes.c_void_p]+[ctypes.POINTER(ctypes.c_ulonglong)]*4
mods=[]
me=MODULEENTRY32(); me.dwSize=ctypes.sizeof(me)
ok=k32.Module32First(hSnap, ctypes.byref(me))
while ok:
    mods.append((me.modBaseAddr or 0, me.modBaseSize, me.szModule.decode('latin-1')))
    ok=k32.Module32Next(hSnap, ctypes.byref(me))
hSnap2=k32.CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD,0)
te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
k32.Thread32First(hSnap2, ctypes.byref(te))
tids=[]
while True:
    if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
    if not k32.Thread32Next(hSnap2, ctypes.byref(te)): break

def cpu(tid):
    h=k32.OpenThread(0x1F03FF, False, tid)
    if not h: return 0,None
    ct=ctypes.c_ulonglong(); et=ctypes.c_ulonglong(); kt=ctypes.c_ulonglong(); ut=ctypes.c_ulonglong()
    k32.GetThreadTimes(h, ctypes.byref(ct), ctypes.byref(et), ctypes.byref(kt), ctypes.byref(ut))
    return int(kt.value)+int(ut.value), h

res=[]
for tid in tids:
    t,h=cpu(tid)
    res.append((t,tid,h))
res.sort(reverse=True)
print('threads', len(tids))
for t,tid,h in res[:5]: print('  tid',tid,'cpu_ms',t/10000)

tid=res[0][1]; h=res[0][2]
bi=TIB_BI(); ret=ctypes.c_ulong(0)
ntdll.NtQueryInformationThread(ctypes.c_void_p(h), 0, ctypes.byref(bi), ctypes.sizeof(bi), ctypes.byref(ret))
teb=bi.TebBaseAddress
buf=(ctypes.c_char*16)()
k32.ReadProcessMemory(ctypes.c_void_p(hProc), ctypes.c_void_p(teb), buf, 16, None)
stackbase, stacklimit = struct.unpack('<QQ', buf.raw)
print('teb',hex(teb),'stackbase',hex(stackbase),'stacklimit',hex(stacklimit))
size=min(stackbase-stacklimit, 2*1024*1024)
data=(ctypes.c_char*size)()
got=ctypes.c_size_t(0)
k32.ReadProcessMemory(ctypes.c_void_p(hProc), ctypes.c_void_p(stacklimit), data, size, ctypes.byref(got))
print('read', got.value, 'of', size)

def resolve(v):
    for base,msz,name in mods:
        if base <= v < base+msz: return name, v-base
    return None
hits=[]
for i in range(0, got.value // 8 * 8, 8):
    v=struct.unpack_from('<Q', data, i)[0]
    r=resolve(v)
    if r and v>0: hits.append((stacklimit+i, r[0], r[1]))
seen=set(); chain=[]
for addr,name,off in sorted(hits, reverse=True):
    key=(name,off)
    if key in seen: continue
    seen.add(key)
    chain.append((addr,name,off))
print('--- callchain (outer -> inner) ---')
for addr,name,off in chain[:45]:
    print('%-26s +0x%-7x  @%x' % (name, off, addr))
