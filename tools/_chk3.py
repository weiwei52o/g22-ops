import hashlib
BS=1048576
a=r"D:\MabinogiPotato\package\470_SQ.pack"
b=r"D:\MabinogiPotato\package\470_SQ.pack.bak_previewfix_20261206"
fa=open(a,"rb"); fb=open(b,"rb"); i=0; diff=[]
while True:
    x=fa.read(BS); y=fb.read(BS)
    if not x and not y: break
    if x!=y:
        # 找首个不同字节
        for k in range(min(len(x),len(y))):
            if x[k]!=y[k]: break
        diff.append((i, i*BS+k))
    i+=1
print("块总数",i,"差异块",len(diff))
for d in diff[:20]: print("  块%d off=%d" % d)
