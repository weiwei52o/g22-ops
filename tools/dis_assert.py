from capstone import *
import struct
p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\StandardD64.dll'
data = open(p,'rb').read()
# PE: 取映像基址与节表
pe = struct.unpack_from('<I', data, 0x3C)[0]
opt = pe + 24
magic = struct.unpack_from('<H', data, opt)[0]
print('magic', hex(magic))
imagebase = struct.unpack_from('<Q', data, opt+24)[0]
nsec = struct.unpack_from('<H', data, pe+6)[0]
sizeopt = struct.unpack_from('<H', data, pe+20)[0]
secs = []
so = opt + sizeopt
for i in range(nsec):
    off = so + i*40
    name = data[off:off+8].rstrip(b'\x00').decode('latin1')
    vsize, vaddr, rawsize, rawptr = struct.unpack_from('<IIII', data, off+8)
    secs.append((name, vaddr, vsize, rawptr, rawsize))
print("imagebase", hex(imagebase))
def rva2off(rva):
    for name, va, vs, rp, rs in secs:
        if va <= rva < va + max(vs, rs):
            return rp + (rva - va)
    return None
rva = 0x159B021
off = rva2off(rva)
print('assert call rva', hex(rva), 'file off', hex(off) if off else None)
md = Cs(CS_ARCH_X86, CS_MODE_64)
start = rva - 0x300
o = rva2off(start)
for i in md.disasm(data[o:o+0x320], imagebase + start):
    mark = '   <== ASSERT' if i.address == imagebase + rva else ''
    print('%016X  %-24s %s %s%s' % (i.address, i.bytes.hex()[:24], i.mnemonic, i.op_str, mark))
