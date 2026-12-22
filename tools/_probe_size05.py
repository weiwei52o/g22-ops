import sys, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
c=open(r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt","rb").read()
z=pp.mt_crypt(zlib.compress(c,9),240822)
print("new",len(c),"-> packed",len(z),"slot 334741 fits:",len(z)<=334741)
