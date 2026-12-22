import ctypes, ctypes.wintypes as w, sys

k32 = ctypes.WinDLL('kernel32', use_last_error=True)
psapi = ctypes.WinDLL('psapi', use_last_error=True)

pid = int(sys.argv[1])
hProc = k32.OpenProcess(0x1F0FFF, False, pid)
if not hProc:
    print('OpenProcess failed', ctypes.get_last_error()); sys.exit(1)

# ---- modules ----
class MODINFO(ctypes.Structure):
    _fields_ = [('lpBaseOfDll', ctypes.c_void_p), ('SizeOfImage', w.DWORD), ('EntryPoint', ctypes.c_void_p)]

hMods = (ctypes.c_void_p * 2048)()
cbNeeded = ctypes.c_ulong(0)
psapi.EnumProcessModulesEx(hProc, hMods, ctypes.sizeof(hMods), ctypes.byref(cbNeeded), 3)
n = cbNeeded.value // ctypes.sizeof(ctypes.c_void_p)
mods = []
for i in range(n):
    mi = MODINFO()
    hm = ctypes.c_void_p(hMods[i])
    if psapi.GetModuleInformation(hProc, hm, ctypes.byref(mi), ctypes.sizeof(mi)):
        buf = ctypes.create_unicode_buffer(260)
        psapi.GetModuleBaseNameW(hProc, hm, buf, 260)
        mods.append((mi.lpBaseOfDll, mi.SizeOfImage, buf.value))

def resolve(addr):
    for base, size, name in mods:
        if base <= addr < base + size:
            return '%s+0x%x' % (name, addr - base)
    return None

# ---- threads ----
class THREADENTRY32(ctypes.Structure):
    _fields_ = [('dwSize', w.DWORD), ('cntUsage', w.DWORD), ('th32ThreadID', w.DWORD),
                ('th32OwnerProcessID', w.DWORD), ('tpBasePri', ctypes.c_long),
                ('tpDeltaPri', ctypes.c_long), ('dwFlags', w.DWORD)]

snap = k32.CreateToolhelp32Snapshot(0x4, pid)
te = THREADENTRY32(); te.dwSize = ctypes.sizeof(te)
buf = (ctypes.c_byte * 0x4D0)()
readbuf = (ctypes.c_byte * 0x2000)()

def q(buf, off):
    return ctypes.c_uint64.from_buffer_copy(ctypes.string_at(ctypes.addressof(buf) + off, 8)).value

ok = k32.Thread32First(snap, ctypes.byref(te))
while ok:
    if te.th32OwnerProcessID == pid:
        hT = k32.OpenThread(0x1FFFFF, False, te.th32ThreadID)
        if hT:
            k32.SuspendThread(hT)
            ctypes.memset(buf, 0, ctypes.sizeof(buf))
            ctypes.c_uint32.from_buffer_copy(b'\x01\x00\x10\x00').value
            buf[0x30] = 0x01; buf[0x31] = 0x00; buf[0x32] = 0x10; buf[0x33] = 0x00
            r = k32.GetThreadContext(hT, buf)
            rip = q(buf, 0xF8); rsp = q(buf, 0x98)
            print('== thread %d  GetThreadContext=%d  rip=0x%X  rsp=0x%X  %s' % (
                te.th32ThreadID, r, rip, rsp, resolve(rip) or 'unmapped'))
            if r and 0x10000 < rsp < 0x7FFFFFFFFFFF:
                got = ctypes.c_ulong(0)
                if k32.ReadProcessMemory(hProc, ctypes.c_void_p(rsp), readbuf, 0x2000, ctypes.byref(got)):
                    frames = []
                    for off in range(0, 0x2000 - 8, 8):
                        v = q(readbuf, off)
                        if v == 0: continue
                        r2 = resolve(v)
                        if r2 and ('GameServer' in r2 or 'D64' in r2 or 'ServerBase' in r2 or 'Mint' in r2 or 'ntdll' in r2):
                            frames.append('      stack+0x%03X -> %s' % (off, r2))
                    print('   返回地址候选（栈扫描）:')
                    for f in frames[:25]: print(f)
            k32.ResumeThread(hT)
            k32.CloseHandle(hT)
    ok = k32.Thread32Next(snap, ctypes.byref(te))
k32.CloseHandle(snap)
