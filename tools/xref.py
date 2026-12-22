import pefile, capstone, re
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
sec=[s for s in pe.sections if s.VirtualAddress==0x1000][0]
raw=sec.PointerToRawData; size=sec.SizeOfRawData; tva=base+sec.VirtualAddress
code=data[raw:raw+size]
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
md.detail=False
target=base+0xe52e20
rx=re.compile(r'rip \+ (0x[0-9a-f]+)')
hits=[]
for ins in md.disasm_lite(code, tva):
    addr, isz, mn, ops = ins
    if mn=='lea':
        m=rx.search(ops)
        if m:
            if addr+isz+int(m.group(1),16)==target: hits.append((addr,ops))
print('xrefs', len(hits))
for h in hits[:6]: print(hex(h[0]), h[1])
