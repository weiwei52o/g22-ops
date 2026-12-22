import ctypes, ctypes.wintypes as w, sys, os, json

k32 = ctypes.WinDLL('kernel32', use_last_error=True)
psapi = ctypes.WinDLL('psapi', use_last_error=True)

pid = int(sys.argv[1])
base = 0x140000000
out = r'D:\g22\_tools\gs_dump.bin'

h = k32.OpenProcess(0x1F0FFF, False, pid)
if not h:
    print('open fail', ctypes.get_last_error()); sys.exit(1)

# find module with base
class MODINFO(ctypes.Structure):
    _fields_ = [('lpBaseOfDll', ctypes.c_void_p), ('SizeOfImage', w.DWORD), ('EntryPoint', ctypes.c_void_p)]
hMods = (ctypes.c_void_p * 2048)()
need = ctypes.c_ulong(0)
psapi.EnumProcessModulesEx(h, hMods, ctypes.sizeof(hMods), ctypes.byref(need), 3)
n = need.value // ctypes.sizeof(ctypes.c_void_p)
info = {}
target = None
for i in range(n):
    mi = MODINFO()
    hm = ctypes.c_void_p(hMods[i])
    if psapi.GetModuleInformation(h, hm, ctypes.byref(mi), ctypes.sizeof(mi)):
        b = ctypes.create_unicode_buffer(260)
        psapi.GetModuleBaseNameW(h, hm, b, 260)
        info[b.value] = (mi.lpBaseOfDll, mi.SizeOfImage)
        if b.value.lower().startswith('gameserver'):
            target = (mi.lpBaseOfDll, mi.SizeOfImage)

print('exe base=0x%X size=0x%X' % target)
b0, sz = target
buf = (ctypes.c_byte * sz)()
got = ctypes.c_ulong(0)
ok = k32.ReadProcessMemory(h, ctypes.c_void_p(b0), buf, sz, ctypes.byref(got))
print('read ok=%d got=%d (0x%X)' % (ok, got.value, got.value))
with open(out, 'wb') as f:
    f.write(ctypes.string_at(ctypes.addressof(buf), got.value))
print('dumped to', out, got.value)

json.dump({k: [v[0], v[1]] for k, v in info.items()}, open(r'D:\g22\_tools\mods.json', 'w'), indent=1)
