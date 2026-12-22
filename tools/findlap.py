import os,sys,re
pat=re.compile(rb'LAPacker')
root=r'D:\g22\server_yd\server\GameServer64_ch1'
for dp,dn,fn in os.walk(root):
    for f in fn:
        if not f.lower().endswith(('.dll','.exe')): continue
        p=os.path.join(dp,f)
        try: d=open(p,'rb').read()
        except: continue
        for m in pat.finditer(d):
            s=max(0,m.start()-80); e=min(len(d),m.end()+120)
            chunk=d[s:e].decode('latin-1')
            chunk=''.join(ch if 32<=ord(ch)<127 else '.' for ch in chunk)
            print(os.path.relpath(p,root), hex(m.start()), '|', chunk)
