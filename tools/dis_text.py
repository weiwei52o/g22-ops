import pefile
from capstone import *
p=r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
pe=pefile.PE(p)
sec=None
for s in pe.sections:
    if s.VirtualAddress <= 0x6f98b < s.VirtualAddress+s.Misc_VirtualSize: sec=s
print('section', sec.Name, hex(sec.VirtualAddress), hex(sec.PointerToRawData))
start=0x6f880; end=0x6fc40
off = sec.PointerToRawData + (start - sec.VirtualAddress)
code = pe.__data__[off:off+(end-start)]
md=Cs(CS_ARCH_X86, CS_MODE_64)
for i in md.disasm(code, 0x140000000+start):
    mark = '   <<< SPIN' if 0x140000000+start <= i.address <= 0x140000000+0x6fb20 and i.address in (0x14006f98b,0x14006fad1) else ''
    print('%08x  %-8s %s%s' % (i.address, i.mnemonic, i.op_str, mark))
