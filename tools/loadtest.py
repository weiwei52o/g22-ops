import ctypes, os
G=r'D:\g22\server_yd\server\GameServer64_ch1'
k32=ctypes.WinDLL('kernel32', use_last_error=True)
k32.LoadLibraryW.argtypes=[ctypes.c_wchar_p]; k32.LoadLibraryW.restype=ctypes.c_void_p
k32.FreeLibrary.argtypes=[ctypes.c_void_p]
for n in ['Packing_d_64.dll','Packing_v100_d_64.dll','AntiCpXSvr64.dll','ESLD64.dll','ServiceHack.dll','ServerBaseD64.dll','MintD64.dll','StandardD64.dll']:
    p=os.path.join(G,n)
    if not os.path.exists(p):
        print('%-24s MISSING' % n); continue
    h=k32.LoadLibraryW(p)
    err=ctypes.get_last_error()
    print('%-24s %s  err=0x%08x' % (n, 'OK' if h else 'FAIL', err))
    if h: k32.FreeLibrary(ctypes.c_void_p(h))
