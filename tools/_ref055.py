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
def va2off(va):
    rva=va-base
    for s in pe.sections:
        if s.VirtualAddress <= rva < s.VirtualAddress+s.SizeOfRawData:
            return s.PointerToRawData+(rva-s.VirtualAddress)
    return None
fo=0xE66B78
fva=off2va(fo)
print("0.55 常量 off=0x%X va=0x%X  值=%r"%(fo,fva,struct.unpack_from("<f",data,fo)[0]))
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
md.detail=True
text=[s for s in pe.sections if s.Name.rstrip(b"\x00")==b".text"][0]
start=base+text.VirtualAddress; size=text.SizeOfRawData
buf=data[text.PointerToRawData:text.PointerToRawData+size]
hits=[]
for ins in md.disasm(buf,start):
    for op in ins.operands:
        if op.type==capstone.x86.X86_OP_MEM and op.mem.base==capstone.x86.X86_REG_RIP:
            tgt=ins.address+ins.size+op.mem.disp
            if tgt==fva: hits.append(ins.address)
print("引用该常量的指令数:",len(hits),[hex(h) for h in hits[:10]])
for h in hits[:6]:
    o=va2off(h)-32
    print("--- 上下文 @%s ---"%hex(h))
    for ins in md.disasm(data[o:o+96], h-32):
        print("   %-10s %s %s"%(hex(ins.address),ins.mnemonic,ins.op_str))
