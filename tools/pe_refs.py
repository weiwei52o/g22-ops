import pefile, capstone, re
p=r"D:\g22\_newshop\server\LoginServer64\StandardD64.dll"
pe=pefile.PE(p, fast_load=False)
base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
def va_of(off):
    for s in pe.sections:
        if s.PointerToRawData <= off < s.PointerToRawData+s.SizeOfRawData:
            return base+s.VirtualAddress+(off-s.PointerToRawData)
def off_of(va):
    r=va-base
    for s in pe.sections:
        if s.VirtualAddress <= r < s.VirtualAddress+s.SizeOfRawData:
            return s.PointerToRawData+(r-s.VirtualAddress)
tg={}
for lit in ["Pet Race Desc Failed","unknown feature type"]:
    for m in re.finditer(re.escape(lit.encode('utf-16le')),data):
        tg[va_of(m.start())]=lit
print("targets",{hex(k):v for k,v in tg.items()})
md=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64); md.detail=True
hits={}
for s in pe.sections:
    if not (s.Characteristics & 0x20000000): continue
    start=base+s.VirtualAddress
    buf=data[s.PointerToRawData:s.PointerToRawData+s.SizeOfRawData]
    for ins in md.disasm(buf,start):
        for op in ins.operands:
            if op.type==capstone.x86.X86_OP_MEM and op.mem.base==capstone.x86.X86_REG_RIP:
                t=ins.address+ins.size+op.mem.disp
                if t in tg: hits.setdefault(t,[]).append(ins.address)
for t,v in hits.items(): print("REF",hex(t),tg[t],[hex(x) for x in v])
