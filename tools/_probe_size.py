import sys, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
new=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
c=open(new,"rb").read()
print("new size",len(c))
z=zlib.compress(c,9)
print("zlib9",len(z))
zz=pp.mt_crypt(z,240822)
print("mt_crypt",len(zz))
print("slot csize=334741  fits=",len(zz)<=334741)
# 试更紧凑写法：0.25 -> .25
txt=c.decode("utf-16-le")
import re
t2=txt.replace("add(0.25,","add(.25,")
b2=t2.encode("utf-16-le")
print("compact size",len(b2))
z2=pp.mt_crypt(zlib.compress(b2,9),240822)
print("compact mt_crypt",len(z2),"fits=",len(z2)<=334741)
