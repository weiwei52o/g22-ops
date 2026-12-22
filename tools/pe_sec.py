import struct
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\StandardD64.dll'
data = open(p,'rb').read()
pe = struct.unpack_from('<I', data, 0x3C)[0]
nsec = struct.unpack_from('<H', data, pe+6)[0]
sizeopt = struct.unpack_from('<H', data, pe+20)[0]
so = pe + 24 + sizeopt
for i in range(nsec):
    off = so + i*40
    name = data[off:off+8].rstrip(b'\x00').decode('latin1')
    vsize, vaddr, rawsize, rawptr = struct.unpack_from('<IIII', data, off+8)
    print(name, 'vaddr', hex(vaddr), 'vsize', hex(vsize), 'raw', hex(rawptr), hex(rawsize))
print('总大小', hex(len(data)))
