import pefile, struct
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
secs={s.VirtualAddress:(s.PointerToRawData,s.SizeOfRawData) for s in pe.sections}
def rva_of(foff):
    for va,(raw,sz) in secs.items():
        if raw<=foff<raw+sz: return va+(foff-raw)
def find_all(s):
    out=[]; start=0; b=s.encode('utf-16-le')
    while True:
        i=data.find(b,start)
        if i<0: break
        out.append((base+rva_of(i), i)); start=i+1
    return out
for s in ['features.xml','features','Feature']:
    r=find_all(s)
    print(s, len(r), [(hex(a),f) for a,f in r[:6]])
