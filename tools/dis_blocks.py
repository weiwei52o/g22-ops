import ctypes, sys, struct
from ctypes import wintypes
from capstone import *
k32=ctypes.WinDLL('kernel32', use_last_error=True)
class ME(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p
k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
k32.Module32First.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
k32.OpenProcess.restype=ctypes.c_void_p
k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_size_t,ctypes.POINTER(ctypes.c_size_t)]
pid=int(sys.argv[1])
h=k32.OpenProcess(0x1F0FFF, False, pid)
hs=k32.CreateToolhelp32Snapshot(0x18,pid); me=ME(); me.dwSize=ctypes.sizeof(me)
k32.Module32First(hs, ctypes.byref(me)); base=me.modBaseAddr
LO=0x6f800; LN=0x600
buf=(ctypes.c_char*LN)(); got=ctypes.c_size_t(0)
k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(base+LO), buf, LN, ctypes.byref(got))
data=buf.raw[:got.value]
print('read', got.value, 'bytes from rva', hex(LO))
md=Cs(CS_ARCH_X86, CS_MODE_64)
for target in (0x6f98b, 0x6fad1, 0x6f942, 0x6fb20):
    off=target-LO
    print('\n=== decode from rva 0x%x ===' % target)
    n=0
    for i in md.disasm(data[off:], base+target):
        n+=1
        if n>28: break
        print('  %08x  %-7s %s' % (i.address, i.mnemonic, i.op_str))
