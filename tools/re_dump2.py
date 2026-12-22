import ctypes, struct, sys, time
from ctypes import wintypes
from capstone import *
k32=ctypes.WinDLL('kernel32', use_last_error=True)
class MODULEENTRY32(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p
k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
k32.Module32First.argtypes=[ctypes.c_void_p, ctypes.POINTER(MODULEENTRY32)]
k32.Module32Next.argtypes=[ctypes.c_void_p, ctypes.POINTER(MODULEENTRY32)]
k32.OpenProcess.restype=ctypes.c_void_p
k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.ReadProcessMemory.restype=wintypes.BOOL

pid=int(sys.argv[1])
h=k32.OpenProcess(0x1F0FFF, False, pid)
hs=k32.CreateToolhelp32Snapshot(0x18, pid)
me=MODULEENTRY32(); me.dwSize=ctypes.sizeof(me)
k32.Module32First(hs, ctypes.byref(me))
base=me.modBaseAddr; msize=me.modBaseSize
print('module', me.szModule.decode(), 'base', hex(base), 'size', hex(msize))

def rd(addr, n):
    buf=(ctypes.c_char*n)(); got=ctypes.c_size_t(0)
    if not k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(addr), buf, n, ctypes.byref(got)):
        return b''
    return buf.raw[:got.value]

md=Cs(CS_ARCH_X86, CS_MODE_64)
def show(rva, n, label):
    code=rd(base+rva, n)
    print('\n===== %s  rva 0x%x  (%d bytes read) =====' % (label, rva, len(code)))
    c=0
    for i in md.disasm(code, base+rva):
        c+=1
        if c>90: break
        print('  %08x  %-7s %s' % (i.address, i.mnemonic, i.op_str))

show(0x6f700, 0x600, 'HOT LOOP (runtime memory)')
show(0x6fc00, 0x200, 'AFTER HOT')
