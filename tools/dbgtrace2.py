import ctypes, sys, struct, time
from ctypes import wintypes
from capstone import *
k32=ctypes.WinDLL('kernel32', use_last_error=True)
k32.DebugActiveProcess.argtypes=[wintypes.DWORD]; k32.DebugActiveProcess.restype=wintypes.BOOL
k32.DebugSetProcessKillOnExit.argtypes=[wintypes.BOOL]
k32.WaitForDebugEvent.argtypes=[ctypes.c_void_p, wintypes.DWORD]; k32.WaitForDebugEvent.restype=wintypes.BOOL
k32.ContinueDebugEvent.argtypes=[wintypes.DWORD, wintypes.DWORD, wintypes.DWORD]
k32.OpenThread.restype=ctypes.c_void_p; k32.OpenThread.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.GetThreadContext.argtypes=[ctypes.c_void_p, ctypes.c_void_p]; k32.SetThreadContext.argtypes=[ctypes.c_void_p, ctypes.c_void_p]
k32.OpenProcess.restype=ctypes.c_void_p; k32.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.WriteProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]

pid=int(sys.argv[1]); BP_RVA=int(sys.argv[2],16); STEPS=int(sys.argv[3])
class ME(ctypes.Structure):
    _fields_=[('dwSize',wintypes.DWORD),('th32ModuleID',wintypes.DWORD),('th32ProcessID',wintypes.DWORD),
              ('GlblcntUsage',wintypes.DWORD),('ProccntUsage',wintypes.DWORD),('modBaseAddr',ctypes.c_void_p),
              ('modBaseSize',wintypes.DWORD),('hModule',ctypes.c_void_p),('szModule',ctypes.c_char*256),('szExePath',ctypes.c_char*260)]
k32.CreateToolhelp32Snapshot.restype=ctypes.c_void_p; k32.CreateToolhelp32Snapshot.argtypes=[wintypes.DWORD,wintypes.DWORD]
k32.Module32First.argtypes=[ctypes.c_void_p,ctypes.POINTER(ME)]
hs=k32.CreateToolhelp32Snapshot(0x18,pid); me=ME(); me.dwSize=ctypes.sizeof(me)
k32.Module32First(hs,ctypes.byref(me)); BASE=me.modBaseAddr
print('base',hex(BASE),'bp',hex(BASE+BP_RVA))
h=k32.OpenProcess(0x1F0FFF,False,pid)

def rd(a,n):
    b=(ctypes.c_char*n)(); g=ctypes.c_size_t(0)
    if not k32.ReadProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(a), b, n, ctypes.byref(g)): return b''
    return b.raw[:g.value]
def wr(a,data):
    g=ctypes.c_size_t(0)
    return k32.WriteProcessMemory(ctypes.c_void_p(h), ctypes.c_void_p(a), data, len(data), ctypes.byref(g))

k32.VirtualProtectEx.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, wintypes.DWORD, ctypes.POINTER(wintypes.DWORD)]
oldp=wintypes.DWORD(0)
pg=(BASE+BP_RVA) & ~0xFFF
print('protect', k32.VirtualProtectEx(ctypes.c_void_p(h), ctypes.c_void_p(pg), 0x1000, 0x40, ctypes.byref(oldp)))
orig=rd(BASE+BP_RVA,1)
print('orig byte', orig.hex())
print('write bp ok', wr(BASE+BP_RVA, b'\xcc'), 'now', rd(BASE+BP_RVA,1).hex())

if not k32.DebugActiveProcess(pid):
    print('attach failed', ctypes.get_last_error()); sys.exit(1)
k32.DebugSetProcessKillOnExit(False)
print('attached')

buf=(ctypes.c_byte*200)()
ev=ctypes.cast(buf, ctypes.c_void_p)
md=Cs(CS_ARCH_X86, CS_MODE_64)
def ctxof(tid, flags=0x00100003):
    ht=k32.OpenThread(0x1F03FF,False,tid)
    if not ht: return None,None
    raw=(ctypes.c_byte*(0x4D0+16))()
    a=ctypes.addressof(raw); al=(a+15)&~15
    ctypes.memmove(al+0x30, struct.pack('<I',flags), 4)
    if not k32.GetThreadContext(ctypes.c_void_p(ht), ctypes.c_void_p(al)):
        return None,None
    b=bytes(raw); off=al-a
    d={}
    for name,o in (('rax',0x78),('rcx',0x80),('rdx',0x88),('rbx',0x90),('rsp',0x98),('rbp',0xA0),('rsi',0xA8),('rdi',0xB0),('r8',0xB8),('r9',0xC0),('r10',0xC8),('r11',0xD0),('r12',0xD8),('r13',0xE0),('r14',0xE8),('r15',0xF0),('rip',0xF8),('efl',0x44)):
        d[name]=struct.unpack_from('<Q', b, off+o)[0] if o!=0x44 else struct.unpack_from('<I', b, off+o)[0]
    return ht, (d, al)
steps=0; hit=False; out=[]
t0=time.time()
while steps < STEPS and time.time()-t0 < 60:
    if not k32.WaitForDebugEvent(ev, 15000):
        out.append('wait timeout'); break
    code=struct.unpack_from('<I', buf, 0)[0]
    tid=struct.unpack_from('<I', buf, 8)[0]
    exc=None
    if code==1:
        exc=struct.unpack_from('<I', buf, 16)[0]
        addr=struct.unpack_from('<Q', buf, 32)[0]
    if code==1:
        if exc==0x80000003 and addr==BASE+BP_RVA:
            wr(BASE+BP_RVA, orig)
            ht,(d,al)=ctxof(tid)
            out.append('--- BP hit regs: ' + ' '.join('%s=%x'%(k,v) for k,v in d.items() if k!='efl'))
            # 设 TF 单步
            d['efl']|=0x100
            ctx=(ctypes.c_byte*0x4D0)()
            ctypes.memmove(ctypes.addressof(ctx), al, 0x4D0)
            struct.pack_into('<I', ctx, 0x44, d['efl'])
            k32.SetThreadContext(ctypes.c_void_p(ht), ctypes.byref(ctx))
            hit=True
            k32.ContinueDebugEvent(pid, tid, 0x00010002)
        elif exc==0x80000004 and hit:
            ht,(d,al)=ctxof(tid)
            rip=d['rip']; b=rd(rip,16)
            i1=None
            for ins in md.disasm(b, rip):
                i1=ins; break
            out.append('%08x %-6s %s   [rsp=%x rdi=%x rsi=%x rax=%x]' % (rip, i1.mnemonic if i1 else '?', i1.op_str if i1 else b.hex(), d['rsp'], d['rdi'], d['rsi'], d['rax']))
            steps+=1
            k32.ContinueDebugEvent(pid, tid, 0x00010002)
        else:
            out.append('exception code=%08x addr=%x' % (exc, addr))
            k32.ContinueDebugEvent(pid, tid, 0x00010001)
    else:
        k32.ContinueDebugEvent(pid, tid, 0x00010002)
        out.append('event code=%d tid=%d' % (code, tid))
for l in out[:200]: print(l)
print('steps', steps)
