import ctypes, time
from ctypes import wintypes
user32 = ctypes.WinDLL('user32', use_last_error=True)
user32.EnumWindows.argtypes = [ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM), wintypes.LPARAM]
user32.EnumChildWindows.argtypes = [wintypes.HWND, ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM), wintypes.LPARAM]
user32.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetClassNameW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.SendMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
user32.SendMessageW.restype = ctypes.c_ssize_t
user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
user32.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]

def gtext(h):
    n = user32.GetWindowTextLengthW(h)
    b = ctypes.create_unicode_buffer(n + 1)
    user32.GetWindowTextW(h, b, n + 1)
    return b.value

def gclass(h):
    b = ctypes.create_unicode_buffer(256)
    user32.GetClassNameW(h, b, 256)
    return b.value

CB = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)

def dialogs():
    out = []
    def cb(h, lp):
        if 'Feature error' in gtext(h):
            pid = wintypes.DWORD()
            user32.GetWindowThreadProcessId(h, ctypes.byref(pid))
            out.append((h, pid.value))
        return True
    user32.EnumWindows(CB(cb), 0)
    return out

seen = {}
for rnd in range(150):
    ds = dialogs()
    if not ds:
        print(f'第 {rnd} 轮：无弹窗，结束')
        break
    for h, pid in ds:
        res = {'btn': None, 'msg': ''}
        def cb2(c, lp):
            cls = gclass(c).lower()
            t = gtext(c)
            if cls == 'button':
                res['btn'] = c
            elif cls == 'static' and t:
                res['msg'] = t.replace('\r', ' ').replace('\n', ' ')
            return True
        user32.EnumChildWindows(h, CB(cb2), 0)
        if res['msg']:
            seen.setdefault(pid, []).append(res['msg'])
        if res['btn']:
            user32.SendMessageW(res['btn'], 0x00F5, 0, 0)
        else:
            user32.PostMessageW(h, 0x0111, 1, 0)
    time.sleep(0.2)

print('\n=== 各进程点掉的提示 ===')
for pid, msgs in seen.items():
    print(f'PID {pid}: {len(msgs)} 条')
    for m in msgs:
        print('   ', m[:90])
