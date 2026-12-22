import sys,struct,os,hashlib,shutil,zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
srv=r"D:\g22\_newshop\server\_master\updates\package\470_SQ.pack"
bak=srv+".bak_skillfix_20261207_0145"
if not os.path.exists(bak): shutil.copy2(srv,bak)
size0=os.path.getsize(srv)
pk=pp.read_pack(srv)
tgt=None; pos=0
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt":
        tgt=e; tgtpos=pos; break
    pos+=len(e['raw_list'])
nameoff=544+tgtpos+1
with open(srv,'r+b') as f:
    f.seek(nameoff); b=f.read(1)
    print("byte@%d = %s"%(nameoff,b.hex()))
    f.seek(nameoff); f.write(b'q')
size1=os.path.getsize(srv)
print("size",size0,"->",size1)
pk2=pp.read_pack(srv)
print("entries after",len(pk2['entries']))
hit=[e for e in pk2['entries'] if pp.entry_name(e).lower().startswith("qocal")]
print("renamed entries:",[(pp.entry_name(e),e['off'],e['csize']) for e in hit])
# 抽查其他条目可解
for nm in ["local\\world.china.txt"]:
    for e in pk2['entries']:
        if pp.entry_name(e).lower()==nm:
            raw=pk2['data'][e['off']:e['off']+e['csize']]
            try:
                d=zlib.decompress(pp.mt_crypt(raw,e['seed']))
                print("sample ok",nm,len(d))
            except Exception as ex: print("sample fail",nm,ex)
            break
print("sha after",hashlib.sha256(open(srv,'rb').read()).hexdigest())
