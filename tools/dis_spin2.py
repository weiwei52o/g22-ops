import pefile, capstone
p=r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
pe=pefile.PE(p)
s=[x for x in pe.sections if x.VirtualAddress<=0x2dc2e<x.VirtualAddress+max(x.Misc_VirtualSize,x.SizeOfRawData)][0]
raw=open(p,'rb').read()
start=0x2dc2e
data=raw[s.PointerToRawData+(start-s.VirtualAddress): s.PointerToRawData+(start-s.VirtualAddress)+0x300]
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
for i in md.disasm(data, 0x140000000+start):
    print('%x: %-8s %s'%(i.address,i.mnemonic,i.op_str))
