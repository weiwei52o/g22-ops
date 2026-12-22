import ctypes, time
k32=ctypes.WinDLL('kernel32')
k32.VirtualAlloc.restype=ctypes.c_void_p
k32.VirtualAlloc.argtypes=[ctypes.c_void_p, ctypes.c_size_t, ctypes.c_ulong, ctypes.c_ulong]
def mk(bs):
    a=k32.VirtualAlloc(None, len(bs)+16, 0x3000, 0x40)
    ctypes.memmove(a, bytes(bs), len(bs))
    return ctypes.CFUNCTYPE(ctypes.c_uint64)(a)
rdtsc=mk([0x0F,0x31, 0x48,0xC1,0xE2,0x20, 0x48,0x09,0xD0, 0xC3])
qpc=ctypes.WinDLL('kernel32').QueryPerformanceCounter
qf=ctypes.WinDLL('kernel32').QueryPerformanceFrequency
fr=ctypes.c_int64(); qf(ctypes.byref(fr))
print('QPC 频率', fr.value)
p0=ctypes.c_int64(); qpc(ctypes.byref(p0)); t0=rdtsc()
time.sleep(1.0)
p1=ctypes.c_int64(); qpc(ctypes.byref(p1)); t1=rdtsc()
dp=p1.value-p0.value; dt=t1-t0
print('约1秒: rdtsc 增量=%d  QPC 增量=%d(应≈%d)' % (dt, dp, fr.value))
if dp>0: print('推算 TSC=%.3f GHz' % (dt/(dp/fr.value)/1e9))
bad=0
for i in range(3000):
    a=rdtsc(); b=rdtsc()
    if b<=a: bad+=1
print('3000 次连续 rdtsc 非递增:', bad)
