import pefile, capstone
pe=pefile.PE(r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe')
print('ImageBase',hex(pe.OPTIONAL_HEADER.ImageBase),'SizeOfImage',hex(pe.OPTIONAL_HEADER.SizeOfImage))
for s in pe.sections:
    print(s.Name.decode().strip(), 'VA',hex(s.VirtualAddress),'VSize',hex(s.Misc_VirtualSize),'Raw',hex(s.SizeOfRawData),'Ptr',hex(s.PointerToRawData))
rva=0x2dc2e
for s in pe.sections:
    if s.VirtualAddress<=rva<s.VirtualAddress+max(s.Misc_VirtualSize,s.SizeOfRawData):
        off=s.PointerToRawData+(rva-s.VirtualAddress); print('offset',hex(off)); break
else:
    print('RVA not in section'); off=None
if off:
    data=open(r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe','rb').read()[off-32:off+64]
    md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
    for i in md.disasm(data, 0x140000000+rva-32):
        print('%x: %s %s'%(i.address,i.mnemonic,i.op_str))
