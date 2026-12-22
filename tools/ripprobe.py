import ctypes, time, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),
              ('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),
              ('dwFlags',wintypes.DWORD)]
pid=int(sys.argv[1])
PROCESS_ALL=0x1F0FFF
h=k32.OpenProcess(PROCESS_ALL, False, pid)
if not h: print('OpenProcess failed', ctypes.get_last_error()); sys.exit(1)
snap=k32.CreateToolhelp32Snapshot(2,0)
te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
samples={}
n=0
ok=k32.Thread32First(snap, ctypes.byref(te))
tids=[]
while ok:
    if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
    ok=k32.Thread32Next(snap, ctypes.byref(te))
print('threads', tids)
for round in range(6):
    for tid in tids:
        th=k32.OpenThread(0x0002|0x0008|0x0010, False, tid)  # SUSPEND|CONTEXT|QUERY
        if not th: continue
        k32.SuspendThread(th)
        buf=(ctypes.c_ubyte*1232)()
        # CONTEXT64: ContextFlags 0x30 = CONTEXT_ALL 0x10003F
        ctypes.cast(buf, ctypes.POINTER(wintypes.DWORD))[0x30//4]=0x10003F
        c=k32.GetThreadContext(th, buf)
        rip=ctypes.cast(ctypes.byref(buf,0xF8), ctypes.POINTER(ctypes.c_ulonglong))[0]
        rsp=ctypes.cast(ctypes.byref(buf,0x98), ctypes.POINTER(ctypes.c_ulonglong))[0]
        samples.setdefault(tid,[]).append(rip)
        k32.ResumeThread(th); k32.CloseHandle(th)
    time.sleep(0.25)
for tid,rips in samples.items():
    print('tid', tid, 'rips:', [hex(r) for r in rips], 'unique', len(set(rips)))
k32.CloseHandle(h)
