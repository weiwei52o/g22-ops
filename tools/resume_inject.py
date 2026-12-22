import ctypes, time, sys, os
from ctypes import wintypes

# 向指定控制台进程注入一行命令（默认 resume 1），用于把频道服从挂起状态唤醒
# 用法: python resume_inject.py <pid> [command] [repeat]
pid = int(sys.argv[1])
cmd = sys.argv[2] if len(sys.argv) > 2 else 'resume 1'
rep = int(sys.argv[3]) if len(sys.argv) > 3 else 1

k32 = ctypes.WinDLL('kernel32', use_last_error=True)
k32.CreateFileW.restype = wintypes.HANDLE

class KEY_EVENT_RECORD(ctypes.Structure):
    _fields_ = [('bKeyDown', wintypes.BOOL), ('wRepeatCount', wintypes.WORD),
                ('wVirtualKeyCode', wintypes.WORD), ('wVirtualScanCode', wintypes.WORD),
                ('UnicodeChar', wintypes.WCHAR), ('dwControlKeyState', wintypes.DWORD)]

class _U(ctypes.Union):
    _fields_ = [('KeyEvent', KEY_EVENT_RECORD), ('pad', ctypes.c_byte * 16)]

class INPUT_RECORD(ctypes.Structure):
    _fields_ = [('EventType', wintypes.WORD), ('Event', _U)]

def inject(target_pid, text):
    k32.FreeConsole()
    if not k32.AttachConsole(target_pid):
        return 'AttachConsole 失败 err=%d' % ctypes.get_last_error()
    h = k32.CreateFileW('CONIN$', 0x80000000 | 0x40000000, 0, None, 3, 0, None)
    if not h:
        return '打开 CONIN$ 失败 err=%d' % ctypes.get_last_error()
    recs = []
    for ch in text:
        vk = 0x0D if ch in '\r\n' else (0x20 if ch == ' ' else ord(ch.upper()))
        r = INPUT_RECORD()
        r.EventType = 1
        r.Event.KeyEvent.bKeyDown = True
        r.Event.KeyEvent.wRepeatCount = 1
        r.Event.KeyEvent.wVirtualKeyCode = vk
        r.Event.KeyEvent.wVirtualScanCode = 0
        r.Event.KeyEvent.UnicodeChar = ch
        r.Event.KeyEvent.dwControlKeyState = 0
        recs.append(r)
    arr = (INPUT_RECORD * len(recs))(*recs)
    n = wintypes.DWORD(0)
    ok = k32.WriteConsoleInputW(h, arr, len(recs), ctypes.byref(n))
    k32.CloseHandle(h)
    k32.FreeConsole()
    return '写入 %d 条事件 ok=%s' % (len(recs), bool(ok))

print('目标 PID', pid, '命令', repr(cmd))
for i in range(rep):
    print('第%d次: %s' % (i + 1, inject(pid, cmd + '\r\n')))
    time.sleep(3)
