import ctypes, sys, struct, time
from ctypes import wintypes
from capstone import *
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
hs=k32.CreateToolhelp32Snapshot(0x18,pid); me=ME(); me.dwSize=ctypes.sizeof(me); base=0
k32.Module32First(hs,ctypes.byref(me)); base=me.modBaseAddr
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
ht=best[2]
raw=(ctypes.c_byte*(0x4D0+16))(); ad=ctypes.addressof(raw); al=(ad+15)&~15
cnt={}
for i in range(220):
    k32.SuspendThread(ctypes.c_void_p(ht))
    ctypes.memmove(al+0x30, struct.pack('<I',0x00100003), 4)
    if k32.GetThreadContext(ctypes.c_void_p(ht), ctypes.c_void_p(al)):
        b=bytes(raw); off=al-ad
        rip=struct.unpack_from('<Q', b, off+0xF8)[0]
        cnt[rip]=cnt.get(rip,0)+1
    k32.ResumeThread(ctypes.c_void_p(ht))
print('unique rip:', len(cnt), 'of 220 samples')
items=sorted(cnt.items(), key=lambda x:-x[1])
def rd(a,n):
    bb=(ctypes.c_char*n)(); g=ctypes.c_size_t(0)
    if not k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(a), bb, n, ctypes.byref(g)): return b''
    return bb.raw[:g.value]
md=Cs(CS_ARCH_X86, CS_MODE_64)
for rip,n in items[:14]:
    print('\n# 0x%x (rva 0x%x) 命中 %d 次' % (rip, rip-base, n))
    code=rd(rip, 40)
    k=0
    for ins in md.disasm(code, rip):
        k+=1
        if k>10: break
        print('   %08x  %-7s %s' % (ins.address, ins.mnemonic, ins.op_str))
