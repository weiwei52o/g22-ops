import ctypes, sys, struct
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
k32.OpenThread.restype=ctypes.c_void_p; k32.OpenThread.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.GetThreadTimes.argtypes=[ctypes.c_void_p]+[ctypes.POINTER(ctypes.c_ulonglong)]*4
k32.OpenProcess.restype=ctypes.c_void_p; k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
class TE(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),
              ('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',wintypes.LONG),('tpDeltaPri',wintypes.LONG),('dwFlags',wintypes.DWORD)]
class ME(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p; k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
for f in (k32.Module32First,k32.Module32Next): f.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
for f in (k32.Thread32First,k32.Thread32Next): f.argtypes=[ctypes.c_void_p,ctypes.POINTER(TE)]
pid=int(sys.argv[1]); h=k32.OpenProcess(0x1F0FFF,False,pid)
hs=k32.CreateToolhelp32Snapshot(0x18,pid); me=ME(); me.dwSize=ctypes.sizeof(me); mods=[]
k32.Module32First(hs,ctypes.byref(me))
while True:
    mods.append((me.modBaseAddr or 0, me.modBaseSize, me.szModule.decode()))
    if not k32.Module32Next(hs,ctypes.byref(me)): break
def res(v):
    for b,s,n in mods:
        if b<=v<b+s: return '%s+0x%x'%(n,v-b)
    return None
hs2=k32.CreateToolhelp32Snapshot(0x4,0); te=TE(); te.dwSize=ctypes.sizeof(te); tids=[]
k32.Thread32First(hs2,ctypes.byref(te))
while True:
    if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
    if not k32.Thread32Next(hs2,ctypes.byref(te)): break
best=None
for tid in tids:
    ht=k32.OpenThread(0x1F03FF,False,tid)
    if not ht: continue
    a=ctypes.c_ulonglong(); b=ctypes.c_ulonglong(); c=ctypes.c_ulonglong(); d=ctypes.c_ulonglong()
    k32.GetThreadTimes(ctypes.c_void_p(ht), ctypes.byref(a), ctypes.byref(b), ctypes.byref(c), ctypes.byref(d))
    t=int(c.value)+int(d.value)
    if best is None or t>best[0]: best=(t,tid,ht)
print('busiest tid', best[1], 'cpu_ms', best[0]/10000)
ht=best[2]
raw=(ctypes.c_byte*(0x4D0+16))(); ad=ctypes.addressof(raw); al=(ad+15)&~15
ctypes.memmove(al+0x30, struct.pack('<I',0x00100003), 4)
k32.SuspendThread(ctypes.c_void_p(ht))
k32.GetThreadContext(ctypes.c_void_p(ht), ctypes.c_void_p(al))
bb=bytes(raw); off=al-ad
rsp=struct.unpack_from('<Q', bb, off+0x98)[0]; rip=struct.unpack_from('<Q', bb, off+0xF8)[0]
print('rip', hex(rip), res(rip), 'rsp', hex(rsp))
k32.ResumeThread(ctypes.c_void_p(ht))
buf=(ctypes.c_char*0x600)(); g=ctypes.c_size_t(0)
k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(rsp), buf, 0x600, ctypes.byref(g))
data=buf.raw[:g.value]
print('stack bytes', len(data))
for i in range(0, len(data)//8*8, 8):
    v=struct.unpack_from('<Q', data, i)[0]
    r=res(v)
    if r and not r.startswith('GameServer(x64).exe+0x6f'): print('  rsp+0x%03x -> %s' % (i, r))
