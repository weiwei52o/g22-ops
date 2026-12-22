import pefile, re
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
pe=pefile.PE(p, fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
data=open(p,'rb').read()
seg=data[15012800:15017800]
for x in re.findall(rb'(?:[\x20-\x7e]\x00){4,120}', seg):
    print(x.decode('utf-16-le'))
