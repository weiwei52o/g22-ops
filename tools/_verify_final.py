import sys,zlib,re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
for path,label in [(r"D:\MabinogiPotato\package\470_SQ.pack","客户端470")]:
    pk=pp.read_pack(path)
    names=[pp.entry_name(e).lower() for e in pk['entries']]
    print(label,"entries",len(names))
    print("  含 skillleveldescription:",[n for n in names if 'skillleveldescription' in n])
    print("  含 qocal:",[n for n in names if n.startswith('qocal')][:3])
f=open(r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt","rb")
data=f.read(); f.close()
txt=data.decode('utf-16-le')
print("data 24264:",re.search(r"24264\tadd\([^\n]*",txt).group(0))
print("data add25",txt.count("add(25,"),"add34",txt.count("add(34,"))
