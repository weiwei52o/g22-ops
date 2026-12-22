# -*- coding: utf-8 -*-
"""把 ESLD64.dll 的断言函数打桩成 ret，用于定位登录服后续阻断点"""
import pefile, sys, os

dll = r'D:\g22\_extract_g22srv_full\server\LoginServer64\ESLD64.dll'
pe = pefile.PE(dll)
off = pe.get_offset_from_rva(0x20910)
data = open(dll, 'rb').read()
print('offset', hex(off), 'orig', data[off:off + 6].hex())
new = bytearray(data)
new[off:off + 6] = bytes([0xC3, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC])
tmp = dll + '.new'
with open(tmp, 'wb') as f:
    f.write(new)
os.replace(tmp, dll)
print('patched ok', os.path.getsize(dll))
