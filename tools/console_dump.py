import ctypes, sys
from ctypes import wintypes

# 读取指定进程控制台的可见文本（跳过隐藏/最小化不影响缓冲区读取）
pid = int(sys.argv[1])
k32 = ctypes.WinDLL('kernel32', use_last_error=True)

class COORD(ctypes.Structure):
    _fields_ = [('X', ctypes.c_short), ('Y', ctypes.c_short)]

class SMALL_RECT(ctypes.Structure):
    _fields_ = [('Left', ctypes.c_short), ('Top', ctypes.c_short),
                ('Right', ctypes.c_short), ('Bottom', ctypes.c_short)]

class CONSOLE_SCREEN_BUFFER_INFO(ctypes.Structure):
    _fields_ = [('dwSize', COORD), ('dwCursorPosition', COORD),
                ('wAttributes', wintypes.WORD), ('srWindow', SMALL_RECT),
                ('dwMaximumWindowSize', COORD)]

k32.FreeConsole()
if not k32.AttachConsole(pid):
    print('AttachConsole 失败 err=%d' % ctypes.get_last_error()); sys.exit(1)

h = k32.CreateFileW('CONOUT$', 0x80000000 | 0x40000000, 0, None, 3, 0, None)
if not h:
    print('打开 CONOUT$ 失败 err=%d' % ctypes.get_last_error()); sys.exit(1)

info = CONSOLE_SCREEN_BUFFER_INFO()
k32.GetConsoleScreenBufferInfo(h, ctypes.byref(info))
w = info.dwSize.X
rows = info.dwSize.Y
chars = wintypes.DWORD(0)
buf = (ctypes.c_wchar * (w * rows))()
rect = SMALL_RECT(0, 0, w - 1, rows - 1)
k32.ReadConsoleOutputCharacterW(h, buf, w * rows, COORD(0, 0), ctypes.byref(chars), ctypes.byref(rect))
text = ''.join(buf[:chars.value])
lines = [ln.rstrip() for ln in text.split('\n')]
while lines and not lines[-1].strip():
    lines.pop()
print('\n'.join(lines[-40:]))
k32.CloseHandle(h)
k32.FreeConsole()
