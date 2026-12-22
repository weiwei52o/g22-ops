# -*- coding: utf-8 -*-
import pefile, struct
p=r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
pe=pefile.PE(p, fast_load=True)
base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,"rb").read()
def off2va(off):
    for s in pe.sections:
        if s.PointerToRawData <= off < s.PointerToRawData+s.SizeOfRawData:
            return base+s.VirtualAddress+(off-s.PointerToRawData)
    return None
def va2off(va):
    rva=va-base
    for s in pe.sections:
        if s.VirtualAddress <= rva < s.VirtualAddress+s.SizeOfRawData:
            return s.PointerToRawData+(rva-s.VirtualAddress)
    return None
strname=b".?AVCSkillExpBonusBoostComponent@@"
i=data.find(strname)
print("RTTI 字符串 off",hex(i),"va",hex(off2va(i)))
sva=off2va(i)
# type_info: name 字段在 +0x10
refs=[]; idx=0
pat=struct.pack("<Q",sva)
while True:
    k=data.find(pat,idx)
    if k<0: break
    refs.append(k); idx=k+1
print("指向字符串的指针数",len(refs),[hex(r) for r in refs[:5]])
for r in refs:
    ti_off=r-0x10
    ti_va=off2va(ti_off)
    if not ti_va: continue
    print("  type_info off",hex(ti_off),"va",hex(ti_va))
    # COL: +0x10 指向 type_info
    cpat=struct.pack("<Q",ti_va)
    idx2=0; cols=[]
    while True:
        k2=data.find(cpat,idx2)
        if k2<0: break
        cols.append(k2); idx2=k2+1
    print("    COL 候选",len(cols))
    for c in cols[:4]:
        col_off=c-0x10; col_va=off2va(col_off)
        if not col_va: continue
        print("      COL off",hex(col_off),"va",hex(col_va))
        # vtable: vtable[-1] 指向 COL
        vpat=struct.pack("<Q",col_va)
        idx3=0
        while True:
            k3=data.find(vpat,idx3)
            if k3<0: break
            idx3=k3+1
            vt_va=off2va(k3+8)
            print("        vtable 起点 va",hex(vt_va) if vt_va else None)
            # 打印前 30 个槽
            off=k3+8
            slots=[]
            for n in range(30):
                v=struct.unpack_from("<Q",data,off+n*8)[0]
                if base <= v < base+0x2000000: slots.append(hex(v))
                else: slots.append("-")
            print("        slots:",slots)
