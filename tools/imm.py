import pefile, struct
files=[r'D:\g22\server_yd\server\LoginServer64\LoginServer2.exe',
       r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll']
vals={2:'2',330:'330',1199:'1199',663:'663',811:'811'}
for p in files:
    data=open(p,'rb').read()
    pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
    print('=== ',p.split('\\')[-1], hex(base))
    for v,lab in vals.items():
        b=b'\xBA'+struct.pack('<I',v)
        st=0; hits=[]
        while True:
            i=data.find(b,st)
            if i<0: break
            hits.append(i); st=i+1
        print('  mov edx,%s -> %d hits'%(lab,len(hits)), [hex(h) for h in hits[:6]])
