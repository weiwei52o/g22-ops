import ctypes, sys, time
from ctypes import wintypes
k32=ctypes.WinDLL('kernel32', use_last_error=True)
k32.FreeConsole()
if not k32.AttachConsole(int(sys.argv[1])):
    print('AttachConsole 失败 err=%d' % ctypes.get_last_error()); sys.exit(1)
h=k32.CreateFileW('CONOUT$', 0xC0000000, 3, None, 3, 0, None)
if h in (0, -1, 0xFFFFFFFFFFFFFFFF):
    print('打不开 CONOUT$ err=%d' % ctypes.get_last_error()); sys.exit(1)
class CSBI(ctypes.Structure):
    _fields_=[('dwSize',wintypes._COORD),('dwCursorPosition',wintypes._COORD),('wAttributes',wintypes.WORD),
              ('srWindow',wintypes.SMALL_RECT),('dwMaximumWindowSize',wintypes._COORD)]
csbi=CSBI(); k32.GetConsoleScreenBufferInfo(ctypes.c_void_p(h), ctypes.byref(csbi))
W=csbi.dwSize.X; H=csbi.dwSize.Y
print('控制台缓冲区 %d x %d, 光标行=%d' % (W,H,csbi.dwCursorPosition.Y))
class CHARINFO(ctypes.Structure):
    _fields_=[('UnicodeChar',wintypes.WCHAR),('Attributes',wintypes.WORD)]
buf=(CHARINFO*(W*H))()
read=ctypes.c_int(0)
coord=wintypes._COORD(0,0)
ok=k32.ReadConsoleOutputW(ctypes.c_void_p(h), buf, ctypes.byref(coord), W, H, 0, W, ctypes.byref(read))
print('读取=%d 单元 ok=%s' % (read.value, bool(ok)))
lines=[]
for r in range(H):
    s=''.join(buf[r*W+c].UnicodeChar for c in range(W)).rstrip()
    if s.strip(): lines.append((r,s))
print('非空行数:', len(lines))
for r,s in lines[-60:]: print('%3d | %s' % (r,s))
