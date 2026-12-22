import re
s=open('dbgtrace.py',encoding='utf-8').read()
s=s.replace("""orig=rd(BASE+BP_RVA,1)
print('orig byte', orig.hex())
wr(BASE+BP_RVA, b'\\xcc')""",
"""k32.VirtualProtectEx.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, wintypes.DWORD, ctypes.POINTER(wintypes.DWORD)]
oldp=wintypes.DWORD(0)
pg=(BASE+BP_RVA) & ~0xFFF
print('protect', k32.VirtualProtectEx(ctypes.c_void_p(h), ctypes.c_void_p(pg), 0x1000, 0x40, ctypes.byref(oldp)))
orig=rd(BASE+BP_RVA,1)
print('orig byte', orig.hex())
print('write bp ok', wr(BASE+BP_RVA, b'\\xcc'), 'now', rd(BASE+BP_RVA,1).hex())""")
s=s.replace("if not k32.WaitForDebugEvent(ev, 8000):","if not k32.WaitForDebugEvent(ev, 15000):")
s=s.replace("""        k32.ContinueDebugEvent(pid, tid, 0x00010002)
for l in out""","""        k32.ContinueDebugEvent(pid, tid, 0x00010002)
        out.append('event code=%d tid=%d' % (code, tid))
for l in out""")
open('dbgtrace2.py','w',encoding='utf-8').write(s)
