import ctypes, sys
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
k32.FreeConsole()
pid=int(sys.argv[1])
if not k32.AttachConsole(wintypes.DWORD(pid)):
    print('attach failed', ctypes.get_last_error()); sys.exit(1)
k32.CreateFileW.restype=wintypes.HANDLE
h=k32.CreateFileW(wintypes.LPCWSTR('CONOUT$'), 0xC0000000, 3, None, 3, 0, None)
class COORD(ctypes.Structure): _fields_=[('X',ctypes.c_short),('Y',ctypes.c_short)]
class SMALL_RECT(ctypes.Structure): _fields_=[('Left',ctypes.c_short),('Top',ctypes.c_short),('Right',ctypes.c_short),('Bottom',ctypes.c_short)]
class CSBI(ctypes.Structure): _fields_=[('dwSize',COORD),('dwCursorPosition',COORD),('wAttributes',wintypes.WORD),('srWindow',SMALL_RECT),('dwMaximumWindowSize',COORD)]
info=CSBI()
k32.GetConsoleScreenBufferInfo(h, ctypes.byref(info))
w=info.dwSize.X; hgt=info.dwSize.Y
print('buffer', w, hgt, 'cursor', info.dwCursorPosition.X, info.dwCursorPosition.Y)
buf=ctypes.create_unicode_buffer(w)
rows=[]
for y in range(hgt):
    n=wintypes.DWORD(0)
    k32.ReadConsoleOutputCharacterW(h, buf, wintypes.DWORD(w), COORD(0,y), ctypes.byref(n))
    rows.append(buf.value.rstrip())
# 去掉末尾空行
while rows and not rows[-1]: rows.pop()
print('--- full console ('+str(len(rows))+' rows) ---')
for r in rows: print(r)
