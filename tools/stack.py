import ctypes, ctypes.wintypes as wt, struct, time, collections, sys

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
PROCESS_QUERY = 0x0400; PROCESS_VM_READ = 0x0010
Op = k32.OpenProcess; Op.argtypes=[wt.DWORD, wt.BOOL, wt.DWORD]; Op.restype=wt.HANDLE
OT = k32.OpenThread; OT.argtypes=[wt.DWORD, wt.BOOL, wt.DWORD]; OT.restype=wt.HANDLE
ST = k32.SuspendThread; ST.argtypes=[wt.HANDLE]
RT = k32.ResumeThread; RT.argtypes=[wt.HANDLE]
GTC = k32.GetThreadContext; GTC.argtypes=[wt.HANDLE, ctypes.c_void_p]
RPM = k32.ReadProcessMemory; RPM.argtypes=[wt.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]

pid = int(sys.argv[1]); tid = int(sys.argv[2])
h = Op(PROCESS_QUERY|PROCESS_VM_READ, False, pid)
ht = OT(0x0008|0x0002, False, tid)
print("handles", bool(h), bool(ht))

raw = ctypes.create_string_buffer(0x4D0 + 32)
aligned = (ctypes.addressof(raw) + 15) & ~15
buf = ctypes.cast(aligned, ctypes.c_void_p)

rips = []; rsp = 0
for i in range(300):
    ST(ht)
    ctypes.memset(aligned, 0, 0x4D0)
    struct.pack_into("<I", raw, aligned - ctypes.addressof(raw) + 0x30, 0x00100007)
    if not GTC(ht, buf):
        print("GTC fail", ctypes.get_last_error())
    else:
        off = aligned - ctypes.addressof(raw)
        rip = struct.unpack_from("<Q", raw, off + 0xF8)[0]
        rsp = struct.unpack_from("<Q", raw, off + 0x98)[0]
        rips.append(rip)
    RT(ht)
    time.sleep(0.002)

print("samples", len(rips), "RSP=0x%X" % rsp)
base = 0x140000000
for rip, c in collections.Counter(rips).most_common(8):
    print("0x%X RVA 0x%X  %d" % (rip, rip-base, c))

csize = ctypes.c_size_t()
sb = ctypes.create_string_buffer(0x4000)
ok = RPM(h, ctypes.c_void_p(rsp), sb, 0x4000, ctypes.byref(csize))
print("stack read", bool(ok), csize.value)
txt = sb.raw
chain = []
for o in range(0, csize.value - 8, 8):
    q = struct.unpack_from("<Q", txt, o)[0]
    if base <= q < base + 0x1A2000:
        chain.append((o, q - base))
print("stack return candidates:", len(chain))
for o, rva in chain[:20]:
    print("  +0x%03X RVA 0x%X" % (o, rva))
