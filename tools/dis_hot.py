import pefile
from capstone import *
p=r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
pe=pefile.PE(p)
print('ImageBase', hex(pe.OPTIONAL_HEADER.ImageBase), 'Entry', hex(pe.OPTIONAL_HEADER.AddressOfEntryPoint))
for s in pe.sections:
    print('%-10s VA 0x%06x VSize 0x%06x Raw 0x%06x' % (s.Name.decode().strip('\x00'), s.VirtualAddress, s.Misc_VirtualSize, s.PointerToRawData))
md=Cs(CS_ARCH_X86, CS_MODE_64); md.detail=True
start=0x2d900; end=0x2de00
for s in pe.sections:
    if s.VirtualAddress <= start < s.VirtualAddress+max(s.Misc_VirtualSize, s.SizeOfRawData):
        off = s.PointerToRawData + (start - s.VirtualAddress)
        code = pe.__data__[off: off + (end-start)]
        ib = pe.OPTIONAL_HEADER.ImageBase + start
        n=0
        for i in md.disasm(code, ib):
            n+=1
            if n>260: break
            print('%08x  %-8s %s' % (i.address, i.mnemonic, i.op_str))
        break
