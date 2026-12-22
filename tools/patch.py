import re
src=open('xstack.py',encoding='utf-8').read()
src=src.replace("hSnap=k32.CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, pid)",
"""hSnap=k32.CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, pid)
k32.Module32First.argtypes=[ctypes.c_void_p, ctypes.POINTER(MODULEENTRY32)]
k32.Module32Next.argtypes=[ctypes.c_void_p, ctypes.POINTER(MODULEENTRY32)]
k32.Thread32First.argtypes=[ctypes.c_void_p, ctypes.POINTER(THREADENTRY32)]
k32.Thread32Next.argtypes=[ctypes.c_void_p, ctypes.POINTER(THREADENTRY32)]
k32.ReadProcessMemory.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.ReadProcessMemory.restype=wintypes.BOOL
k32.OpenThread.restype=ctypes.c_void_p
k32.OpenThread.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
k32.GetThreadTimes.argtypes=[ctypes.c_void_p]+[ctypes.POINTER(ctypes.c_ulonglong)]*4""")
open('xstack2.py','w',encoding='utf-8').write(src)
