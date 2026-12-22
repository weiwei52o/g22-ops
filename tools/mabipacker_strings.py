import re,os
p=r'D:\g22\_extract_g22srv_full\server\MabiPacker\MabiPacker.exe'
d=open(p,'rb').read()
s=d.decode('utf-16-le','ignore')+'|||'+d.decode('ascii','ignore')
hits=dict.fromkeys(m.group(0) for m in re.finditer(r'[ -~]{3,}', s))
kw=[t for t in hits if any(k in t.lower() for k in ('usage','-i ','--','.data','ddbin','pack','command'))]
for t in kw[:60]: print(repr(t))
