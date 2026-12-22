import ctypes, time, sys
from ctypes import wintypes
u32=ctypes.WinDLL('user32', use_last_error=True)
EnumWindows=u32.EnumWindows
EnumChildWindows=u32.EnumChildWindows
GetWindowThreadProcessId=u32.GetWindowThreadProcessId
GetClassNameW=u32.GetClassNameW
GetWindowTextW=u32.GetWindowTextW
IsWindowVisible=u32.IsWindowVisible
SendMessageW=u32.SendMessageW
pid=int(sys.argv[1]); secs=int(sys.argv[2]) if len(sys.argv)>2 else 20
texts=[]
WNDENUMPROC=ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def text_of(h):
    b=ctypes.create_unicode_buffer(2048); GetWindowTextW(h,b,2048); return b.value
def class_of(h):
    b=ctypes.create_unicode_buffer(256); GetClassNameW(h,b,256); return b.value
def tops():
    out=[]
    def cb(h,l):
        p=wintypes.DWORD()
        GetWindowThreadProcessId(h, ctypes.byref(p))
        if p.value==pid and IsWindowVisible(h) and class_of(h)=='#32770':
            out.append(h)
        return True
    EnumWindows(WNDENUMPROC(cb), 0); return out
def childs(h):
    out=[]
    def cb(ch,l):
        out.append(ch); return True
    EnumChildWindows(h, WNDENUMPROC(cb), 0); return out
def dialog_text(h):
    parts=[]
    for ch in childs(h):
        if class_of(ch) in ('Static','Edit'):
            t=text_of(ch)
            if t: parts.append(t)
    return ' | '.join(parts)
def click_ok(h):
    for ch in childs(h):
        if class_of(ch)=='Button' and text_of(ch).strip() in ('确定','OK'):
            SendMessageW(ch, 0x00F5, 0, 0); return
    SendMessageW(h, 0x0111, 1, 0)
end=time.time()+secs
while time.time()<end:
    ws=tops()
    if ws:
        h=ws[0]; t=dialog_text(h)
        if t not in texts: texts.append(t)
        click_ok(h); time.sleep(0.3)
    else:
        time.sleep(0.15)
print('dialogs seen:', len(texts))
for t in texts[:50]: print(' ', t[:200])
