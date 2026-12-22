import os
root=r'D:\g22\server_yd\server\LoginServer64'
n1=b'unknown feature type'
n2=n1.decode('ascii').encode('utf-16-le')
hits=[]
for dp,dn,fn in os.walk(root):
    for f in fn:
        p=os.path.join(dp,f)
        try:
            sz=os.path.getsize(p)
            if sz>200_000_000: continue
            d=open(p,'rb').read()
        except Exception: continue
        for tag,n in (('ansi',n1),('utf16',n2)):
            i=d.find(n)
            if i>=0: hits.append((p,tag,i,sz)); break
for h in hits[:20]: print(h)
print('total',len(hits))
