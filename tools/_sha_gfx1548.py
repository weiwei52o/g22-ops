import hashlib, shutil, os, time
p=r"D:\MabinogiPotato\package\gfx1_SQ.pack"
t=time.time()
h=hashlib.sha256()
with open(p,"rb") as f:
    while True:
        b=f.read(4*1024*1024)
        if not b: break
        h.update(b)
print("local size", os.path.getsize(p), "sha256", h.hexdigest(), "耗时%.1fs"%(time.time()-t))
