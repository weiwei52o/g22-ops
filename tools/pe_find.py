import pefile, capstone, re, sys
p=r"D:\g22\_newshop\server\LoginServer64\StandardD64.dll"
pe=pefile.PE(p, fast_load=False)
base=pe.OPTIONAL_HEADER.ImageBase
# exports map rva->name
exp={}
for e in getattr(pe,'DIRECTORY_ENTRY_EXPORT',[]).symbols:
    exp[e.address]=e.name.decode(errors='replace') if e.name else None
data=open(p,'rb').read()
def rva_of_off(off):
    for s in pe.sections:
        if s.PointerToRawData <= off < s.PointerToRawData+s.SizeOfRawData:
            return base + s.VirtualAddress + (off - s.PointerToRawData)
    return None
targets={}
for lit in ["Pet Race Desc Failed","Feature error","unknown feature type","rebuild features.xml!"]:
    b=lit.encode('utf-16le')
    idxs=[m.start() for m in re.finditer(re.escape(b),data)]
    print(lit,'occurrences',len(idxs))
    for i in idxs[:3]:
        va=rva_of_off(i)
        print('  off',hex(i),'va',hex(va) if va else None)
        if va: targets[va]=lit
print('string VAs:',[(hex(k),v) for k,v in targets.items()])
# disassemble .text find rip refs
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
md.detail=True
for s in pe.sections:
    if not (s.Characteristics & 0x20000000): continue
    start=base+s.VirtualAddress; size=s.SizeOfRawData
    buf=data[s.PointerToRawData:s.PointerToRawData+size]
    hits=[]
    for ins in md.disasm(buf,start):
        for op in ins.operands:
            if op.type==capstone.x86.X86_OP_MEM and op.mem.base==capstone.x86.X86_REG_RIP:
                tgt=ins.address+ins.size+op.mem.disp
                if tgt in targets:
                    hits.append((ins.address,targets[tgt]))
    if hits:
        print('section',s.Name,'refs:',[(hex(a),t) for a,t in hits])
        for a,t in hits:
            # print preceding 40 instructions window
            st=max(start,a-400)
            code=data[st-base:s.PointerToRawData+ (a-base - s.VirtualAddress)+300]
            print('--- context around',hex(a),'for',t,'---')
            cnt=0
            for ins in md.disasm(data[a-base-s.VirtualAddress-320+0:], start+ (a-start)-320):
                pass
