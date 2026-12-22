import pefile, capstone, struct
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True)
base=pe.OPTIONAL_HEADER.ImageBase
print('imagebase', hex(base))
data=open(p,'rb').read()
foff=data.find('unknown feature type'.encode('utf-16-le'))
print('file offset', foff)
rva=None
for s in pe.sections:
    raw=s.PointerToRawData; vsz=s.Misc_VirtualSize; sz=s.SizeOfRawData
    if raw<=foff<raw+sz:
        rva=s.VirtualAddress + (foff-raw)
        print('section', s.Name.decode().strip(), 'rva', hex(rva), 'va', hex(base+rva))
        break
# 找 .text
text=[s for s in pe.sections if s.Name.decode().strip()=='.text'][0]
code=data[text.PointerToRawData:text.PointerToRawData+text.SizeOfRawData]
tva=base+text.VirtualAddress
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
md.detail=True
target=base+rva
xrefs=[]
for ins in md.disasm(code, tva):
    if ins.mnemonic=='lea':
        for op in ins.operands:
            if op.type==capstone.x86.X86_OP_MEM and op.mem.disp and ins.address+ins.size+op.mem.disp==target and op.mem.base==capstone.x86.X86_REG_RIP:
                xrefs.append(ins.address)
print('xref count', len(xrefs), [hex(x) for x in xrefs][:5])
for a in xrefs[:1]:
    # 打印该函数前后
    start=max(tva, a-0x400); end=a+0x200
    cnt=0
    for ins in md.disasm(code[start-tva:end-tva], start):
        mark='>>>' if ins.address==a else '   '
        print('%s %08x: %-8s %s'%(mark, ins.address, ins.mnemonic, ins.op_str))
        cnt+=1
        if cnt>220: break
