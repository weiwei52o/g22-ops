import sys,struct,zlib,re,os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack)
tgt=None
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt":
        tgt=e;break
raw=pk['data'][tgt['off']:tgt['off']+tgt['csize']]
plain=zlib.decompress(raw)
print("plain len",len(plain))
txt=plain.decode('utf-16-le')
old="24264\tadd(34, 4, \"从迪尔科内尔教堂前的母鸡处采集鸡蛋。\");"
new="24264\tadd(25, 4, \"从迪尔科内尔教堂前的母鸡处采集鸡蛋。\");"
print("match",txt.count(old))
txt2=txt.replace(old,new,1)
nb=txt2.encode('utf-16-le')
print("new len",len(nb))
for lv in (1,2,3,4,5,6,7,8,9):
    print("  level",lv,"csize",len(zlib.compress(nb,lv)),"diff",len(zlib.compress(nb,lv))-tgt['csize'])
print("TARGET csize",tgt['csize'])
