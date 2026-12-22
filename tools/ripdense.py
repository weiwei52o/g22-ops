import ctypes, sys, time, collections
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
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
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('cntUsage',wintypes.DWORD),('th32ThreadID',wintypes.DWORD),('th32OwnerProcessID',wintypes.DWORD),('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),('dwFlags',wintypes.DWORD)]
pid=int(sys.argv[1])
snap=k32.CreateToolhelp32Snapshot(0x4,0); te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
tids=[]
if k32.Thread32First(snap, ctypes.byref(te)):
    while True:
        if te.th32OwnerProcessID==pid: tids.append(te.th32ThreadID)
        if not k32.Thread32Next(snap, ctypes.byref(te)): break
tally=collections.Counter()
hbs={}
for t in tids:
    th=k32.OpenThread(0x1F03FF, False, t)
    if th: hbs[t]=th
for r in range(120):
    for t,th in hbs.items():
        k32.SuspendThread(th); ctx=CONTEXT(); ctx.ContextFlags=0x0010000B
        if k32.GetThreadContext(th, ctypes.byref(ctx)): tally[(t,ctx.Rip)]+=1
        k32.ResumeThread(th)
print('samples', 120*len(hbs))
for (t,rip),c in tally.most_common(8):
    print('tid',t,hex(rip),'count',c)
