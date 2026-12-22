import struct, ctypes, os, shutil
from ctypes import wintypes
ico=r"D:\MabinogiPotato\system\icon_luoqi.ico"
src=r"D:\g22\_newshop\server\_master\updates\G22Launcher.exe"
dst=r"D:\g22\_tools\_build_launcher_icon.exe"

ib=open(ico,"rb").read()
res,typ,cnt=struct.unpack_from("<HHH", ib, 0)
items=[]
for i in range(cnt):
    off=6+i*16
    w,h,cc,r,pl,bpp,sz,img=struct.unpack_from("<BBBBHHII", ib, off)
    w=256 if w==0 else w; h=256 if h==0 else h
    items.append((w,h,bpp,sz,ib[img:img+sz]))
items.sort(key=lambda x:x[0])
print("ico 图像:", [(w,h,bpp,sz) for w,h,bpp,sz,_ in items])

# 复制原 exe 到目标
shutil.copy2(src,dst)

k=ctypes.windll.kernel32
k.BeginUpdateResourceW.restype=wintypes.HANDLE
k.BeginUpdateResourceW.argtypes=[wintypes.LPCWSTR, wintypes.BOOL]
k.UpdateResourceW.argtypes=[wintypes.HANDLE, wintypes.LPCWSTR, wintypes.LPCWSTR, wintypes.WORD, wintypes.LPVOID, wintypes.DWORD]
k.EndUpdateResourceW.argtypes=[wintypes.HANDLE, wintypes.BOOL]

def mkid(i): return ctypes.cast(ctypes.c_void_p(i), wintypes.LPCWSTR)

h=k.BeginUpdateResourceW(dst, False)
if not h: raise SystemExit("BeginUpdateResource failed")
# RT_ICON=3, 1..7
for idx,(w,hgt,bpp,sz,data) in enumerate(items, start=1):
    buf=ctypes.create_string_buffer(data, len(data))
    ok=k.UpdateResourceW(h, mkid(3), mkid(idx), 0, buf, len(data))
    if not ok: raise SystemExit(f"UpdateResource icon {idx} failed")
# RT_GROUP_ICON=14, id 32512
grp=struct.pack("<HHH",0,1,len(items))
for idx,(w,hgt,bpp,sz,data) in enumerate(items, start=1):
    grp+=struct.pack("<BBBBHHIH", w%256, hgt%256, 0, 0, 1, bpp if bpp<256 else 32, sz, idx)
buf=ctypes.create_string_buffer(grp, len(grp))
ok=k.UpdateResourceW(h, mkid(14), mkid(32512), 0, buf, len(grp))
if not ok: raise SystemExit("UpdateResource group failed")
if not k.EndUpdateResourceW(h, False): raise SystemExit("EndUpdateResource failed")
print("新文件", dst, os.path.getsize(dst))
