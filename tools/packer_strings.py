import re
for p in (r'D:\g22\_extract_g22srv_full\server\工具\MabiPackageTool.exe',):
    d=open(p,'rb').read()
    s=d.decode('utf-16-le','ignore')+ '|||' + d.decode('ascii','ignore')
    hits=[m.group(0) for m in re.finditer(r'[ -~]{4,}', s)]
    kw=[t for t in hits if any(k in t.lower() for k in ('usage','-i','input','output','pack','data','.xml','convert'))]
    for t in dict.fromkeys(kw):
        print(repr(t))
