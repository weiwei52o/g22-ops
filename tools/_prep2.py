import sys,struct,zlib,os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack)
tgt=None
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt": tgt=e;break
raw=pk['data'][tgt['off']:tgt['off']+tgt['csize']]
plain=zlib.decompress(pp.mt_crypt(raw,tgt['seed']))
print("plain",len(plain))
txt=plain.decode('utf-16-le')
old='24264\tadd(34, 4, "从迪尔科内尔教堂前的母鸡处采集鸡蛋。");'
new='24264\tadd(25, 4, "从迪尔科内尔教堂前的母鸡处采集鸡蛋。");'
print("match",txt.count(old))
t2=txt.replace(old,new,1)
nb=t2.encode('utf-16-le')
print("newlen",len(nb),"target",tgt['csize'])
for lv in range(1,10):
    c=len(zlib.compress(nb,lv))
    print("  lv",lv,c,"diff",c-tgt['csize'])
