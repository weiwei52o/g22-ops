import ctypes, sys, time, struct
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
def regions():
    a=0; out=[]
    while a < 0x7FFFFFFF0000:
        m=MBI(); r=k32.VirtualQueryEx(ctypes.c_void_p(h), ctypes.c_void_p(a), ctypes.byref(m), ctypes.sizeof(m))
        if not r: break
        if m.State==0x1000 and (m.Protect & 0xFF) in (0x04,0x40,0x08,0x80) and m.RegionSize>=0x1000:
            out.append((m.BaseAddress or 0, m.RegionSize))
        a=(m.BaseAddress or 0)+m.RegionSize
    return out
def snap(regs):
    d={}
    for b,s in regs:
        bb=(ctypes.c_char*s)(); g=ctypes.c_size_t(0)
        if k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(b), bb, s, ctypes.byref(g)):
            if g.value: d[b]=bytes(bb.raw[:g.value])
    return d
regs=regions()
print('可写区数:', len(regs), '总大小 %.1f MB' % (sum(s for _,s in regs)/1048576.0))
s1=snap(regs); time.sleep(1.0); s2=snap(regs); time.sleep(1.0); s3=snap(regs)
cnt=0
for b in set(s1)&set(s2)&set(s3):
    a1,a2,a3=s1[b],s2[b],s3[b]
    if a1==a2 and a2==a3: continue
    n=min(len(a1),len(a2),len(a3))
    i=0
    while i<n:
        if a1[i]!=a2[i] or a2[i]!=a3[i]:
            j=i
            while j<n and (a1[j]!=a2[j] or a2[j]!=a3[j]): j+=1
            if j-i>=4:
                cnt+=1
                if cnt<=25:
                    v1=struct.unpack_from('<Q', a1+bytes(8), i)[0] if i+8<=n else 0
                    v2=struct.unpack_from('<Q', a2+bytes(8), i)[0] if i+8<=n else 0
                    v3=struct.unpack_from('<Q', a3+bytes(8), i)[0] if i+8<=n else 0
                    print('改 0x%012x 长%3d  %016x -> %016x -> %016x' % (b+i, j-i, v1, v2, v3))
            i=j
        else: i+=1
print('变化块总数:', cnt)
