import pefile, struct, json
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
d=json.load(open('featwork/features_dump.json',encoding='utf-8'))
feats=d['features'] if isinstance(d,dict) else d
hashes={int(f['hash']) for f in feats}
print('hash set', len(hashes))
for s in pe.sections:
    name=s.Name.decode().strip()
    if name not in ('.rdata','.data'): continue
    raw=s.PointerToRawData; sz=s.SizeOfRawData; va=base+s.VirtualAddress
    seg=data[raw:raw+sz]
    # 逐 dword 标记是否属于集合
    n=sz//4
    vals=struct.unpack('<%dI'%n, seg[:n*4])
    mask=[1 if v in hashes else 0 for v in vals]
    # 找连续密集区
    best=[]
    i=0
    while i<n:
        if mask[i]:
            j=i; cnt=0
            while j<n and (mask[j] or (j+1<n and mask[j+1])):
                cnt+=mask[j]; j+=1
                if j-i>4000: break
            if cnt>=20: best.append((i,j,cnt))
            i=j
        else: i+=1
    print('section',name,'regions',len(best))
    for b in best[:6]:
        print('   dword_idx %d..%d cnt=%d va=%s'%(b[0],b[1],b[2],hex(va+b[0]*4)))
