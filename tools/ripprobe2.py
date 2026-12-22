import ctypes, time, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
HANDLE=wintypes.HANDLE
k32.CreateToolhelp32Snapshot.restype=HANDLE
k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD, wintypes.DWORD]
k32.OpenProcess.restype=HANDLE
k32.OpenProcess.argtypes=[wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
k32.OpenThread.restype=HANDLE
k32.OpenThread.argtypes=[wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),
              ('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),
              ('dwFlags',wintypes.DWORD)]
k32.Thread32First.argtypes=[HANDLE, ctypes.POINTER(THREADENTRY32)]
k32.Thread32Next.argtypes=[HANDLE, ctypes.POINTER(THREADENTRY32)]
k32.Thread32First.restype=wintypes.BOOL
k32.Thread32Next.restype=wintypes.BOOL
k32.SuspendThread.argtypes=[HANDLE]
k32.ResumeThread.argtypes=[HANDLE]
k32.GetThreadContext.argtypes=[HANDLE, ctypes.c_void_p]
pid=int(sys.argv[1])
snap=k32.CreateToolhelp32Snapshot(4,0)
te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
tids=[]
ok=k32.Thread32First(snap, ctypes.byref(te))
while ok:
    if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
    ok=k32.Thread32Next(snap, ctypes.byref(te))
print('threads', tids)
samples={}
for r in range(6):
    for tid in tids:
        th=k32.OpenThread(0x0002|0x0008|0x0010, False, tid)
        if not th: print('open fail', tid, ctypes.get_last_error()); continue
        k32.SuspendThread(th)
        buf=(ctypes.c_ubyte*1232)()
        ctypes.cast(buf, ctypes.POINTER(wintypes.DWORD))[0x30//4]=0x10003F
        k32.GetThreadContext(th, buf)
        rip=ctypes.cast(ctypes.byref(buf,0xF8), ctypes.POINTER(ctypes.c_ulonglong))[0]
        samples.setdefault(tid,[]).append(rip)
        k32.ResumeThread(th); k32.CloseHandle(th)
    time.sleep(0.2)
for tid,rips in samples.items():
    uniq=sorted(set(rips))
    print('tid',tid,'n',len(rips),'uniq',len(uniq), [hex(x) for x in uniq[:8]])
