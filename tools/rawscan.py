import pefile, struct, re
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
secs={s.VirtualAddress:(s.PointerToRawData,s.SizeOfRawData) for s in pe.sections}
def rva_of(foff):
    for va,(raw,sz) in secs.items():
        if raw<=foff<raw+sz: return va+(foff-raw)
def va_of_str(s):
    i=data.find(s.encode('utf-16-le'))
    return (base+rva_of(i), i) if i>=0 else (None,None)
t_targets={}
for s in ['unknown feature type','rebuild features.xml','Feature error','feature type']:
    va,fo=va_of_str(s); print(repr(s), hex(va) if va else None, fo)
    if va: t_targets[s]=va
texts=[(s.VirtualAddress, s.PointerToRawData, s.SizeOfRawData) for s in pe.sections if s.VirtualAddress==0x1000][0]
va0,raw0,sz0=texts
code=data[raw0:raw0+sz0]
regs_op=[0x48,0x4c]
opcodes=[0x8d,0x8b,0x89,0x3b,0x39,0x63]
found={}
for i in range(len(code)-7):
    if code[i] in regs_op and code[i+1] in opcodes:
        m=code[i+2]
        if (m & 0xC7)==0x05:
            disp=struct.unpack('<i', code[i+3:i+7])[0]
            a=base+va0+i
            t=a+7+disp
            for name,tv in t_targets.items():
                if t==tv:
                    found.setdefault(name,[]).append((a, code[i:i+7].hex()))
for k,v in found.items():
    print(k, len(v), [(hex(x[0]),x[1]) for x in v[:5]])
