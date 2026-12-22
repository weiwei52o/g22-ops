# -*- coding: utf-8 -*-
import pefile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
from capstone.x86 import X86_OP_MEM, X86_OP_IMM, X86_REG_RIP

P = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
pe = pefile.PE(P, fast_load=True)
IB = pe.OPTIONAL_HEADER.ImageBase
secs = {s.Name.decode().strip('\x00'): s for s in pe.sections}

def read_rva(rva, n):
    for s in pe.sections:
        if s.VirtualAddress <= rva < s.VirtualAddress + max(s.Misc_VirtualSize, s.SizeOfRawData):
            return pe.get_data(rva, n)
    return b''

print('=== 0x18002B0B0 附近原始字节 ===')
d = read_rva(0x18002B0B0 - IB, 96)
print(repr(d))
print('=== 0x18002A000-0x18002A100 (.rdata 头, 字符串区) ===')
for va in range(0x18002A000, 0x18002A100, 8):
    dd = read_rva(va-IB, 8)
    print('0x%X: %r' % (va, dd))
