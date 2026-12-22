import ctypes, ctypes.wintypes as wt, struct, time, collections, sys

# ---------- PE helpers ----------
exe = r"D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe"
data = open(exe, "rb").read()
e_lfanew = struct.unpack_from("<I", data, 0x3C)[0]
nsec = struct.unpack_from("<H", data, e_lfanew + 6)[0]
opt = e_lfanew + 24
size_opt = struct.unpack_from("<H", data, e_lfanew + 20)[0]
image_base = struct.unpack_from("<Q", data, opt + 24)[0]
secs = []
so = opt + size_opt
for i in range(nsec):
    off = so + i * 40
    name = data[off:off+8].rstrip(b"\0").decode(errors="ignore")
    vsize, va, rawsize, rawptr = struct.unpack_from("<IIII", data, off + 8)
    secs.append((name, va, vsize, rawptr, rawsize))

def rva2off(rva):
    for name, va, vsize, rawptr, rawsize in secs:
        if va <= rva < va + max(vsize, rawsize):
            return rawptr + (rva - va)
    return None

def read_rva(rva, n):
    o = rva2off(rva)
    return data[o:o+n] if o is not None else b""

print("image_base=0x%X" % image_base)
for s in secs:
    print("  %-8s va=0x%X vsize=0x%X" % (s[0], s[1], s[2]))

# ---------- process access ----------
k32 = ctypes.WinDLL("kernel32", use_last_error=True)
PROCESS_QUERY = 0x0400
PROCESS_VM_READ = 0x0010
Op = k32.OpenProcess
Op.argtypes = [wt.DWORD, wt.BOOL, wt.DWORD]
Op.restype = wt.HANDLE
OpenThread = k32.OpenThread
OpenThread.argtypes = [wt.DWORD, wt.BOOL, wt.DWORD]
OpenThread.restype = wt.HANDLE
SuspendThread = k32.SuspendThread
SuspendThread.argtypes = [wt.HANDLE]
ResumeThread = k32.ResumeThread
ResumeThread.argtypes = [wt.HANDLE]
GetThreadContext = k32.GetThreadContext
GetThreadContext.argtypes = [wt.HANDLE, ctypes.c_void_p]
ReadProcessMemory = k32.ReadProcessMemory
ReadProcessMemory.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
CloseHandle = k32.CloseHandle

pid = int(sys.argv[1]); tid = int(sys.argv[2])
h = Op(PROCESS_QUERY | PROCESS_VM_READ, False, pid)
ht = OpenThread(0x0008 | 0x0002, False, tid)
if not h or not ht:
    print("open failed", ctypes.get_last_error()); sys.exit(1)

CTX_SIZE = 0x4D0
buf = ctypes.create_string_buffer(CTX_SIZE)
rips = []
rsp = 0
for i in range(400):
    SuspendThread(ht)
    ctypes.memset(buf, 0, CTX_SIZE)
    ctypes.c_uint32.from_buffer(buf, 0x30).value = 0x00100007
    if not GetThreadContext(ht, ctypes.byref(buf)):
        print("GetThreadContext failed", ctypes.get_last_error()); break
    rip = ctypes.c_uint64.from_buffer(buf, 0xF8).value
    rsp = ctypes.c_uint64.from_buffer(buf, 0x98).value
    rips.append(rip)
    ResumeThread(ht)
    time.sleep(0.002)

cnt = collections.Counter(rips)
print("\n=== RIP 热点（RVA）===")
for rip, c in cnt.most_common(12):
    print("0x%X  (RVA 0x%X)  %d 次" % (rip, rip - image_base, c))

hot = cnt.most_common(1)[0][0]
hot_rva = hot - image_base

# ---------- stack scan ----------
csize = ctypes.c_size_t()
stackbuf = ctypes.create_string_buffer(0x4000)
ok = ReadProcessMemory(h, ctypes.c_void_p(rsp), stackbuf, 0x4000, ctypes.byref(csize))
print("\nRSP=0x%X read=%s bytes=%d" % (rsp, bool(ok), csize.value))
print("=== 栈上疑似返回地址（RVA）===")
seen = 0
for off in range(0, csize.value - 8, 8):
    q = struct.unpack_from("<Q", stackbuf.raw, off)[0]
    if image_base <= q < image_base + 0x200000:
        rva = q - image_base
        o = rva2off(rva)
        if o and data[o] != 0:
            print("  stack+0x%03X  0x%X  RVA 0x%X" % (off, q, rva))
            seen += 1
            if seen > 25: break

# ---------- disassembly ----------
try:
    import capstone
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
    md.detail = False
    def dis(rva_start, length=0x120, label=""):
        code = read_rva(rva_start, length)
        print("\n=== disasm %s RVA 0x%X ===" % (label, rva_start))
        for ins in md.disasm(code, image_base + rva_start):
            print("0x%X  %-28s %s %s" % (ins.address, ins.bytes.hex(), ins.mnemonic, ins.op_str))
    dis(hot_rva - 0x80, 0x140, "hot")
except Exception as e:
    print("capstone error", e)
