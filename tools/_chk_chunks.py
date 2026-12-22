import hashlib
BS=1048576
new=r"D:\MabinogiPotato\package\470_SQ.pack"
old=r"D:\MabinogiPotato\package\470_SQ.pack.bak_previewfix_20261206"
ch=r"D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.chunks"
m={}
for ln in open(ch,encoding="utf-8"):
    o,l,h=ln.split(); m[int(o)]=h.strip()
for idx in (406,412):
    off=idx*BS
    def blk(p):
        with open(p,"rb") as f:
            f.seek(off); b=f.read(BS)
        return hashlib.md5(b).hexdigest()
    print("块%d off=%d chunks=%s new=%s old=%s" % (idx,off,m.get(off),blk(new)[:12],blk(old)[:12]))
