import ctypes, sys, struct
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
class MBI(ctypes.Structure):
    _fields_=[('BaseAddress',ctypes.c_void_p),('AllocationBase',ctypes.c_void_p),('AllocationProtect',wintypes.DWORD),
              ('PartitionId',wintypes.WORD),('RegionSize',ctypes.c_size_t),('State',wintypes.DWORD),
              ('Protect',wintypes.DWORD),('Type',wintypes.DWORD)]
k32.OpenProcess.restype=ctypes.c_void_p; k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.VirtualQueryEx.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.POINTER(MBI), ctypes.c_size_t]
k32.VirtualQueryEx.restype=ctypes.c_size_t
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
pid=int(sys.argv[1]); h=k32.OpenProcess(0x1F0FFF,False,pid)
addr=0; rows=[]
while addr < 0x7FFFFFFF0000:
    mbi=MBI()
    r=k32.VirtualQueryEx(ctypes.c_void_p(h), ctypes.c_void_p(addr), ctypes.byref(mbi), ctypes.sizeof(mbi))
    if not r: break
    if mbi.State==0x1000 and mbi.RegionSize>=0x80000:
        rows.append((mbi.BaseAddress or 0, mbi.RegionSize, mbi.Type, mbi.Protect, mbi.AllocationProtect))
    addr=(mbi.BaseAddress or 0)+mbi.RegionSize
print('大区块(>=512KB):', len(rows))
tot=0
for b,s,t,p,ap in rows:
    tot+=s
    print('  %012x  %8.1fMB type=%s prot=%s alloc=%s' % (b, s/1048576.0, {0x20000:'PRIVATE',0x1000000:'IMAGE',0x40000:'MAPPED',0:'FREE'}.get(t,t), {0x1:'NOACC',0x2:'R',0x4:'RW',0x8:'WC',0x10:'X',0x20:'RX',0x40:'RWX',0x80:'WCX'}.get(p,p), {0x1:'NOACC',0x2:'R',0x4:'RW',0x8:'WC',0x10:'X',0x20:'RX',0x40:'RWX',0x80:'WCX'}.get(ap,ap)))
print('合计 %.1f MB' % (tot/1048576.0))
