import pefile, struct
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
s=[x for x in pe.sections if x.VirtualAddress==0x1000][0]
raw=s.PointerToRawData; sz=s.SizeOfRawData; va0=base+s.VirtualAddress
code=data[raw:raw+sz]
targets={0x1806234e0:'IsEnabled',0x180623680:'SetEnabled'}
res={}
for i in range(len(code)-5):
    if code[i]==0xE8:
        rel=struct.unpack('<i', code[i+1:i+5])[0]
        a=va0+i
        t=a+5+rel
        if t in targets:
            res.setdefault(targets[t],[]).append(a)
for k,v in res.items():
    print(k, len(v), [hex(x) for x in v[:8]])
