import ctypes
from ctypes import wintypes
user32 = ctypes.WinDLL('user32', use_last_error=True)
user32.EnumWindows.argtypes = [ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM), wintypes.LPARAM]
user32.EnumChildWindows.argtypes = [wintypes.HWND, ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM), wintypes.LPARAM]
user32.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetClassNameW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetParent.argtypes = [wintypes.HWND]
user32.GetParent.restype = wintypes.HWND
user32.SendMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
user32.SendMessageW.restype = ctypes.c_ssize_t
user32.IsWindowVisible.argtypes = [wintypes.HWND]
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

tops = []
def top_cb(h, lp):
    if gtext(h) == 'Feature error':
        pid = wintypes.DWORD()
        user32.GetWindowThreadProcessId(h, ctypes.byref(pid))
        tops.append((h, pid.value, user32.IsWindowVisible(h)))
    return True
user32.EnumWindows(CB(top_cb), 0)

print('找到弹窗:', len(tops))
for h, pid, vis in tops:
    print(f'\nHWND={h} PID={pid} visible={vis} class={gclass(h)}')
    kids = []
    def kid_cb(c, lp):
        kids.append((c, gclass(c), gtext(c), user32.IsWindowVisible(c)))
        return True
    user32.EnumChildWindows(h, CB(kid_cb), 0)
    for c, cls, t, v in kids:
        print(f'   child hwnd={c} class={cls} text=[{t}] visible={v}')
    clicked = False
    for c, cls, t, v in kids:
        if cls.lower() == 'button' or t in ('确定', 'OK', 'Yes'):
            user32.SendMessageW(c, 0x00F5, 0, 0)   # BM_CLICK
            print(f'   -> BM_CLICK 到 hwnd={c} [{t or cls}]')
            clicked = True
    if not clicked:
        # 退路：向父窗口发 WM_COMMAND IDOK(1)
        user32.PostMessageW(h, 0x0111, 1, 0)
        print('   -> 无按钮，已发 WM_COMMAND IDOK')
