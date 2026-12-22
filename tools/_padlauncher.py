import io, os, shutil, hashlib
orig=r"D:\g22\_newshop\server\_master\updates\G22Launcher.exe"
build=r"D:\g22\_tools\_build_launcher_icon.exe"
ob=io.open(orig,"rb").read()
overlay=ob[4281856:]
nb=io.open(build,"rb").read()
target=4490000
pad=target-len(nb)
assert pad>0 and pad<=len(overlay), (pad,len(overlay))
new=nb+overlay[:pad]
io.open(build,"wb").write(new)
print("新 exe:",len(new),"字节", hashlib.sha256(new).hexdigest())
# 校验尾部是原来同样的 pad 文本
print("尾部样例:", repr(new[-40:]))
