import sys
import pefile
from capstone import *
dll=r'D:\g22\server_yd\server\GameServer64_ch1\StandardD64.dll'
pe=pefile.PE(dll, fast_load=True)
ib=pe.OPTIONAL_HEADER.ImageBase
print('ImageBase 0x%x  SizeOfImage 0x%x  EntryPoint 0x%x' % (ib, pe.OPTIONAL_HEADER.SizeOfImage, pe.OPTIONAL_HEADER.AddressOfEntryPoint))
for s in pe.sections:
    print('  %-8s VA=0x%08x VSize=0x%08x Raw=0x%08x RawSize=0x%08x  [%s]' % (s.Name.decode(errors='replace'), s.VirtualAddress, s.Misc_VirtualSize, s.PointerToRawData, s.SizeOfRawData, 'X' if s.Characteristics & 0x20000000 else ' '))
rva=0x10e2dbb
data=pe.get_data(rva, 0x40)
if not data: print('RVA 无数据(未映射到裸数据)')
else:
    print('\n=== 0x10e2dbb 处字节:', data[:16].hex())
    md=Cs(CS_ARCH_X86, CS_MODE_64)
    start=rva-0x120
    blob=pe.get_data(start, 0x120+0x40)
    if blob:
        for ins in md.disasm(blob, ib+start):
            mark='  <== 返回点' if ins.address==ib+rva else ''
            print('  %012x  %-8s %s%s' % (ins.address, ins.mnemonic, ins.op_str, mark))
