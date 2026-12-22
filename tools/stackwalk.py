import ctypes, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
dbg=ctypes.WinDLL('dbghelp', use_last_error=True)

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

class ADDRESS64(ctypes.Structure):
    _fields_=[('Offset',ctypes.c_uint64),('Segment',wintypes.WORD),('Mode',wintypes.DWORD)]
class KDHELP64(ctypes.Structure):
    _fields_=[('Thread',ctypes.c_uint64),('ThCallbackStack',ctypes.c_uint32),('ThCallbackBStore',ctypes.c_uint32),
    ('NextCallback',ctypes.c_uint32),('FramePointer',ctypes.c_uint32),('KiCallUserMode',ctypes.c_uint32),('KeUserCallbackDispatcher',ctypes.c_uint32),
    ('SystemRangeStart',ctypes.c_uint64),('KiUserExceptionDispatcher',ctypes.c_uint32),('StackBase',ctypes.c_uint32),('StackLimit',ctypes.c_uint32),
    ('BuildVersion',ctypes.c_uint32),('Reserved0',ctypes.c_uint32),('Reserved1',ctypes.c_uint64),('Misc',ctypes.c_uint64*4)]
class STACKFRAME64(ctypes.Structure):
    _fields_=[('AddrPC',ADDRESS64),('AddrReturn',ADDRESS64),('AddrFrame',ADDRESS64),('AddrStack',ADDRESS64),('AddrBStore',ADDRESS64),
    ('FuncTableEntry',ctypes.c_uint64),('Params',ctypes.c_uint64*4),('Far',ctypes.c_int),('Virtual',ctypes.c_int),
    ('Reserved',ctypes.c_uint64*3),('KdHelp',KDHELP64)]

READMEM=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HANDLE, ctypes.c_uint64, ctypes.c_void_p, ctypes.POINTER(ctypes.c_size_t))
FTACCESS=ctypes.WINFUNCTYPE(ctypes.c_void_p, wintypes.HANDLE, ctypes.c_uint64)
GETBASE=ctypes.WINFUNCTYPE(ctypes.c_uint64, wintypes.HANDLE, ctypes.c_uint64)

pid=int(sys.argv[1]); tid=int(sys.argv[2])
h=k32.OpenProcess(0x1F0FFF, False, pid)
th=k32.OpenThread(0x1F03FF, False, tid)
k32.SuspendThread(th)
ctx=CONTEXT(); ctx.ContextFlags=0x0010000B
k32.GetThreadContext(th, ctypes.byref(ctx))
dbg.SymSetOptions(0x00000004|0x00000002)
dbg.SymInitialize.argtypes=[wintypes.HANDLE, ctypes.c_char_p, wintypes.BOOL]
dbg.SymInitialize(h, None, False)
dbg.StackWalk64.restype=wintypes.BOOL
def readmem(hp, addr, buf, size):
    n=ctypes.c_size_t(0)
    k32.ReadProcessMemory.argtypes=[wintypes.HANDLE,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_size_t,ctypes.POINTER(ctypes.c_size_t)]
    ok=k32.ReadProcessMemory(hp, ctypes.c_void_p(addr), buf, size, ctypes.byref(n))
    return wintypes.BOOL(bool(ok))
rm=READMEM(readmem)
dbg.SymFunctionTableAccess64.restype=ctypes.c_void_p
ft=FTACCESS(lambda hp,base: dbg.SymFunctionTableAccess64(hp, base))
dbg.SymGetModuleBase64.restype=ctypes.c_uint64
gb=GETBASE(lambda hp,addr: dbg.SymGetModuleBase64(hp, addr))
sf=STACKFRAME64()
sf.AddrPC.Offset=ctx.Rip; sf.AddrPC.Mode=3
sf.AddrFrame.Offset=ctx.Rbp; sf.AddrFrame.Mode=3
sf.AddrStack.Offset=ctx.Rsp; sf.AddrStack.Mode=3
print('rip',hex(ctx.Rip),'rsp',hex(ctx.Rsp),'rbp',hex(ctx.Rbp))
for i in range(40):
    ok=dbg.StackWalk64(0x8664, h, th, ctypes.byref(sf), ctypes.byref(ctx), rm, ft, gb, None)
    if not ok: break
    pc=sf.AddrPC.Offset
    base=gb(h, pc)
    print('%2d %016x  mod+0x%x'%(i, pc, pc-base if base else 0))
k32.ResumeThread(th)
