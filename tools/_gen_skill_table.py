import sys,zlib,os,hashlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack)
tgt=None
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt": tgt=e;break
raw=pk['data'][tgt['off']:tgt['off']+tgt['csize']]
plain=zlib.decompress(pp.mt_crypt(raw,tgt['seed']))
txt=plain.decode('utf-16-le')
old='24264\tadd(34, 4, "从迪尔科内尔教堂前的母鸡处采集鸡蛋。");'
new='24264\tadd(25, 4, "从迪尔科内尔教堂前的母鸡处采集鸡蛋。");'
assert txt.count(old)==1
t2=txt.replace(old,new,1)
nb=t2.encode('utf-16-le')
print("len",len(nb))
out=r"D:\g22\_tools\_newskill_china.txt"
open(out,'wb').write(nb)
print("sha",hashlib.sha256(nb).hexdigest())
print("add25 count",t2.count("add(25,"),"add34 count",t2.count("add(34,"))
import re
m=re.search(r"24264\tadd\([^\n]*",t2); print("line:",m.group(0))
