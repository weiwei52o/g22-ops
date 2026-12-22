import hashlib, os, time
src=r"D:\MabinogiPotato\package\gfx1_SQ.pack"
out=r"D:\g22\_newshop\server\_master\updates\package\gfx1_SQ.pack.chunks"
BS=1048576
t=time.time(); off=0; n=0
with open(src,"rb") as f, open(out,"w",encoding="utf-8",newline="\n") as w:
    while True:
        b=f.read(BS)
        if not b: break
        w.write("%d %d %s\n"%(off,len(b),hashlib.md5(b).hexdigest()))
        off+=len(b); n+=1
print("blocks",n,"size",off,"耗时%.1fs"%(time.time()-t),"chunks bytes",os.path.getsize(out))
