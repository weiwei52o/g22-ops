# -*- coding: utf-8 -*-
import pefile, struct, capstone
p=r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
pe=pefile.PE(p, fast_load=True)
base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,"rb").read()
def off2va(off):
    for s in pe.sections:
        if s.PointerToRawData <= off < s.PointerToRawData+s.SizeOfRawData:
            return base+s.VirtualAddress+(off-s.PointerToRawData)
    return None
def which_sec(off):
    for s in pe.sections:
        if s.PointerToRawData <= off < s.PointerToRawData+s.SizeOfRawData:
            return s.Name.rstrip(b"\x00").decode()
    return None
pats={"double1.55":struct.pack("<d",1.55),"float1.55":struct.pack("<f",1.55),
      "double0.55":struct.pack("<d",0.55),"float0.55":struct.pack("<f",0.55),
      "double2.0":struct.pack("<d",2.0)}
for nm,pat in pats.items():
    idx=0; hits=[]
    while True:
        k=data.find(pat,idx)
        if k<0: break
        hits.append(k); idx=k+1
    print("%-10s 命中 %d : %s"%(nm,len(hits),[ "%s@0x%X"%(which_sec(h),h) for h in hits[:8]]))
