import ctypes, time, win32gui, win32con, win32process, win32api
pid=18024
texts=[]
def enum_cb(h, acc):
    try:
        p=win32process.GetWindowThreadProcessId(h)[1]
        if p==pid and win32gui.IsWindowVisible(h) and win32gui.GetClassName(h)=='#32770':
            buf=ctypes.create_unicode_buffer(1024)
            for ctl in range(0x1000):
                pass
            acc.append(h)
    except Exception: pass
    return True
def click(h):
    # 找 OK 按钮
    childs=[]
    def cb(ch, a):
        a.append(ch); return True
    win32gui.EnumChildWindows(h, cb, childs)
    for ch in childs:
        if win32gui.GetClassName(ch) in ('Button','Static') and win32gui.GetWindowText(ch)=='确定':
            win32gui.SendMessage(ch, win32con.BM_CLICK, 0, 0); return True
    # 兜底: 发 IDOK
    win32gui.SendMessage(h, win32con.WM_COMMAND, 1, 0)
    return False
end=time.time()+20
while time.time()<end:
    ws=[]
    win32gui.EnumWindows(enum_cb, ws)
    if ws:
        h=ws[0]
        t=win32gui.GetWindowText(h)
        if t not in texts: texts.append(t)
        click(h); time.sleep(0.35)
    else:
        time.sleep(0.2)
print('共', len(texts), '种弹窗')
for t in texts[:40]: print(repr(t))
