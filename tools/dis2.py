import pefile
from capstone import *
p=r"D:\g22\_tools\gs_import.exe"
pe=pefile.PE(p)
ib=pe.OPTIONAL_HEADER.ImageBase
md=Cs(CS_ARCH_X86,CS_MODE_64); md.detail=False
def va2off(va):
    rva=va-ib
    for s in pe.sections:
        if s.VirtualAddress<=rva<s.VirtualAddress+max(s.Misc_VirtualSize,s.SizeOfRawData):
            return s.PointerToRawData+(rva-s.VirtualAddress)
    return None
data=open(p,'rb').read()
for va in (0x14005dbf0,0x14005db5c,0x14002c3cb,0x14002c000):
    off=va2off(va)
    print("="*70)
    print("VA %x  fileoff %s"%(va,off))
    if off is None: print("no section"); continue
    code=data[off:off+160]
    print("hex:",code[:48].hex())
    for ins in md.disasm(code,va):
        print("  %x  %-8s %s"%(ins.address,ins.mnemonic,ins.op_str))
        if ins.address>va+120: break
