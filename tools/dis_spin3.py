import pefile, capstone, sys, os

exe = r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
dump = r'D:\g22\_tools\gs_dump.bin'
pe = pefile.PE(exe, fast_load=True)
base = pe.OPTIONAL_HEADER.ImageBase
print('ImageBase=0x%X SizeOfImage=0x%X Entry=0x%X' % (base, pe.OPTIONAL_HEADER.SizeOfImage, pe.OPTIONAL_HEADER.AddressOfEntryPoint))
for s in pe.sections:
    print('  %-10s VA=0x%08X VSize=0x%08X RawPtr=0x%08X RawSize=0x%08X flags=0x%08X' % (
        s.Name.rstrip(b'\x00').decode('latin1'), s.VirtualAddress, s.Misc_VirtualSize,
        s.PointerToRawData, s.SizeOfRawData, s.Characteristics))

rva = 0x2c3cb
sec = None
for s in pe.sections:
    if s.VirtualAddress <= rva < s.VirtualAddress + max(s.Misc_VirtualSize, s.SizeOfRawData):
        sec = s
print('\nRVA 0x%X 属于 %s' % (rva, sec.Name.rstrip(b'\x00').decode('latin1').strip()))

d = open(dump, 'rb').read()
f = open(exe, 'rb').read()
x = d[rva:rva+32]
raw_off = sec.PointerToRawData + (rva - sec.VirtualAddress)
y = f[raw_off:raw_off+32]
print('dump : %s' % x.hex())
print('file : %s' % y.hex())
print('identical:', x == y)

md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
start = rva - 0x120
print('\n=== 运行时镜像反汇编 0x%X 起 ===' % start)
for ins in md.disasm(d[start:start+0x300], base + start):
    tag = '   <== RIP 命中点' if ins.address == base + rva else ''
    print('  0x%X  %-7s %s%s' % (ins.address, ins.mnemonic, ins.op_str, tag))
