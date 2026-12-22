import pefile, capstone
p=r'D:\g22\server_yd\server\LoginServer64\LoginServer2.exe'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
secs=[(s.VirtualAddress,s.PointerToRawData,s.SizeOfRawData,s.Misc_VirtualSize) for s in pe.sections]
def off_of_rva(rva):
    for va,raw,sz,vs in secs:
        if va<=rva<va+max(sz,vs): return raw+(rva-va)
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
for rva in (0xa0341-0x60, 0x8de8f-0x60, 0x8e31f-0x60, 0x230a2-0x60):
    print('=== around rva', hex(rva+0x60))
    off=off_of_rva(rva); start=base+rva
    for ins in md.disasm(data[off:off+0x140], start):
        m='>>>' if ins.address==base+rva+0x60 else '   '
        print('%s %08x: %-7s %s'%(m,ins.address,ins.mnemonic,ins.op_str))
