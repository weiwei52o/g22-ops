import pefile, capstone
p=r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
base=0x140000000
pe=pefile.PE(p, fast_load=True)
data=open(p,'rb').read()
secs=[(s.VirtualAddress,s.PointerToRawData,s.SizeOfRawData) for s in pe.sections]
def off(rva):
    for va,raw,sz in secs:
        if va<=rva<va+sz: return raw+(rva-va)
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
for a,b in ((0x4d440,0x4d560),(0x5dba0,0x5dc40)):
    print('=== va', hex(base+a))
    o=off(a)
    for ins in md.disasm(data[o:o+(b-a)], base+a):
        m='>>>' if ins.address in (0x14004d4f1,0x14004d521,0x14005dbf0) else '   '
        print('%s %08x: %-7s %s'%(m, ins.address, ins.mnemonic, ins.op_str))
