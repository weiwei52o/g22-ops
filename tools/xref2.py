import pefile, capstone, re
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
sec=[s for s in pe.sections if s.VirtualAddress==0x1000][0]
raw=sec.PointerToRawData; size=sec.SizeOfRawData; tva=base+sec.VirtualAddress
code=data[raw:raw+size]
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64); md.detail=False
rx=re.compile(r'rip \+ (0x[0-9a-f]+)')
tgt=base+0xe52e20
hits=[]
near=[]
for addr,isz,mn,ops in md.disasm_lite(code, tva):
    m=rx.search(ops)
    if m:
        t=addr+isz+int(m.group(1),16)
        if t==tgt: hits.append((addr,mn,ops))
        elif abs(t-tgt)<=0x400: near.append((addr,mn,ops,hex(t)))
print('exact',len(hits))
for h in hits[:5]: print(hex(h[0]),h[1],h[2])
print('near',len(near))
for h in near[:8]: print(hex(h[0]),h[1],h[2],h[3])
# 同时: .rdata 中是否有存放该 VA 的 8 字节指针
import struct
rds=[s for s in pe.sections if s.VirtualAddress==0xd2d000][0]
rd=data[rds.PointerToRawData:rds.PointerToRawData+rds.SizeOfRawData]
pat=struct.pack('<Q', tgt)
print('ptr in rdata at', rd.find(pat), 'data at', data.find(pat))
